--!strict
-- DataService.luau: Session-lock destekli DataStore profil yoneticisi (Studio bellek yedekli)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = {}

local STORE_NAME = "DriftMeet_Profiles_v1"
local SESSION_LOCK_TIMEOUT = 120
local store: DataStore? = nil

local profiles: { [number]: any } = {}
local sessionIds: { [number]: string } = {}

local function getStore(): DataStore?
	-- Yayinlanmamis yerel Studio dosyasinda (PlaceId == 0) ag zaman asimini tamamen atla
	if RunService:IsStudio() and game.PlaceId == 0 then
		return nil
	end
	if store then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and result then
		store = result
		return store
	end
	return nil
end

function DataService.createDefaultProfile()
	return {
		Cash = GameConfig.STARTING_CASH,
		Trophies = GameConfig.STARTING_TROPHIES,
		BestDriftScore = 0,
		TotalDriftScore = 0,
		TotalKmDriven = 0,
		RacesWon = 0,
		SpeedTrapRecords = {},
		SeasonXP = 0,
		HasSeasonPass = false,
		OwnedCars = { Weissach944 = true },
		ActiveCar = "Weissach944",
		CarMods = {
			Weissach944 = ModCatalog.getDefaultMods(),
		},
		OwnedMods = {
			paint_obsidian = true,
			paint_pearl_white = true,
			paint_crimson = true,
			kit_stock = true,
			wing_none = true,
			rim_stock = true,
			neon_off = true,
			neon_cyan = true,
			tint_clear = true,
			tint_smoke = true,
			smoke_white = true,
			flame_orange = true,
			snd_inline4 = true,
		},
		OwnedPasses = {}, -- Studio Sandbox / yedek sahiplik
		StarterPackBought = false,
		ExtraClonedSlots = 0,
		Presets = {}, -- { name = string, carId = string, mods = table }
		CashBoostUntil = 0,
		GhostMode = false,
		FTUEStep = 1, -- 1=araca bin, 2=ilk drift, 3=modifiye odulu, 4=tamamlandi
		DailyLogin = {
			streak = 0,
			lastClaimDay = 0,
		},
		DailyQuests = {
			day = 0,
			progress = {},
			claimed = {},
		},
		SeasonClaimedFree = {},
		SeasonClaimedPremium = {},
		ProcessedReceipts = {},
		_sessionLock = nil,
	}
end

local function reconcile(target: any, template: any)
	for k, v in pairs(template) do
		if target[k] == nil then
			if type(v) == "table" then
				local copy = {}
				reconcile(copy, v)
				target[k] = copy
			else
				target[k] = v
			end
		elseif type(v) == "table" and type(target[k]) == "table" and next(v) ~= nil then
			reconcile(target[k], v)
		end
	end
end

local function updateLeaderstats(player: Player, profile: any)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	local cash = ls:FindFirstChild("Nakit") :: IntValue?
	if not cash then
		cash = Instance.new("IntValue")
		cash.Name = "Nakit"
		cash.Parent = ls
	end
	cash.Value = math.floor(profile.Cash or 0)

	local best = ls:FindFirstChild("En İyi Drift") :: IntValue?
	if not best then
		best = Instance.new("IntValue")
		best.Name = "En İyi Drift"
		best.Parent = ls
	end
	best.Value = math.floor(profile.BestDriftScore or 0)

	local tr = ls:FindFirstChild("Kupa") :: IntValue?
	if not tr then
		tr = Instance.new("IntValue")
		tr.Name = "Kupa"
		tr.Parent = ls
	end
	tr.Value = math.floor(profile.Trophies or 0)
end

function DataService.getProfile(player: Player): any?
	return profiles[player.UserId]
end

function DataService.getAllProfiles(): { [number]: any }
	return profiles
end

local function applyOwnerPrivileges(player: Player, profile: any)
	if GameConfig.isOwner(player) then
		profile.IsOwner = true
		profile.Cash = GameConfig.OWNER_CASH
		profile.Trophies = math.max(profile.Trophies or 0, GameConfig.OWNER_TROPHIES)
		profile.HasSeasonPass = true
	else
		profile.IsOwner = false
	end
end

function DataService.syncClient(player: Player)
	local profile = profiles[player.UserId]
	if not profile then
		return
	end
	applyOwnerPrivileges(player, profile)
	updateLeaderstats(player, profile)
	Remotes.getEvent("ProfileUpdated"):FireClient(player, profile)
end

function DataService.loadProfile(player: Player): any
	local userId = player.UserId
	local sessionId = tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
	sessionIds[userId] = sessionId

	local data = DataService.createDefaultProfile()
	local ds = getStore()

	if ds then
		local key = "Player_" .. tostring(userId)
		local ok, loaded = pcall(function()
			return ds:UpdateAsync(key, function(old)
				local p = (type(old) == "table") and old or DataService.createDefaultProfile()
				local lock = p._sessionLock
				if type(lock) == "table" and lock.id ~= sessionId and (os.time() - (lock.time or 0)) < SESSION_LOCK_TIMEOUT then
					-- Kisa sure once baska sunucuda kilitli; yine de devralmamak icin yeni oturum isareti birak
					warn("[DataService] Session lock algilandi: " .. tostring(userId))
				end
				p._sessionLock = { id = sessionId, time = os.time() }
				return p
			end)
		end)
		if ok and type(loaded) == "table" then
			reconcile(loaded, DataService.createDefaultProfile())
			data = loaded
		elseif not RunService:IsStudio() then
			warn("[DataService] DataStore yuklenemedi (" .. tostring(userId) .. "): " .. tostring(loaded))
		end
	end

	applyOwnerPrivileges(player, data)
	profiles[userId] = data
	updateLeaderstats(player, data)
	return data
end

function DataService.saveProfile(player: Player, releaseLock: boolean?)
	local userId = player.UserId
	local profile = profiles[userId]
	if not profile then
		return
	end
	local ds = getStore()
	if not ds then
		return
	end

	local key = "Player_" .. tostring(userId)
	local mySession = sessionIds[userId]
	local ok, err = pcall(function()
		ds:UpdateAsync(key, function(old)
			if type(old) == "table" and type(old._sessionLock) == "table" and old._sessionLock.id ~= mySession then
				return nil -- baska sunucu devraldiysa ustune yazma
			end
			local copy = table.clone(profile)
			if releaseLock then
				copy._sessionLock = nil
			else
				copy._sessionLock = { id = mySession, time = os.time() }
			end
			return copy
		end)
	end)
	if not ok and not RunService:IsStudio() then
		warn("[DataService] Kayit hatasi (" .. tostring(userId) .. "): " .. tostring(err))
	end
end

function DataService.init()
	Players.PlayerRemoving:Connect(function(player)
		DataService.saveProfile(player, true)
		profiles[player.UserId] = nil
		sessionIds[player.UserId] = nil
	end)

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			DataService.saveProfile(player, true)
		end
	end)

	-- Otomatik kayit dongusu (her 60 sn)
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in ipairs(Players:GetPlayers()) do
				if profiles[player.UserId] then
					DataService.saveProfile(player, false)
				end
			end
		end
	end)
end

return DataService
