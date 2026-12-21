--!strict
-- MonetizationService.luau: Idempotent ProcessReceipt, Gamepass, Season Pass & Studio Sandbox

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local GarageService = require(script.Parent:WaitForChild("GarageService"))
local WeatherService = require(script.Parent:WaitForChild("WeatherService"))

local MonetizationService = {}

function MonetizationService.hasGamepass(player: Player, key: string): boolean
	if GameConfig.isOwner(player) then
		return true
	end
	local prof = DataService.getProfile(player)
	if prof and prof.OwnedPasses and prof.OwnedPasses[key] then
		return true
	end
	local gp = MonetizationConfig.GAMEPASSES_BY_KEY[key]
	if gp and gp.id > 0 then
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.id)
		end)
		if ok and owns then
			if prof then
				prof.OwnedPasses[key] = true
			end
			return true
		end
	end
	return false
end

function MonetizationService.getCashMultiplier(player: Player): number
	local mult = 1.0
	local prof = DataService.getProfile(player)
	if MonetizationService.hasGamepass(player, "VIPTuner") then
		mult *= GameConfig.VIP_CASH_MULT
	end
	if prof and (prof.CashBoostUntil or 0) > os.time() then
		mult *= GameConfig.CASH_BOOST_MULT
	end
	if WeatherService.isRainyMeetActive() then
		mult *= GameConfig.RAINY_MEET_CASH_MULT
	end
	return mult
end

local function grantProductByKey(player: Player, key: string): (boolean, string)
	local prof = DataService.getProfile(player)
	if not prof then
		return false, "Profil bulunamadi."
	end

	if key == "StarterTunerPack" then
		if prof.StarterPackBought then
			return false, "Bu paket tek seferliktir."
		end
		prof.StarterPackBought = true
		prof.OwnedCars["Stuttgart992T"] = true
		prof.CarMods["Stuttgart992T"] = prof.CarMods["Stuttgart992T"] or ModCatalog.getDefaultMods()
		prof.OwnedMods["rim_6spoke_gold"] = true
		prof.OwnedMods["rim_cyber_cyan"] = true
		prof.OwnedMods["paint_acid_cyan"] = true
		prof.Cash += 5000
		DataService.syncClient(player)
		Remotes.getEvent("Notify"):FireClient(player, "STARTER PACK!", "911 (992) Turbo S + 2 jant + Neon boya acildi!", Color3.fromRGB(255, 206, 62))
		return true, "Baslangic Tuner Paketi alindi!"

	elseif key == "PaintSmokeCrate" then
		local res = GarageService.rollCrateItem(player)
		DataService.syncClient(player)
		Remotes.getEvent("CrateResult"):FireClient(player, res)
		return true, "Kasa acildi: " .. res.id

	elseif key == "MidnightWrapPack" then
		prof.OwnedMods["paint_midnight_aurora"] = true
		prof.OwnedMods["paint_cyber_grid"] = true
		prof.OwnedMods["smoke_rainbow"] = true
		DataService.syncClient(player)
		Remotes.getEvent("Notify"):FireClient(player, "MIDNIGHT PAKETI!", "Aurora, Siber Izgara ve Gokkusagi Duman acildi!", Color3.fromRGB(168, 62, 255))
		return true, "Midnight Kaplama Paketi acildi!"

	elseif key == "ExhaustHornFX" then
		prof.OwnedMods["flame_cyber_blue"] = true
		prof.OwnedMods["flame_violet"] = true
		prof.OwnedMods["snd_antilag"] = true
		DataService.syncClient(player)
		Remotes.getEvent("Notify"):FireClient(player, "EGZOZ FX!", "Mavi Turbo + Plazma Mor Alev & Anti-Lag acildi!", Color3.fromRGB(0, 232, 255))
		return true, "Egzoz FX paketi acildi!"

	elseif key == "RainyNightMeetEvent" then
		WeatherService.triggerRainyNightMeetEvent(player.DisplayName)
		return true, "Yagmurlu Gece Meet Eventi basladi!"

	elseif key == "ClonePresetSlot" then
		prof.ExtraClonedSlots = (prof.ExtraClonedSlots or 0) + 1
		DataService.syncClient(player)
		return true, "+1 Preset slotu eklendi!"

	elseif key == "CashBoost1Hr" then
		local base = math.max(os.time(), prof.CashBoostUntil or 0)
		prof.CashBoostUntil = base + GameConfig.CASH_BOOST_DURATION
		DataService.syncClient(player)
		Remotes.getEvent("Notify"):FireClient(player, "2X NAKIT!", "60 dakika 2x Drift Nakdi aktif!", Color3.fromRGB(82, 255, 168))
		return true, "1 Saat x2 Nakit aktif!"

	elseif key == MonetizationConfig.SEASON_PASS.key then
		prof.HasSeasonPass = true
		DataService.syncClient(player)
		Remotes.getEvent("Notify"):FireClient(player, "SEZON 1 PASS!", "Premium oduller acildi!", Color3.fromRGB(255, 65, 175))
		return true, "Midnight Sezon Pass aktif!"
	end

	return false, "Bilinmeyen urun."
