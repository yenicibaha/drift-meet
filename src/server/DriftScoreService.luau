--!strict
-- DriftScoreService.luau: Sunucu dogrulamali drift skoru, Tandem X10, Apex bolgeleri ve liderlik tablosu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local AntiExploitService = require(script.Parent:WaitForChild("AntiExploitService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local AIDriftRivalsService = require(script.Parent:WaitForChild("AIDriftRivalsService"))

local DriftScoreService = {}

local lastApexHit: { [string]: number } = {}
local activeDriftState: { [number]: { score: number, angle: number, tandemTime: number, lastTick: number, partner: string? } } = {}
local pendingRunRewards: { [number]: { score: number, cash: number, xp: number, combos: number } } = {}
local questProgressCallback: ((Player, string, number, boolean?) -> ())? = nil
local cashMultiplierCallback: ((Player) -> number)? = nil

local function getPending(userId: number)
	local st = pendingRunRewards[userId]
	if not st then
		st = { score = 0, cash = 0, xp = 0, combos = 0 }
		pendingRunRewards[userId] = st
	end
	return st
end

function DriftScoreService.getPendingSummary(player: Player)
	local st = pendingRunRewards[player.UserId]
	if not st then
		return { score = 0, cash = 0, xp = 0, combos = 0 }
	end
	return { score = st.score, cash = st.cash, xp = st.xp, combos = st.combos }
end

-- Drift odullerini MENÜYE DONUNCE (ReturnToLobby) toplu olarak yatir!
function DriftScoreService.payoutPendingRewards(player: Player): number
	local st = pendingRunRewards[player.UserId]
	pendingRunRewards[player.UserId] = nil
	if not st or st.cash <= 0 then
		Remotes.getEvent("DriftBanked"):FireClient(player, {
			kind = "menu_payout",
			score = 0,
			cash = 0,
			xp = 0,
			combos = 0,
		})
		return 0
	end

	local profile = DataService.getProfile(player)
	if not profile then
		return 0
	end

	profile.Cash += st.cash
	profile.TotalDriftScore += st.score
	profile.SeasonXP += st.xp
	if st.score > (profile.BestDriftScore or 0) then
		profile.BestDriftScore = st.score
	end
	DataService.syncClient(player)

	Remotes.getEvent("DriftBanked"):FireClient(player, {
		kind = "menu_payout",
		score = st.score,
		cash = st.cash,
		xp = st.xp,
		combos = st.combos,
	})
	Remotes.getEvent("EconomyPopup"):FireClient(player, {
		tag = "🎉 DRIFT ÖDÜLÜN!",
		amount = st.cash,
		detail = string.format("%d kayma tamamlandı!", st.combos),
		color = "gold",
	})
	return st.cash
end

function DriftScoreService.setQuestCallback(cb: (Player, string, number, boolean?) -> ())
	questProgressCallback = cb
end

function DriftScoreService.setMultiplierCallback(cb: (Player) -> number)
	cashMultiplierCallback = cb
end

local function findTandemPartner(player: Player, car: Model): (string?, number)
	local chassis = car.PrimaryPart
	if not chassis then
		return nil, 0
	end
	local myPos = chassis.Position
	local myLook = Vector3.new(chassis.CFrame.LookVector.X, 0, chassis.CFrame.LookVector.Z)
	if myLook.Magnitude < 0.05 then
		return nil, 0
	end
	myLook = myLook.Unit

	local bestName: string? = nil
	local bestDist = GameConfig.TANDEM_DISTANCE

	for userId, otherCar in pairs(VehicleService.getAllCars()) do
		if userId ~= player.UserId and otherCar.PrimaryPart then
			local oState = activeDriftState[userId]
			if oState and (os.clock() - oState.lastTick) < 1.5 then
				local dist = (otherCar.PrimaryPart.Position - myPos).Magnitude
				if dist <= bestDist then
					local oLook = Vector3.new(otherCar.PrimaryPart.CFrame.LookVector.X, 0, otherCar.PrimaryPart.CFrame.LookVector.Z)
					if oLook.Magnitude > 0.05 then
						local dot = myLook:Dot(oLook.Unit)
						local angDeg = math.deg(math.acos(math.clamp(dot, -1, 1)))
						if angDeg <= GameConfig.TANDEM_HEADING_MAX_DIFF_DEG then
							bestDist = dist
							local otherP = Players:GetPlayerByUserId(userId)
							bestName = otherP and otherP.DisplayName or "Oyuncu"
						end
					end
				end
			end
		end
	end

	-- Tek kisilik testte de Tandem X10 yapabilmek icin AI drift rakiplerini kontrol et
	for _, rival in ipairs(AIDriftRivalsService.getRivals()) do
		if rival.model.PrimaryPart then
			local dist = (rival.model.PrimaryPart.Position - myPos).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestName = rival.name
			end
		end
	end

	return bestName, bestDist
end

local function computeTandemMult(tandemSec: number): number
	if tandemSec <= 0 then
		return 1
	end
	return math.clamp(1 + math.floor(tandemSec / GameConfig.TANDEM_STEP_SECONDS) + 1, 2, GameConfig.TANDEM_MAX_MULTIPLIER)
end

local function refreshLeaderboard()
	local label = WorldBuilder.LeaderboardLabels["Main"]
	if not label then
		return
	end
	local entries = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local prof = DataService.getProfile(p)
		if prof then
			table.insert(entries, { name = p.DisplayName, score = math.floor(prof.BestDriftScore or 0) })
		end
	end
	table.sort(entries, function(a, b)
		return a.score > b.score
	end)
	local lines = {}
	for i = 1, math.min(8, #entries) do
		table.insert(lines, string.format("%d. %s  —  %d", i, entries[i].name, entries[i].score))
	end
	if #lines == 0 then
		label.Text = "Henuz skor yok — ilk drifti sen at!"
	else
		label.Text = table.concat(lines, "\n")
	end
end

function DriftScoreService.init()
	local driftTickEv = Remotes.getEvent("DriftTick")
	local driftCommitEv = Remotes.getEvent("DriftCommit")
	local driftBankedEv = Remotes.getEvent("DriftBanked")
	local exhaustPopEv = Remotes.getEvent("ExhaustPop")

	driftTickEv.OnServerEvent:Connect(function(player, deltaScore, angleDeg)
		if not AntiExploitService.allow(player, "DriftTick", GameConfig.DRIFT_TICK_MIN_INTERVAL, 2) then
			return
		end
		if not AntiExploitService.isFiniteNumber(deltaScore) or not AntiExploitService.isFiniteNumber(angleDeg) then
			return
		end
		local car = VehicleService.getPlayerCar(player)
		if not car or not car.PrimaryPart then
			return
		end
		local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat?
		if not seat or not seat.Occupant then
			return
		end
		local speed = AntiExploitService.clampSpeed(car.PrimaryPart)
		if speed < GameConfig.MIN_DRIFT_SPEED * 0.75 then
			return
		end

		local clampedDelta = math.clamp(deltaScore, 0, GameConfig.MAX_SCORE_PER_TICK)
		local state = activeDriftState[player.UserId]
		if not state then
			state = { score = 0, angle = 0, tandemTime = 0, lastTick = os.clock(), partner = nil }
			activeDriftState[player.UserId] = state
		end

		local now = os.clock()
		local dt = math.clamp(now - state.lastTick, 0, 1.0)
		state.lastTick = now
		state.angle = math.clamp(angleDeg, 0, 90)

		local partnerName = findTandemPartner(player, car)
		local tandemMult = 1
		if partnerName then
			state.tandemTime += math.max(dt, 0.4)
			state.partner = partnerName
			tandemMult = computeTandemMult(state.tandemTime)
			if questProgressCallback then
				questProgressCallback(player, "tandemCount", 1, false)
			end
		else
			state.tandemTime = math.max(0, state.tandemTime - dt * 1.5)
			state.partner = nil
		end

		state.score += clampedDelta * (tandemMult > 1 and (1 + tandemMult * 0.15) or 1)

		-- Yakin tandem bilgisini istemciye geri yolla
		driftBankedEv:FireClient(player, {
			kind = "tandem",
			active = partnerName ~= nil,
			mult = tandemMult,
			partnerName = state.partner or "",
		})

		-- Formula Drift Hakem Bolgeleri (Outer Zone & Inner Clip) kontrolu
		for _, apex in ipairs(WorldBuilder.ApexZones) do
			if (car.PrimaryPart.Position - apex.part.Position).Magnitude < 25 then
				local key = tostring(player.UserId) .. ":" .. tostring(apex.id)
				if not lastApexHit[key] or (now - lastApexHit[key]) > GameConfig.APEX_COOLDOWN_SEC then
					lastApexHit[key] = now
					local prof = DataService.getProfile(player)
					if prof then
						local mult = cashMultiplierCallback and cashMultiplierCallback(player) or 1
						local baseAmt = (apex :: any).reward or GameConfig.APEX_BONUS_CASH
						local reward = math.floor(baseAmt * mult)
						local pend = getPending(player.UserId)
						pend.cash += reward
						pend.xp += 25
						if questProgressCallback then
							questProgressCallback(player, "apexHits", 1, false)
						end
						driftBankedEv:FireClient(player, {
							kind = "pending",
							score = pend.score,
							cash = pend.cash,
							addedCash = reward,
							combos = pend.combos,
							zoneName = tostring(apex.name),
						})
					end
				end
			end
		end
	end)

	driftCommitEv.OnServerEvent:Connect(function(player, claimedScore, crashed)
		if not AntiExploitService.allow(player, "DriftCommit", 0.5, 2) then
			return
		end
		local state = activeDriftState[player.UserId]
		activeDriftState[player.UserId] = nil
		if not state or state.score < 80 then
			return
		end
		if crashed then
			return
		end
		local profile = DataService.getProfile(player)
		if not profile then
			return
		end

		local safeClient = AntiExploitService.isFiniteNumber(claimedScore) and claimedScore or state.score
		local finalScore = math.floor(math.min(safeClient, state.score * 1.45))
		if finalScore < 50 then
			return
		end

		local mult = cashMultiplierCallback and cashMultiplierCallback(player) or 1
		local earnedCash = math.floor(finalScore * GameConfig.SCORE_TO_CASH_RATIO * mult)
		local earnedXP = math.floor(finalScore * GameConfig.SCORE_TO_XP_RATIO)

		-- Drift odullerini direkt yatirmak yerine biriktir -> oyuncu MENÜYE DÖNÜNCE toplu odul olarak verilir!
		local pend = getPending(player.UserId)
		pend.score += finalScore
		pend.cash += earnedCash
		pend.xp += earnedXP
		pend.combos += 1

		if finalScore > (profile.BestDriftScore or 0) then
			profile.BestDriftScore = finalScore
		end
		if questProgressCallback then
			questProgressCallback(player, "bestCombo", finalScore, true)
		end

		driftBankedEv:FireClient(player, {
			kind = "pending",
			score = pend.score,
			cash = pend.cash,
			addedCash = earnedCash,
			addedScore = finalScore,
			combos = pend.combos,
			mult = mult,
		})
	end)

	-- Egzoz pop-bang efektini diger oyunculara yay
	exhaustPopEv.OnServerEvent:Connect(function(player)
		if not AntiExploitService.allow(player, "ExhaustPop", 0.25, 2) then
			return
		end
		local car = VehicleService.getPlayerCar(player)
		if car then
			exhaustPopEv:FireAllClients(car)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		DriftScoreService.payoutPendingRewards(player)
		activeDriftState[player.UserId] = nil
		local prefix = tostring(player.UserId) .. ":"
		for k in pairs(lastApexHit) do
			if string.sub(k, 1, #prefix) == prefix then
				lastApexHit[k] = nil
			end
		end
	end)

	-- Liderlik tablosu guncelleme
	task.spawn(function()
		while true do
			refreshLeaderboard()
			task.wait(8)
		end
	end)
end

return DriftScoreService
