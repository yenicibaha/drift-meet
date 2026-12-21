--!strict
-- StreetMeetService.luau: 30 dakikalik otomatik Street Meet, oylama ve podyum odulleri

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

local StreetMeetService = {}

local phase = "countdown" -- "countdown" | "voting" | "results"
local timer = GameConfig.MEET_INTERVAL_SEC
local currentLocation = GameConfig.MEET_LOCATIONS[1]
local participants: { [number]: { userId: number, name: string, carName: string, styleVotes: number, tandemVotes: number } } = {}
local votedStyle: { [number]: boolean } = {}
local votedTandem: { [number]: boolean } = {}
local lastResults = {}
local questProgressCallback: ((Player, string, number, boolean?) -> ())? = nil

function StreetMeetService.setQuestCallback(cb: (Player, string, number, boolean?) -> ())
	questProgressCallback = cb
end

local function buildStatePayload()
	local list = {}
	for _, entry in pairs(participants) do
		table.insert(list, entry)
	end
	table.sort(list, function(a, b)
		return (a.styleVotes + a.tandemVotes) > (b.styleVotes + b.tandemVotes)
	end)
	return {
		phase = phase,
		timeLeft = math.max(0, math.floor(timer)),
		location = currentLocation,
		participants = list,
		results = lastResults,
	}
end

local function broadcastState()
	Remotes.getEvent("MeetStateUpdated"):FireAllClients(buildStatePayload())
end

function StreetMeetService.teleportPlayerToMeet(player: Player, slotHint: number?)
	if player:GetAttribute("InLobby") == true then
		return
	end
	local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))
	local idx = slotHint or ((player.UserId % 8) + 1)
	local lookCF = RoadNetwork.getTrackSpawnCFrame(idx)
	VehicleService.spawnCar(player, nil, lookCF, true)
end

function StreetMeetService.startMeetNow()
	if phase == "voting" then
		return
	end
	currentLocation = GameConfig.MEET_LOCATIONS[math.random(1, #GameConfig.MEET_LOCATIONS)]
	table.clear(participants)
	table.clear(votedStyle)
	table.clear(votedTandem)
	lastResults = {}

	phase = "voting"
	timer = GameConfig.MEET_VOTING_SEC
	VehicleService.setMeetGhostOverride(true)

	local slot = 1
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("InLobby") ~= true then
			local prof = DataService.getProfile(p)
			local carDef = prof and CarCatalog.get(prof.ActiveCar or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
			participants[p.UserId] = {
				userId = p.UserId,
				name = p.DisplayName,
				carName = carDef and carDef.name or "Weissach 944 Turbo",
				styleVotes = 0,
				tandemVotes = 0,
			}
			slot = (slot % 8) + 1
		end
	end

	Remotes.getEvent("Notify"):FireAllClients("STREET MEET BASLADI!", currentLocation.name .. " alaninda oylama acik!", Color3.fromRGB(0, 232, 255))
	broadcastState()
end

local function finishMeet()
	local ranked = {}
	for _, entry in pairs(participants) do
		table.insert(ranked, {
			userId = entry.userId,
			name = entry.name,
			carName = entry.carName,
			total = entry.styleVotes + entry.tandemVotes,
			styleVotes = entry.styleVotes,
			tandemVotes = entry.tandemVotes,
		})
	end
	table.sort(ranked, function(a, b)
		return a.total > b.total
	end)

	lastResults = {}
	for i = 1, math.min(3, #ranked) do
		local r = ranked[i]
		local rew = GameConfig.MEET_PODIUM_REWARDS[i]
		table.insert(lastResults, {
			rank = i,
			name = r.name,
			carName = r.carName,
			votes = r.total,
			rewardCash = rew.cash,
			rewardTrophies = rew.trophies,
		})
		local p = Players:GetPlayerByUserId(r.userId)
		if p then
			local prof = DataService.getProfile(p)
			if prof then
				prof.Cash += rew.cash
				prof.Trophies += rew.trophies
				prof.SeasonXP += rew.xp
				DataService.syncClient(p)
				Remotes.getEvent("Notify"):FireClient(p, "PODYUM #" .. tostring(i) .. "!", "+$" .. tostring(rew.cash) .. " • +" .. tostring(rew.trophies) .. " Kupa", Color3.fromRGB(255, 206, 62))
			end
		end
	end

	phase = "results"
	timer = GameConfig.MEET_RESULTS_SEC
	broadcastState()
end

function StreetMeetService.getStatePayload()
	return buildStatePayload()
end

function StreetMeetService.init()
	Remotes.getEvent("JoinMeet").OnServerEvent:Connect(function(player)
		StreetMeetService.teleportPlayerToMeet(player)
		if phase == "voting" and not participants[player.UserId] then
			local prof = DataService.getProfile(player)
			local carDef = prof and CarCatalog.get(prof.ActiveCar or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
			participants[player.UserId] = {
				userId = player.UserId,
				name = player.DisplayName,
				carName = carDef and carDef.name or "Weissach 944 Turbo",
				styleVotes = 0,
				tandemVotes = 0,
			}
			broadcastState()
		end
	end)

	Remotes.getEvent("TriggerTestMeet").OnServerEvent:Connect(function(player)
		-- Hizli test/topluluk baslatma (cooldown ile)
		if phase ~= "voting" then
			Remotes.getEvent("Notify"):FireAllClients("MEET TETIKLENDI", player.DisplayName .. " Street Meet baslatti!", Color3.fromRGB(255, 65, 175))
			StreetMeetService.startMeetNow()
		end
	end)

	Remotes.getEvent("SubmitMeetVote").OnServerEvent:Connect(function(player, category, targetUserId)
		if phase ~= "voting" or type(category) ~= "string" or type(targetUserId) ~= "number" then
			return
		end
		if targetUserId == player.UserId then
			Remotes.getEvent("Notify"):FireClient(player, "OY KURALI", "Kendine oy veremezsin!", Color3.fromRGB(255, 86, 86))
			return
		end
		local target = participants[targetUserId]
		if not target then
			return
		end
		local used = false
		if category == "style" and not votedStyle[player.UserId] then
			votedStyle[player.UserId] = true
			target.styleVotes += 1
			used = true
		elseif category == "tandem" and not votedTandem[player.UserId] then
			votedTandem[player.UserId] = true
			target.tandemVotes += 1
			used = true
		end
		if used then
			local prof = DataService.getProfile(player)
			if prof then
				prof.Cash += GameConfig.MEET_VOTE_PARTICIPATION_CASH
				prof.Trophies += GameConfig.MEET_VOTE_PARTICIPATION_TROPHIES
				prof.SeasonXP += 35
				if questProgressCallback then
					questProgressCallback(player, "meetVotes", 1, false)
				end
				DataService.syncClient(player)
			end
			broadcastState()
		end
	end)

	-- Karmasa yaratmamasi icin otomatik zorunlu isinlama kapali; sadece aktif oylama varsa sayaci yurut
	task.spawn(function()
		while true do
			task.wait(1)
			if phase ~= "countdown" then
				timer -= 1
				if timer <= 0 then
					if phase == "voting" then
						finishMeet()
					elseif phase == "results" then
						phase = "countdown"
						timer = GameConfig.MEET_INTERVAL_SEC
						VehicleService.setMeetGhostOverride(false)
						broadcastState()
					end
				elseif phase == "voting" then
					broadcastState()
				end
			end
		end
	end)
end

return StreetMeetService