end

function MonetizationService.init()
	-- IDEMPOTENT ProcessReceipt (cift odul imkansiz)
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local prof = DataService.getProfile(player)
		if not prof then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local receiptId = tostring(receiptInfo.PurchaseId)
		prof.ProcessedReceipts = prof.ProcessedReceipts or {}
		if prof.ProcessedReceipts[receiptId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		local productDef = MonetizationConfig.PRODUCTS_BY_ID[receiptInfo.ProductId]
		local key = productDef and productDef.key or nil
		if not key and receiptInfo.ProductId == MonetizationConfig.SEASON_PASS.id and receiptInfo.ProductId > 0 then
			key = MonetizationConfig.SEASON_PASS.key
		end
		if not key then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local ok = grantProductByKey(player, key)
		if ok then
			prof.ProcessedReceipts[receiptId] = os.time()
			DataService.saveProfile(player, false)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Gamepass alim tamamlaninca senkronize et
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
		if not wasPurchased then
			return
		end
		local gp = MonetizationConfig.GAMEPASSES_BY_ID[gamePassId]
		local prof = DataService.getProfile(player)
		if gp and prof then
			prof.OwnedPasses[gp.key] = true
			DataService.syncClient(player)
			Remotes.getEvent("Notify"):FireClient(player, gp.name, "Gamepass aktif edildi!", Color3.fromRGB(255, 206, 62))
		end
	end)

	-- Istemciden gelen satin alma istegi (canlida MarketplaceService, Studio Sandbox'ta simule)
	Remotes.getFunction("RequestPurchase").OnServerInvoke = function(player, kind, key)
		if type(kind) ~= "string" or type(key) ~= "string" then
			return { ok = false, message = "Gecersiz istek." }
		end
		local prof = DataService.getProfile(player)
		if not prof then
			return { ok = false, message = "Profil yuklenemedi." }
		end

		local isStudio = RunService:IsStudio()
		local allowSandbox = isStudio and MonetizationConfig.ALLOW_STUDIO_SANDBOX_PURCHASES

		if kind == "gamepass" then
			local gp = MonetizationConfig.GAMEPASSES_BY_KEY[key]
			if not gp then
				return { ok = false, message = "Gamepass bulunamadi." }
			end
			if MonetizationService.hasGamepass(player, key) then
				return { ok = true, message = "Zaten sahipsin!" }
			end
			if gp.id > 0 then
				MarketplaceService:PromptGamePassPurchase(player, gp.id)
				return { ok = true, prompted = true }
			elseif allowSandbox then
				prof.OwnedPasses[key] = true
				DataService.syncClient(player)
				Remotes.getEvent("Notify"):FireClient(player, "[STUDIO] " .. gp.name, "Test satin alma aktif edildi!", Color3.fromRGB(255, 206, 62))
				return { ok = true, message = "[Studio Test] " .. gp.name .. " aktif!" }
			end
			return { ok = false, message = "Asset ID henuz girilmedi (MonetizationConfig.luau)." }

		elseif kind == "product" or kind == "seasonpass" then
			local def = (kind == "seasonpass") and MonetizationConfig.SEASON_PASS or MonetizationConfig.PRODUCTS_BY_KEY[key]
			if not def then
				return { ok = false, message = "Urun bulunamadi." }
			end
			if key == "PaintSmokeCrate" and GarageService.isPaidRandomRestricted(player) then
				return { ok = false, message = "Bolgenizde ucretli rastgele kasa kapali." }
			end
			if def.id > 0 then
				MarketplaceService:PromptProductPurchase(player, def.id)
				return { ok = true, prompted = true }
			elseif allowSandbox then
				local ok, msg = grantProductByKey(player, def.key)
				return { ok = ok, message = ok and ("[Studio Test] " .. msg) or msg }
			end
			return { ok = false, message = "Product ID henuz girilmedi (MonetizationConfig.luau)." }
		end

		return { ok = false, message = "Bilinmeyen tur." }
	end
end

return MonetizationService
