--!strict
-- EconomyService.luau: Populer Roblox arac oyunlari (Driving Empire / Car Dealership Tycoon) modelinde
-- cok katmanli oyun ici para kazanma motoru:
-- 1) Sur-Kazan (KM basina arac prestij carpanli anlik nakit)
-- 2) 6 Adet Hiz Radari (Speed Traps: 1-3 Yildiz + Kisisel Rekor Bonusu)
-- 3) Yakin Makas Serisi (Near-Miss Zinciri: x1.0 -> x2.5)
-- 4) Porsche Galeri Pasif Kira Geliri (Garajdaki her arac her 60 sn'de pasif maas uretir!)
-- 5) Oynama Suresi Maas Sandiklari (3 / 8 / 15 / 25 / 40 dk)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local AntiExploitService = require(script.Parent:WaitForChild("AntiExploitService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))

local EconomyService = {}

local cashMultiplierCallback: ((Player) -> number)? = nil

local playerDriveBuffer: { [number]: number } = {}
local lastPlayerPos: { [number]: Vector3 } = {}
local nearMissStreak: { [number]: { count: number, lastTime: number } } = {}
local trapCooldowns: { [string]: number } = {}
local joinTimestamps: { [number]: number } = {}
local claimedPlaytime: { [number]: { [number]: boolean } } = {}

function EconomyService.setMultiplierCallback(cb: (Player) -> number)
	cashMultiplierCallback = cb
end

function EconomyService.calculateDealershipIncome(profile: any): (number, number)
	if not profile or type(profile.OwnedCars) ~= "table" then
		return 150, 1
	end
	local total = 0
	local count = 0
	for carId, isOwned in pairs(profile.OwnedCars) do
		if isOwned then
			local def = CarCatalog.get(carId)
			if def then
				total += (def.incomePerMin or 150)
				count += 1
			end
		end
	end
	return math.max(150, total), math.max(1, count)
end

function EconomyService.getSessionState(player: Player)
	local joinedAt = joinTimestamps[player.UserId] or os.time()
	local prof = DataService.getProfile(player)
	local income, ownedCount = EconomyService.calculateDealershipIncome(prof)
	return {
		playtimeSec = math.max(0, os.time() - joinedAt),
		claimed = claimedPlaytime[player.UserId] or {},
		dealershipIncome = income,
		ownedCarCount = ownedCount,
	}
end

local function getMult(player: Player): number
	return cashMultiplierCallback and cashMultiplierCallback(player) or 1.0
end

local function sendPopup(player: Player, tag: string, amount: number, detail: string, colorHex: string)
	Remotes.getEvent("EconomyPopup"):FireClient(player, {
		tag = tag,
		amount = amount,
		detail = detail,
		color = colorHex,
	})
end

function EconomyService.init()
	Players.PlayerAdded:Connect(function(player)
		joinTimestamps[player.UserId] = os.time()
		claimedPlaytime[player.UserId] = {}
		playerDriveBuffer[player.UserId] = 0
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		joinTimestamps[p.UserId] = joinTimestamps[p.UserId] or os.time()
		claimedPlaytime[p.UserId] = claimedPlaytime[p.UserId] or {}
		playerDriveBuffer[p.UserId] = 0
	end

	Players.PlayerRemoving:Connect(function(player)
		playerDriveBuffer[player.UserId] = nil
		lastPlayerPos[player.UserId] = nil
		nearMissStreak[player.UserId] = nil
		joinTimestamps[player.UserId] = nil
		claimedPlaytime[player.UserId] = nil
	end)

	-- 1. SUR-KAZAN (KM Basina Anlik Surus Parasi)
	Remotes.getEvent("DriveDistanceTick").OnServerEvent:Connect(function(player, claimedStuds)
		if not AntiExploitService.allow(player, "DriveDistanceTick", 0.6, 3) then
			return
		end
		if not AntiExploitService.isFiniteNumber(claimedStuds) then
			return
		end
		local car = VehicleService.getPlayerCar(player)
		local prof = DataService.getProfile(player)
		if not car or not car.PrimaryPart or not prof then
			return
		end

		-- Sunucu konum farki ile hile korumali dogrulama
		local curPos = car.PrimaryPart.Position
		local prevPos = lastPlayerPos[player.UserId]
		lastPlayerPos[player.UserId] = curPos
		local maxAllowedChunk = 520
		if prevPos then
			local realDist = (curPos - prevPos).Magnitude
			maxAllowedChunk = math.clamp(realDist * 1.45 + 60, 40, 600)
		end

		local safeStuds = math.clamp(claimedStuds, 0, maxAllowedChunk)
		local buf = (playerDriveBuffer[player.UserId] or 0) + safeStuds

		-- Her 500 stud (0.5 KM) suruste canli surus odulu yatir!
		local halfKmStuds = GameConfig.DRIVE_STUDS_PER_KM * 0.5
		if buf >= halfKmStuds then
			local chunks = math.floor(buf / halfKmStuds)
			buf -= chunks * halfKmStuds

			local carDef = CarCatalog.get(prof.ActiveCar or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
			local carPrestige = carDef and (carDef.driveMult or 1.0) or 1.0
			local mult = getMult(player)
			local reward = math.floor((GameConfig.DRIVE_CASH_PER_KM * 0.5) * chunks * carPrestige * mult)

			prof.Cash += reward
			prof.TotalKmDriven = math.floor(((prof.TotalKmDriven or 0) + 0.5 * chunks) * 10) / 10
			prof.SeasonXP = (prof.SeasonXP or 0) + 8 * chunks
			DataService.syncClient(player)
			sendPopup(player, "SUR-KAZAN", reward, string.format("%.1f KM (%.2fx Prestij)", prof.TotalKmDriven, carPrestige), "mint")
		end

		playerDriveBuffer[player.UserId] = buf
	end)

	-- 2. YAKIN MAKAS SERISI (Near-Miss Zincirleme Odulu!)
	Remotes.getEvent("NearMissTick").OnServerEvent:Connect(function(player)
		if not AntiExploitService.allow(player, "NearMissTick", 0.45, 3) then
			return
		end
		local car = VehicleService.getPlayerCar(player)
		local prof = DataService.getProfile(player)
		if not car or not car.PrimaryPart or not prof then
			return
		end
		local speed = car.PrimaryPart.AssemblyLinearVelocity.Magnitude
		if speed < GameConfig.NEAR_MISS_MIN_SPEED * 0.75 then
			return
		end

		local now = os.clock()
		local st = nearMissStreak[player.UserId]
		if not st or (now - st.lastTime) > 7.5 then
			st = { count = 1, lastTime = now }
		else
			st.count = math.min(6, st.count + 1)
			st.lastTime = now
		end
		nearMissStreak[player.UserId] = st

		local chainMult = 1 + (st.count - 1) * 0.30 -- x1.0 .. x2.5
		local reward = math.floor(GameConfig.NEAR_MISS_REWARD * chainMult * getMult(player))
		prof.Cash += reward
		prof.SeasonXP = (prof.SeasonXP or 0) + 10
		DataService.syncClient(player)
		sendPopup(player, "⚡ MAKAS x" .. tostring(st.count), reward, "Yakin gecis bonusu", "cyan")
	end)

	-- 3. OYNAMA SURESI MAAS SANDIKLARI (3 / 8 / 15 / 25 / 40 Dk)
	Remotes.getEvent("ClaimPlaytimeReward").OnServerEvent:Connect(function(player, rewardId)
		if type(rewardId) ~= "number" then
			return
		end
		local prof = DataService.getProfile(player)
		if not prof then
			return
		end
		local def = GameConfig.PLAYTIME_REWARDS[rewardId]
		if not def then
			return
		end
		local cl = claimedPlaytime[player.UserId] or {}
		claimedPlaytime[player.UserId] = cl
		if cl[rewardId] then
			return
		end
		local joinedAt = joinTimestamps[player.UserId] or os.time()
		local elapsedMin = (os.time() - joinedAt) / 60
		if elapsedMin < def.minutes then
			Remotes.getEvent("Notify"):FireClient(player, "SURE SANDIGI", string.format("Daha %.1f dk kaldi!", def.minutes - elapsedMin), Color3.fromRGB(255, 198, 62))
			return
		end

		cl[rewardId] = true
		local cash = math.floor(def.cash * getMult(player))
		prof.Cash += cash
		prof.Trophies = (prof.Trophies or 0) + def.trophies
		prof.SeasonXP = (prof.SeasonXP or 0) + 90
		DataService.syncClient(player)
		sendPopup(player, "🎁 SURE ODULU", cash, "+" .. tostring(def.trophies) .. " Kupa eklendi!", "gold")
	end)

	-- 4. CANLI HIZ RADARLARI (6 Speed Trap Lazer Kapisi Tarayicisi)
	local trapAccum = 0
	RunService.Heartbeat:Connect(function(dt)
		trapAccum += dt
		if trapAccum < 0.16 then
			return
		end
		trapAccum = 0
		local now = os.clock()

		for userId, car in pairs(VehicleService.getAllCars()) do
			local ch = car.PrimaryPart
			local p = Players:GetPlayerByUserId(userId)
			if ch and p then
				local spdStuds = Vector3.new(ch.AssemblyLinearVelocity.X, 0, ch.AssemblyLinearVelocity.Z).Magnitude
				if spdStuds >= 26 then
					for _, trap in ipairs(WorldBuilder.SpeedTraps) do
						if (ch.Position - trap.part.Position).Magnitude <= 26 then
							local key = tostring(userId) .. ":" .. tostring(trap.id)
							if not trapCooldowns[key] or (now - trapCooldowns[key]) >= GameConfig.SPEED_TRAP_COOLDOWN_SEC then
								trapCooldowns[key] = now
								local prof = DataService.getProfile(p)
								if prof then
									local kmh = math.floor(spdStuds * 2.05 + 0.5)
									local stars = (kmh >= 185 and 3) or (kmh >= 150 and 2) or 1
									local basePay = (stars == 3 and 950) or (stars == 2 and 550) or 300

									prof.SpeedTrapRecords = prof.SpeedTrapRecords or {}
									local recKey = "T" .. tostring(trap.id)
									local prevBest = prof.SpeedTrapRecords[recKey] or 0
									local isNewRecord = kmh > prevBest
									if isNewRecord then
										prof.SpeedTrapRecords[recKey] = kmh
										basePay += 750
									end

									local finalPay = math.floor(basePay * getMult(p))
									prof.Cash += finalPay
									prof.SeasonXP = (prof.SeasonXP or 0) + 25 * stars
									DataService.syncClient(p)

									local starTxt = string.rep("★", stars)
									local recTxt = isNewRecord and " • YENI REKOR!" or ""
									sendPopup(p, "📸 RADAR " .. tostring(kmh) .. " KM/H", finalPay, starTxt .. " " .. trap.name .. recTxt, "gold")
								end
							end
						end
					end
				end
			end
		end
	end)

	-- 5. PORSCHE GALERI PASIF KIRA GELIRI (Her 60 saniyede bir sahip olunan araclardan otomatik maas!)
	task.spawn(function()
		while true do
			task.wait(GameConfig.DEALERSHIP_PAYOUT_SEC)
			for _, player in ipairs(Players:GetPlayers()) do
				local prof = DataService.getProfile(player)
				if prof then
					local baseIncome, carCount = EconomyService.calculateDealershipIncome(prof)
					local finalPay = math.floor(baseIncome * getMult(player))
					prof.Cash += finalPay
					DataService.syncClient(player)
					sendPopup(player, "🏢 GALERI MAASI", finalPay, tostring(carCount) .. " Porsche koleksiyon geliri", "mint")
				end
			end
		end
	end)
end

return EconomyService
