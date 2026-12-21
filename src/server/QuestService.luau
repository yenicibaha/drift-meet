--!strict
-- QuestService.luau: Gunluk gorevler, 7 gunluk giris serisi, FTUE ucretsiz odul ve Sezon 1 Pass

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local QuestCatalog = require(Shared:WaitForChild("QuestCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

local QuestService = {}

local function getDayKey(): number
	return math.floor(os.time() / 86400)
end

local function ensureDailyReset(profile: any)
	local today = getDayKey()
	profile.DailyQuests = profile.DailyQuests or { day = today, progress = {}, claimed = {} }
	if profile.DailyQuests.day ~= today then
		profile.DailyQuests.day = today
		profile.DailyQuests.progress = {}
		profile.DailyQuests.claimed = {}
	end
end

function QuestService.addProgress(player: Player, metric: string, amount: number, isMax: boolean?)
	local prof = DataService.getProfile(player)
	if not prof then
		return
	end
	ensureDailyReset(prof)
	local p = prof.DailyQuests.progress
	if isMax then
		if amount > (p[metric] or 0) then
			p[metric] = amount
		end
	else
		p[metric] = (p[metric] or 0) + amount
	end
end

local function grantReward(player: Player, prof: any, reward: any)
	if reward.kind == "cash" then
		prof.Cash += reward.amount
	elseif reward.kind == "trophy" then
		prof.Trophies += reward.amount
	elseif reward.kind == "car" then
		prof.OwnedCars[reward.id] = true
		prof.CarMods[reward.id] = prof.CarMods[reward.id] or ModCatalog.getDefaultMods()
	else
		prof.OwnedMods[reward.id] = true
	end
	DataService.syncClient(player)
end

function QuestService.init()
	Remotes.getEvent("PhotoTaken").OnServerEvent:Connect(function(player)
		QuestService.addProgress(player, "photosTaken", 1, false)
		local prof = DataService.getProfile(player)
		if prof then
			DataService.syncClient(player)
		end
	end)

	Remotes.getEvent("FTUECompleteStep").OnServerEvent:Connect(function(player, step, choiceId)
		local prof = DataService.getProfile(player)
		if not prof or type(step) ~= "number" then
			return
		end
		if step == 2 and (prof.FTUEStep or 1) < 3 then
			prof.FTUEStep = 3
			prof.Cash += GameConfig.FTUE_FIRST_DRIFT_BONUS_CASH
			prof.SeasonXP += 60
			Remotes.getEvent("Notify"):FireClient(player, "ILK DRIFT!", "+$" .. tostring(GameConfig.FTUE_FIRST_DRIFT_BONUS_CASH) .. " bonus! Pit'te ucretsiz modifiye bekliyor.", Color3.fromRGB(0, 232, 255))
			DataService.syncClient(player)
		elseif step == 3 and (prof.FTUEStep or 1) < 4 then
			prof.FTUEStep = 4
			local picked = GameConfig.FTUE_FREE_MOD_CHOICES[1]
			for _, c in ipairs(GameConfig.FTUE_FREE_MOD_CHOICES) do
				if c.id == choiceId then
					picked = c
					break
				end
			end
			prof.OwnedMods[picked.itemId] = true
			local carId = prof.ActiveCar or "Weissach944"
			prof.CarMods[carId] = prof.CarMods[carId] or ModCatalog.getDefaultMods()
			prof.CarMods[carId][picked.kind] = picked.itemId
			-- Surucuyu arabadan INDIRMEDEN mevcut araca canli uygula!
			local appliedLive = VehicleService.applyLiveMod(player, picked.kind, picked.itemId)
			if not appliedLive then
				-- Oyuncu zaten lobideyse / araci yoksa sadece profile kaydedilir
				Remotes.getEvent("Notify"):FireClient(player, "MODIFIYE HAZIR!", picked.label .. " garajina eklendi!", Color3.fromRGB(255, 65, 175))
			else
				Remotes.getEvent("Notify"):FireClient(player, "MODIFIYE TAKILDI!", picked.label .. " aracina canli uygulandi!", Color3.fromRGB(255, 65, 175))
			end
			DataService.syncClient(player)
		elseif step > (prof.FTUEStep or 1) and step <= 4 then
			prof.FTUEStep = step
			DataService.syncClient(player)
		end
	end)

	Remotes.getEvent("ClaimDailyLogin").OnServerEvent:Connect(function(player)
		local prof = DataService.getProfile(player)
		if not prof then
			return
		end
		local today = getDayKey()
		prof.DailyLogin = prof.DailyLogin or { streak = 0, lastClaimDay = 0 }
		if prof.DailyLogin.lastClaimDay == today then
			Remotes.getEvent("Notify"):FireClient(player, "GUNLUK ODUL", "Bugunun odulunu zaten aldin!", Color3.fromRGB(255, 198, 62))
			return
		end
		if prof.DailyLogin.lastClaimDay == today - 1 then
			prof.DailyLogin.streak = (prof.DailyLogin.streak % 7) + 1
		else
			prof.DailyLogin.streak = 1
		end
		prof.DailyLogin.lastClaimDay = today
		local dayDef = GameConfig.DAILY_LOGIN_REWARDS[prof.DailyLogin.streak] or GameConfig.DAILY_LOGIN_REWARDS[1]
		prof.Cash += dayDef.cash
		prof.Trophies += dayDef.trophies
		prof.SeasonXP += dayDef.xp
		Remotes.getEvent("Notify"):FireClient(player, "GUN " .. tostring(dayDef.day) .. " ODULU!", dayDef.label, Color3.fromRGB(82, 255, 168))
		DataService.syncClient(player)
	end)

	Remotes.getEvent("ClaimQuest").OnServerEvent:Connect(function(player, questId)
		if type(questId) ~= "string" then
			return
		end
		local prof = DataService.getProfile(player)
		if not prof then
			return
		end
		ensureDailyReset(prof)
		if prof.DailyQuests.claimed[questId] then
			return
		end
		for _, q in ipairs(QuestCatalog.DAILY_QUESTS) do
			if q.id == questId then
				local val = prof.DailyQuests.progress[q.metric] or 0
				if val >= q.target then
					prof.DailyQuests.claimed[questId] = true
					prof.Cash += q.rewardCash
					prof.Trophies += q.rewardTrophies
					prof.SeasonXP += q.rewardXP
					Remotes.getEvent("Notify"):FireClient(player, "GOREV TAMAMLANDI!", "+$" .. tostring(q.rewardCash) .. " • +" .. tostring(q.rewardTrophies) .. " Kupa", Color3.fromRGB(82, 255, 168))
					DataService.syncClient(player)
				end
				break
			end
		end
	end)

	Remotes.getEvent("ClaimSeasonTier").OnServerEvent:Connect(function(player, tierNum, isPremium)
		if type(tierNum) ~= "number" or type(isPremium) ~= "boolean" then
			return
		end
		local prof = DataService.getProfile(player)
		if not prof then
			return
		end
		local tierDef = QuestCatalog.SEASON_TIERS[tierNum]
		if not tierDef or (prof.SeasonXP or 0) < tierDef.xp then
			return
		end
		if isPremium then
			if not prof.HasSeasonPass then
				return
			end
			if prof.SeasonClaimedPremium[tostring(tierNum)] then
				return
			end
			prof.SeasonClaimedPremium[tostring(tierNum)] = true
			grantReward(player, prof, tierDef.premium)
			Remotes.getEvent("Notify"):FireClient(player, "SEZON ODULU!", tierDef.premium.label .. " alindi!", Color3.fromRGB(255, 65, 175))
		else
			if prof.SeasonClaimedFree[tostring(tierNum)] then
				return
			end
			prof.SeasonClaimedFree[tostring(tierNum)] = true
			grantReward(player, prof, tierDef.free)
			Remotes.getEvent("Notify"):FireClient(player, "SEZON ODULU!", tierDef.free.label .. " alindi!", Color3.fromRGB(0, 232, 255))
		end
	end)
end

return QuestService
