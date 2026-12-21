--!strict
-- MultiplayerRaceService.luau: Tek Acik Gunluk Harita uzerinde:
-- 1) Her zaman aktif DOGRU SIRALI, DUVARSIZ 10 Checkpoint & Tur suresi / Tur nakit odulu sistemi!
-- 2) Cok Oyunculu (Multiplayer) Yaris Lobisi (Ayni duvarsiz 10 checkpoint'i kullanir — sahneye HICBIR duvar koymaz!)
-- 3) Diger oyuncularin yanina tek tikla isinlanma ve canli duman/fren senkronu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarBuilder = require(Shared:WaitForChild("CarBuilder"))
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

local AntiExploitService = require(script.Parent:WaitForChild("AntiExploitService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

local MultiplayerRaceService = {}

local cashMultiplierCallback: ((Player) -> number)? = nil

function MultiplayerRaceService.setMultiplierCallback(cb: (Player) -> number)
	cashMultiplierCallback = cb
end

-- Serbest Surus Sirali Checkpoint Takibi (Her oyuncu CP 1 -> 2 -> ... -> 10 sirasiyla gecer!)
type FreeLapState = {
	nextCp: number,
	lapStartClock: number,
	lapsCompleted: number,
	bestLapSec: number,
}

type RacerEntry = {
	id: string,
	isBot: boolean,
	player: Player?,
	botModel: Model?,
	name: string,
	carName: string,
	checkpointIdx: number,
	finished: boolean,
	finishTime: number,
	rank: number,
	botNodeFloat: number,
	botSpeedNodes: number,
}

local freeLapStates: { [number]: FreeLapState } = {}
local phase = "idle" -- "idle" | "lobby" | "countdown" | "active" | "results"
local phaseTimer = 0
local raceStartClock = 0
local racers: { RacerEntry } = {}
local botFolder: Folder? = nil
local finishedCount = 0

local function getMult(player: Player): number
	return cashMultiplierCallback and cashMultiplierCallback(player) or 1.0
end

function MultiplayerRaceService.resetPlayerLap(player: Player)
	local cps = RoadNetwork.getActiveCheckpoints()
	local st: FreeLapState = {
		nextCp = 1,
		lapStartClock = os.clock(),
		lapsCompleted = freeLapStates[player.UserId] and freeLapStates[player.UserId].lapsCompleted or 0,
		bestLapSec = freeLapStates[player.UserId] and freeLapStates[player.UserId].bestLapSec or 0,
	}
	freeLapStates[player.UserId] = st
	local firstCp = cps[1]
	Remotes.getEvent("CheckpointProgress"):FireClient(player, {
		nextCp = 1,
		totalCp = #cps,
		nextPos = firstCp and firstCp.pos or Vector3.zero,
		laps = st.lapsCompleted,
		bestLapSec = st.bestLapSec,
		lastLapSec = 0,
	})
end

function MultiplayerRaceService.resetAllForMapChange()
	if botFolder then
		botFolder:Destroy()
		botFolder = nil
	end
	table.clear(racers)
	phase = "idle"
	phaseTimer = 0
	for _, p in ipairs(Players:GetPlayers()) do
		freeLapStates[p.UserId] = nil
		if p:GetAttribute("InLobby") ~= true then
			MultiplayerRaceService.resetPlayerLap(p)
		end
	end
end

local function buildRacePayload()
	local mapDef = RoadNetwork.getActiveMapDef()
	local cps = RoadNetwork.getActiveCheckpoints()

	local standings = {}
	for _, r in ipairs(racers) do
		table.insert(standings, {
			name = r.name,
			carName = r.carName,
			isBot = r.isBot,
			userId = r.player and r.player.UserId or 0,
			cp = r.checkpointIdx,
			totalCp = #cps,
			rank = r.rank,
			finished = r.finished,
			finishTime = r.finishTime,
		})
	end

	local nextCpByUser: { [string]: Vector3 } = {}
	for _, r in ipairs(racers) do
		if r.player and not r.finished then
			local targetCp = cps[math.clamp(r.checkpointIdx + 1, 1, math.max(1, #cps))]
			if targetCp then
				nextCpByUser[tostring(r.player.UserId)] = targetCp.pos
			end
		end
	end

	local onlinePlayers = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local prof = DataService.getProfile(p)
		local cdef = prof and CarCatalog.get(prof.ActiveCar or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
		table.insert(onlinePlayers, {
			userId = p.UserId,
			name = p.DisplayName,
			inLobby = (p:GetAttribute("InLobby") == true),
			carName = cdef and cdef.name or "Weissach 944",
			racesWon = prof and math.floor(prof.RacesWon or 0) or 0,
		})
	end

	return {
		phase = phase,
		raceId = mapDef.id,
		title = mapDef.name,
		timeLeft = math.max(0, math.ceil(phaseTimer)),
		standings = standings,
		nextCheckpoints = nextCpByUser,
		onlinePlayers = onlinePlayers,
	}
end

local function broadcastRaceState()
	Remotes.getEvent("RaceStateUpdated"):FireAllClients(buildRacePayload())
end

function MultiplayerRaceService.getStatePayload()
	return buildRacePayload()
end

function MultiplayerRaceService.openLobby(starter: Player)
	if starter:GetAttribute("InLobby") == true then
		return
	end
	if phase ~= "idle" then
		MultiplayerRaceService.joinLobby(starter)
		return
	end
	table.clear(racers)
	finishedCount = 0
	phase = "lobby"
	phaseTimer = GameConfig.RACE_LOBBY_WAIT_SEC

	MultiplayerRaceService.joinLobby(starter)
	local mapDef = RoadNetwork.getActiveMapDef()
	Remotes.getEvent("Notify"):FireAllClients(
		"🏁 YARIS LOBISI ACILDI",
		starter.DisplayName .. " '" .. mapDef.name .. "' yarisini baslatti!",
		Color3.fromRGB(56, 245, 148)
	)
	broadcastRaceState()
end

function MultiplayerRaceService.joinLobby(player: Player)
	if phase ~= "lobby" or #racers >= 8 then
		return
	end
	if player:GetAttribute("InLobby") == true then
		return
	end
	for _, r in ipairs(racers) do
		if r.player == player then
			return
		end
	end
	local prof = DataService.getProfile(player)
	local cdef = prof and CarCatalog.get(prof.ActiveCar or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
	table.insert(racers, {
		id = "P_" .. tostring(player.UserId),
		isBot = false,
		player = player,
		botModel = nil,
		name = player.DisplayName,
		carName = cdef and cdef.name or "Weissach 944",
		checkpointIdx = 0,
		finished = false,
		finishTime = 0,
		rank = #racers + 1,
		botNodeFloat = 1,
		botSpeedNodes = 0,
	})
	broadcastRaceState()
end

local function beginCountdown()
	if botFolder then
		botFolder:Destroy()
	end
	local bf = Instance.new("Folder")
	bf.Name = "ActiveRaceBots"
	bf.Parent = workspace
	botFolder = bf

	-- Tek oyuncu baslattiysa yanina 2 temiz AI Porsche ekle
	if #racers < 2 then
		local botSpecs = {
			{ name = "AI • 911 Turbo S", carId = "Stuttgart992T", speedNodes = 3.45, neon = "neon_cyan" },
			{ name = "AI • Cayman GT4", carId = "Cayman718GT4", speedNodes = 3.20, neon = "neon_pink" },
		}
		for _, bs in ipairs(botSpecs) do
			local slotCF = RoadNetwork.getTrackSpawnCFrame(#racers + 1)
			local bm = CarBuilder.buildCar(bs.carId, { paint = "stock", neon = bs.neon }, slotCF, bs.name, true)
			for _, d in ipairs(bm:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CanCollide = false
					d.Anchored = true
				end
			end
			bm.Parent = bf
			table.insert(racers, {
				id = "BOT_" .. bs.carId,
				isBot = true,
				player = nil,
				botModel = bm,
				name = bs.name,
				carName = (CarCatalog.get(bs.carId) :: any).name,
				checkpointIdx = 0,
				finished = false,
				finishTime = 0,
				rank = #racers + 1,
				botNodeFloat = 1,
				botSpeedNodes = bs.speedNodes,
			})
		end
	end

	for idx, r in ipairs(racers) do
		r.rank = idx
		r.checkpointIdx = 0
		r.finished = false
		if r.player then
			local slotCF = RoadNetwork.getTrackSpawnCFrame(idx)
			VehicleService.spawnCar(r.player, nil, slotCF, true)
		end
	end

	phase = "countdown"
	phaseTimer = GameConfig.RACE_COUNTDOWN_SEC
	broadcastRaceState()
end

local function rewardFinishedRacer(r: RacerEntry)
	if not r.player then
		return
	end
	local prof = DataService.getProfile(r.player)
	if not prof then
		return
	end
	local tierReward = GameConfig.RACE_REWARDS[r.rank] or GameConfig.RACE_REWARDS.default
	local cash = math.floor(tierReward.cash * getMult(r.player))

	prof.Cash += cash
	prof.Trophies = (prof.Trophies or 0) + tierReward.trophies
	prof.SeasonXP = (prof.SeasonXP or 0) + tierReward.xp
	if r.rank == 1 then
		prof.RacesWon = (prof.RacesWon or 0) + 1
	end
	DataService.syncClient(r.player)
	Remotes.getEvent("EconomyPopup"):FireClient(r.player, {
		tag = string.format("🏁 YARIS #%d", r.rank),
		amount = cash,
		detail = string.format("+%d Kupa • %.1f sn", tierReward.trophies, r.finishTime),
		color = "gold",
	})
end

local function endRace()
	if botFolder then
		botFolder:Destroy()
		botFolder = nil
	end
	for _, r in ipairs(racers) do
		if r.player and r.player.Parent and r.player:GetAttribute("InLobby") ~= true then
			MultiplayerRaceService.resetPlayerLap(r.player)
		end
	end
	table.clear(racers)
	phase = "idle"
	phaseTimer = 0
	broadcastRaceState()
end

local function isPlayerInActiveRace(player: Player): boolean
	if phase ~= "countdown" and phase ~= "active" then
		return false
	end
	for _, r in ipairs(racers) do
		if r.player == player then
			return true
		end
	end
	return false
end

-- Serbest Surus Sirali Checkpoint ve Tur Odulu Kontrolu
local function updateFreeDriveCheckpoints()
	local cps = RoadNetwork.getActiveCheckpoints()
	if #cps == 0 then
		return
	end

	for userId, car in pairs(VehicleService.getAllCars()) do
		local player = Players:GetPlayerByUserId(userId)
		if player and player:GetAttribute("InLobby") ~= true and not isPlayerInActiveRace(player) and car.PrimaryPart then
			local st = freeLapStates[userId]
			if not st then
				MultiplayerRaceService.resetPlayerLap(player)
				st = freeLapStates[userId]
			end
			if st then
				local targetCp = cps[st.nextCp]
				if targetCp then
					local carPos = car.PrimaryPart.Position
					local dx = carPos.X - targetCp.pos.X
					local dz = carPos.Z - targetCp.pos.Z
					local flatDist = math.sqrt(dx * dx + dz * dz)
					if flatDist <= (targetCp.halfWidth + 55) and math.abs(carPos.Y - targetCp.pos.Y) <= 55 then
						local prof = DataService.getProfile(player)
						local carDef = prof and CarCatalog.get(prof.ActiveCar or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
						local prestige = carDef and (carDef.driveMult or 1.0) or 1.0
						local mult = getMult(player)

						if targetCp.isFinish then
							-- Tam Tur Tamamlandi!
							local lapSec = math.max(5, math.floor((os.clock() - st.lapStartClock) * 10) / 10)
							st.lapsCompleted += 1
							local isRecord = (st.bestLapSec == 0) or (lapSec < st.bestLapSec)
							if isRecord then
								st.bestLapSec = lapSec
							end
							st.nextCp = 1
							st.lapStartClock = os.clock()

							if prof then
								local baseLapCash = 2200 + (isRecord and 800 or 0)
								local lapPay = math.floor(baseLapCash * prestige * mult)
								prof.Cash += lapPay
								prof.Trophies = (prof.Trophies or 0) + 2
								prof.SeasonXP = (prof.SeasonXP or 0) + 75
								DataService.syncClient(player)
								Remotes.getEvent("EconomyPopup"):FireClient(player, {
									tag = string.format("🏁 TUR #%d (%.1fs)", st.lapsCompleted, lapSec),
									amount = lapPay,
									detail = isRecord and "En Iyi Tur + 2 Kupa!" or "+2 Kupa",
									color = "gold",
								})
							end

							local firstCp = cps[1]
							Remotes.getEvent("CheckpointProgress"):FireClient(player, {
								nextCp = 1,
								totalCp = #cps,
								nextPos = firstCp.pos,
								laps = st.lapsCompleted,
								bestLapSec = st.bestLapSec,
								lastLapSec = lapSec,
							})
						else
							-- Ara Checkpoint Gecildi!
							st.nextCp += 1
							if prof then
								local cpPay = math.floor(160 * prestige * mult)
								prof.Cash += cpPay
								prof.SeasonXP = (prof.SeasonXP or 0) + 10
								DataService.syncClient(player)
								Remotes.getEvent("EconomyPopup"):FireClient(player, {
									tag = string.format("✓ CP %d/%d", targetCp.index, #cps),
									amount = cpPay,
									detail = "Sirali gecis odulu",
									color = "cyan",
								})
							end
							local nxt = cps[st.nextCp]
							Remotes.getEvent("CheckpointProgress"):FireClient(player, {
								nextCp = st.nextCp,
								totalCp = #cps,
								nextPos = nxt and nxt.pos or Vector3.zero,
								laps = st.lapsCompleted,
								bestLapSec = st.bestLapSec,
								lastLapSec = 0,
							})
						end
					end
				end
			end
		end
	end
end

local function updateActiveRace(dt: number)
	local cps = RoadNetwork.getActiveCheckpoints()
	local nodes = RoadNetwork.getActiveNodes()
	if phase ~= "active" or #cps == 0 or #nodes == 0 then
		return
	end

	local totalNodes = #nodes
	local nowElapsed = os.clock() - raceStartClock

	for _, r in ipairs(racers) do
		if not r.finished then
			local checkPos: Vector3? = nil
			if r.isBot and r.botModel then
				r.botNodeFloat += r.botSpeedNodes * dt
				local idxA = ((math.floor(r.botNodeFloat) - 1) % totalNodes) + 1
				local idxB = (idxA % totalNodes) + 1
				local alpha = r.botNodeFloat - math.floor(r.botNodeFloat)
				local pos = nodes[idxA].pos:Lerp(nodes[idxB].pos, alpha) + Vector3.new(0, 1.5, 0)
				local lookPos = nodes[idxB].pos + Vector3.new(0, 1.5, 0)
				r.botModel:PivotTo(CFrame.lookAt(pos, lookPos))
				checkPos = pos
			elseif r.player then
				local car = VehicleService.getPlayerCar(r.player)
				if car and car.PrimaryPart then
					checkPos = car.PrimaryPart.Position
				end
			end

			local nextCp = cps[r.checkpointIdx + 1]
			if checkPos and nextCp then
				local dx = checkPos.X - nextCp.pos.X
				local dz = checkPos.Z - nextCp.pos.Z
				if math.sqrt(dx * dx + dz * dz) <= (nextCp.halfWidth + 10) and math.abs(checkPos.Y - nextCp.pos.Y) <= 12 then
					r.checkpointIdx += 1
				end
			end

			if r.checkpointIdx >= #cps then
				r.finished = true
				finishedCount += 1
				r.rank = finishedCount
				r.finishTime = math.floor(nowElapsed * 10) / 10
				rewardFinishedRacer(r)
			end
		end
	end

	local unfinishedHumans = 0
	table.sort(racers, function(a, b)
		if a.finished ~= b.finished then
			return a.finished
		end
		if a.finished and b.finished then
			return a.rank < b.rank
		end
		if a.checkpointIdx ~= b.checkpointIdx then
			return a.checkpointIdx > b.checkpointIdx
		end
		local nextCp = cps[math.min(#cps, a.checkpointIdx + 1)]
		if not nextCp then
			return a.id < b.id
		end
		local posA = (a.isBot and a.botModel and a.botModel:GetPivot().Position)
			or (a.player and VehicleService.getPlayerCar(a.player) and (VehicleService.getPlayerCar(a.player) :: Model).PrimaryPart and ((VehicleService.getPlayerCar(a.player) :: Model).PrimaryPart :: BasePart).Position)
			or Vector3.zero
		local posB = (b.isBot and b.botModel and b.botModel:GetPivot().Position)
			or (b.player and VehicleService.getPlayerCar(b.player) and (VehicleService.getPlayerCar(b.player) :: Model).PrimaryPart and ((VehicleService.getPlayerCar(b.player) :: Model).PrimaryPart :: BasePart).Position)
			or Vector3.zero
		return (posA - nextCp.pos).Magnitude < (posB - nextCp.pos).Magnitude
	end)

	for i, r in ipairs(racers) do
		if not r.finished then
			r.rank = i
			if not r.isBot and r.player and r.player.Parent then
				unfinishedHumans += 1
			end
		end
	end

	if unfinishedHumans == 0 then
		phase = "results"
		phaseTimer = 7
		broadcastRaceState()
	end
end

function MultiplayerRaceService.init()
	Remotes.getEvent("RaceAction").OnServerEvent:Connect(function(player, action)
		if not AntiExploitService.allow(player, "RaceAction", 0.5, 3) then
			return
		end
		if action == "start" then
			MultiplayerRaceService.openLobby(player)
		elseif action == "join" then
			MultiplayerRaceService.joinLobby(player)
		elseif action == "leave" then
			for i, r in ipairs(racers) do
				if r.player == player then
					table.remove(racers, i)
					broadcastRaceState()
					break
				end
			end
		end
	end)

	Remotes.getEvent("TeleportToPlayer").OnServerEvent:Connect(function(player, targetUserId)
		if not AntiExploitService.allow(player, "TeleportToPlayer", 1.5, 2) then
			return
		end
		if player:GetAttribute("InLobby") == true then
			return
		end
		if type(targetUserId) ~= "number" or targetUserId == player.UserId then
			return
		end
		local targetPlayer = Players:GetPlayerByUserId(targetUserId)
		if not targetPlayer or targetPlayer:GetAttribute("InLobby") == true then
			return
		end
		local targetCar = VehicleService.getPlayerCar(targetPlayer)
		if targetCar and targetCar.PrimaryPart then
			local targetCF = targetCar.PrimaryPart.CFrame * CFrame.new(11, 1.5, 8)
			VehicleService.spawnCar(player, nil, targetCF, true)
			Remotes.getEvent("Notify"):FireClient(player, "MULTIPLAYER", targetPlayer.DisplayName .. " yanina katildin!", Color3.fromRGB(0, 224, 255))
		end
	end)

	local visualSyncEv = Remotes.getEvent("CarVisualSync")
	visualSyncEv.OnServerEvent:Connect(function(player, isDrifting, isBraking, lightsOn)
		if not AntiExploitService.allow(player, "CarVisualSync", 0.18, 4) then
			return
		end
		local car = VehicleService.getPlayerCar(player)
		if car then
			visualSyncEv:FireAllClients(car, isDrifting == true, isBraking == true, lightsOn ~= false)
		end
	end)

	Players.PlayerAdded:Connect(function()
		task.delay(1.0, broadcastRaceState)
	end)
	Players.PlayerRemoving:Connect(function(player)
		freeLapStates[player.UserId] = nil
		for i = #racers, 1, -1 do
			if racers[i].player == player then
				table.remove(racers, i)
			end
		end
		task.defer(broadcastRaceState)
	end)

	local syncAccum = 0
	local cpAccum = 0
	RunService.Heartbeat:Connect(function(dt)
		-- Cok oyunculu optimizasyonu: Serbest checkpoint taramasi 60 Hz yerine 10 Hz!
		cpAccum += dt
		if cpAccum >= 0.10 then
			cpAccum = 0
			updateFreeDriveCheckpoints()
		end
		if phase == "active" then
			updateActiveRace(dt)
			syncAccum += dt
			if syncAccum >= 0.35 then
				syncAccum = 0
				broadcastRaceState()
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			if phase == "lobby" then
				phaseTimer -= 1
				if phaseTimer <= 0 then
					if #racers == 0 then
						endRace()
					else
						beginCountdown()
					end
				else
					broadcastRaceState()
				end
			elseif phase == "countdown" then
				phaseTimer -= 1
				if phaseTimer <= 0 then
					phase = "active"
					phaseTimer = GameConfig.RACE_MAX_TIME_SEC
					raceStartClock = os.clock()
				end
				broadcastRaceState()
			elseif phase == "active" then
				phaseTimer -= 1
				if phaseTimer <= 0 then
					phase = "results"
					phaseTimer = 7
					broadcastRaceState()
				end
			elseif phase == "results" then
				phaseTimer -= 1
				if phaseTimer <= 0 then
					endRace()
				end
			end
		end
	end)
end

return MultiplayerRaceService
