--!strict
-- init.server.luau: Sade ve Net Oyun Akisi:
-- 1) Oyuncu 3D Porsche Lobi Garajinda baslar (InLobby = true)
-- 2) Lobide istedigi Porsche'yi secer / modifiye eder
-- 3) "HARITAYA KATIL" (JoinOpenMap) ile herkese acik TEK GUNLUK HARITAYA (Daily Rotating Map) katilir!
-- 4) Her UTC gununde (veya Studio'da test butonuyla) aktif gunluk harita otomatik yenilenir.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

Remotes.init()

local WorldBuilder = require(script:WaitForChild("WorldBuilder"))
local DataService = require(script:WaitForChild("DataService"))
local VehicleService = require(script:WaitForChild("VehicleService"))
local WeatherService = require(script:WaitForChild("WeatherService"))
local QuestService = require(script:WaitForChild("QuestService"))
local GarageService = require(script:WaitForChild("GarageService"))
local MonetizationService = require(script:WaitForChild("MonetizationService"))
local DriftScoreService = require(script:WaitForChild("DriftScoreService"))
local EconomyService = require(script:WaitForChild("EconomyService"))
local MultiplayerRaceService = require(script:WaitForChild("MultiplayerRaceService"))
local StreetMeetService = require(script:WaitForChild("StreetMeetService"))
local PresetChatService = require(script:WaitForChild("PresetChatService"))
local AIDriftRivalsService = require(script:WaitForChild("AIDriftRivalsService"))

-- 1. Lobi Garaji + Bugunun Tek Acik Haritasini Kur
WorldBuilder.build()

-- 2. Servisleri baslat
DataService.init()
WeatherService.init()
VehicleService.init()
GarageService.init()
QuestService.init()
MonetizationService.init()
AIDriftRivalsService.init()
DriftScoreService.init()
EconomyService.init()
MultiplayerRaceService.init()
StreetMeetService.init()
PresetChatService.init()

-- 3. Bagimliliklar
GarageService.setHasPassCallback(MonetizationService.hasGamepass)
DriftScoreService.setQuestCallback(QuestService.addProgress)
DriftScoreService.setMultiplierCallback(MonetizationService.getCashMultiplier)
EconomyService.setMultiplierCallback(MonetizationService.getCashMultiplier)
MultiplayerRaceService.setMultiplierCallback(MonetizationService.getCashMultiplier)
StreetMeetService.setQuestCallback(QuestService.addProgress)

local joinSlotCounter = 0

local function buildDailyMapInfo()
	local def = RoadNetwork.getActiveMapDef()
	return {
		id = def.id,
		index = def.index,
		totalMaps = #RoadNetwork.MAPS,
		name = def.name,
		subtitle = def.subtitle,
		checkpointCount = def.checkpointCount,
		secondsLeft = RoadNetwork.getSecondsUntilNextMap(),
	}
end

local function switchActiveMap(newMapId: string)
	WorldBuilder.buildDailyMap(newMapId)
	AIDriftRivalsService.rebuildForActiveMap()
	MultiplayerRaceService.resetAllForMapChange()

	-- Haritada surus yapan oyunculari yeni gunun haritasinin baslangic duzlugune tasi
	local slot = 1
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("InLobby") ~= true then
			local spawnCF = RoadNetwork.getTrackSpawnCFrame(slot)
			slot += 1
			VehicleService.spawnCar(p, nil, spawnCF, true)
			MultiplayerRaceService.resetPlayerLap(p)
		end
	end

	Remotes.getEvent("DailyMapChanged"):FireAllClients(buildDailyMapInfo())
end

-- 4. Lobi -> Secilen veya Aktif Acik Haritaya Katilma (JoinOpenMap)
Remotes.getFunction("JoinOpenMap").OnServerInvoke = function(player, requestedMapId)
	local prof = DataService.getProfile(player)
	if not prof then
		return { ok = false }
	end
	if type(requestedMapId) == "string" and RoadNetwork.MAPS_BY_ID[requestedMapId] then
		if RoadNetwork.getActiveMapDef().id ~= requestedMapId then
			switchActiveMap(requestedMapId)
		end
	end
	player:SetAttribute("InLobby", false)
	joinSlotCounter = (joinSlotCounter % 24) + 1
	local spawnCF = VehicleService.getFreeTrackSpawnCFrame(player)
	VehicleService.spawnCar(player, prof.ActiveCar, spawnCF, true)
	MultiplayerRaceService.resetPlayerLap(player)
	return {
		ok = true,
		dailyMap = buildDailyMapInfo(),
	}
end

-- Pist Secme Sistemi (7 farkli Formula Drift / Ebisu / Tokyo / Weissach Touge haritasi arasindan aninda secim!)
local lastMapSwitchClock = 0
Remotes.getFunction("SelectMap").OnServerInvoke = function(player, mapId)
	if type(mapId) ~= "string" or not RoadNetwork.MAPS_BY_ID[mapId] then
		return { ok = false, message = "Gecersiz pist secimi." }
	end
	local now = os.clock()
	if (now - lastMapSwitchClock) < 0.8 and not GameConfig.isOwner(player) then
		return { ok = false, message = "Lutfen bir saniye bekleyin." }
	end
	lastMapSwitchClock = now
	if RoadNetwork.getActiveMapDef().id ~= mapId then
		switchActiveMap(mapId)
	end
	return {
		ok = true,
		dailyMap = buildDailyMapInfo(),
	}
end

-- 5. Haritadan Lobi Garajina Geri Donme (ReturnToLobby) -> Biriken TUM Drift Odullerini Burada Ver!
Remotes.getEvent("ReturnToLobby").OnServerEvent:Connect(function(player)
	DriftScoreService.payoutPendingRewards(player)
	player:SetAttribute("InLobby", true)
	VehicleService.despawnCar(player)
	if player.Character and player.Character.PrimaryPart then
		player.Character:PivotTo(CFrame.new(WorldBuilder.LOBBY_ORIGIN + Vector3.new(0, 3, 32)))
	end
end)

-- Siradaki Piste Hizli Gecis
Remotes.getEvent("CycleDailyMapTest").OnServerEvent:Connect(function(_player)
	local cur = RoadNetwork.getActiveMapDef()
	local nextIdx = (cur.index % #RoadNetwork.MAPS) + 1
	switchActiveMap(RoadNetwork.MAPS[nextIdx].id)
end)

Remotes.getFunction("TeleportToZone").OnServerInvoke = function(player, _zoneId)
	if player:GetAttribute("InLobby") == true then
		return { ok = false }
	end
	local spawnCF = VehicleService.getFreeTrackSpawnCFrame(player)
	VehicleService.spawnCar(player, nil, spawnCF, true)
	MultiplayerRaceService.resetPlayerLap(player)
	return { ok = true }
end

-- 6. Ilk Yukleme Durumu
Remotes.getFunction("GetInitialState").OnServerInvoke = function(player)
	local prof = DataService.getProfile(player)
	if not prof then
		prof = DataService.loadProfile(player)
	end
	return {
		profile = prof,
		inLobby = (player:GetAttribute("InLobby") ~= false),
		dailyMap = buildDailyMapInfo(),
		weather = WeatherService.getState(),
		race = MultiplayerRaceService.getStatePayload(),
		economy = EconomyService.getSessionState(player),
		multiplier = MonetizationService.getCashMultiplier(player),
		version = GameConfig.GAME_VERSION,
	}
end

-- 7. Oyuncu Girisi -> HER ZAMAN LOBIDE BASLA!
local function placeCharacterInLobby(player: Player, character: Model)
	task.wait(0.15)
	if player.Parent and character.Parent and player:GetAttribute("InLobby") ~= false then
		character:PivotTo(CFrame.new(WorldBuilder.LOBBY_ORIGIN + Vector3.new(0, 3, 32)))
		DataService.syncClient(player)
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("InLobby", true)
	DataService.loadProfile(player)
	player.CharacterAdded:Connect(function(char)
		if player:GetAttribute("InLobby") ~= false then
			placeCharacterInLobby(player, char)
		else
			-- Haritada iken karakter yenilenirse aracini bos bir baslangic grid noktasinda tekrar ver
			task.wait(0.25)
			if player.Parent then
				VehicleService.spawnCar(player, nil, VehicleService.getFreeTrackSpawnCFrame(player), true)
			end
		end
	end)
	if player.Character then
		task.spawn(placeCharacterInLobby, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

-- 8. Otomatik Gunluk Harita Degisimi Izleyicisi (UTC 00:00 gecisinde haritayi otomatik yeniler!)
local currentDayKey = RoadNetwork.getDayKey()
task.spawn(function()
	while true do
		task.wait(30)
		local nowDay = RoadNetwork.getDayKey()
		if nowDay ~= currentDayKey then
			currentDayKey = nowDay
			local newDef = RoadNetwork.getDailyMapDef()
			switchActiveMap(newDef.id)
		end
	end
end)

print("[DriftMeet] Lobi + Gunluk Harita Sunucusu hazir! Aktif Harita: " .. RoadNetwork.getActiveMapDef().name)
