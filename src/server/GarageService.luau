--!strict
-- GarageService.luau: Arac/modifiye satin alma, stance kontrolu, preset kayit ve PolicyService uyumlu kasa

local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

local GarageService = {}

local hasPassCallback: ((Player, string) -> boolean)? = nil

function GarageService.setHasPassCallback(cb: (Player, string) -> boolean)
	hasPassCallback = cb
end

local function checkPass(player: Player, passKey: string?): boolean
	if not passKey or GameConfig.isOwner(player) then
		return true
	end
	if hasPassCallback then
		return hasPassCallback(player, passKey)
	end
	return false
end

function GarageService.getMaxPresetSlots(player: Player): number
	local prof = DataService.getProfile(player)
	local count = GameConfig.BASE_GARAGE_SLOTS
	if checkPass(player, "ExtraGarageSlots") then
		count += GameConfig.EXTRA_GARAGE_SLOTS_PASS
	end
	if prof then
		count += (prof.ExtraClonedSlots or 0)
	end
	return math.min(count, GameConfig.MAX_CLONED_SLOTS)
end

function GarageService.isPaidRandomRestricted(player: Player): boolean
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if ok and type(info) == "table" then
		return info.ArePaidRandomItemsRestricted == true
	end
	return false
end

function GarageService.rollCrateItem(player: Player): { kind: string, id: string, tier: string, duplicateCash: number }
	local prof = DataService.getProfile(player)
	local roll = math.random() * 100
	local acc = 0
	local chosenBucket = ModCatalog.CRATE_ODDS[1]
	for _, bucket in ipairs(ModCatalog.CRATE_ODDS) do
		acc += bucket.chance
		if roll <= acc then
			chosenBucket = bucket
			break
		end
	end
	local pick = chosenBucket.items[math.random(1, #chosenBucket.items)]
	local dupCash = 0
	if prof then
		if prof.OwnedMods[pick.id] then
			dupCash = (chosenBucket.tier == "MidnightSecret" and 25000)
				or (chosenBucket.tier == "CarbonMaster" and 10000)
				or (chosenBucket.tier == "Pro" and 4500)
				or (chosenBucket.tier == "Tuner" and 2000)
				or 1000
			prof.Cash += dupCash
		else
			prof.OwnedMods[pick.id] = true
		end
	end
	return { kind = pick.kind, id = pick.id, tier = chosenBucket.tier, duplicateCash = dupCash }
end

function GarageService.init()
	local buyCarFn = Remotes.getFunction("BuyCar")
	local buyModFn = Remotes.getFunction("BuyMod")
	local applyModsFn = Remotes.getFunction("ApplyMods")
	local savePresetFn = Remotes.getFunction("SavePreset")
	local loadPresetFn = Remotes.getFunction("LoadPreset")
	local openCrateFn = Remotes.getFunction("OpenCrate")

	buyCarFn.OnServerInvoke = function(player, carId)
		if type(carId) ~= "string" then
			return { ok = false, message = "Gecersiz arac." }
		end
		local carDef = CarCatalog.get(carId)
		local prof = DataService.getProfile(player)
		if not carDef or not prof then
			return { ok = false, message = "Arac bulunamadi." }
		end
		local isOwner = GameConfig.isOwner(player)
		if prof.OwnedCars[carId] then
			prof.ActiveCar = carId
			if player:GetAttribute("InLobby") ~= true then
				VehicleService.spawnCar(player, carId, nil, true)
			end
			DataService.syncClient(player)
			return { ok = true, message = carDef.name .. " secildi!" }
		end
		if not isOwner then
			if carDef.unlockType == "SeasonPass" and not prof.HasSeasonPass then
				return { ok = false, message = "Bu arac Sezon 1 Midnight Pass ile acilir." }
			end
			if carDef.unlockType == "Trophies" then
				if (prof.Trophies or 0) < carDef.trophyPrice then
					return { ok = false, message = tostring(carDef.trophyPrice) .. " Kupa gerekli!" }
				end
				prof.Trophies -= carDef.trophyPrice
			elseif carDef.unlockType ~= "SeasonPass" then
				if (prof.Cash or 0) < carDef.price then
					return { ok = false, message = "$" .. tostring(carDef.price) .. " gerekli!" }
				end
				prof.Cash -= carDef.price
			end
		end
		prof.OwnedCars[carId] = true
		prof.ActiveCar = carId
		prof.CarMods[carId] = ModCatalog.getDefaultMods()
		if player:GetAttribute("InLobby") ~= true then
			VehicleService.spawnCar(player, carId, nil, true)
		end
		DataService.syncClient(player)
		return { ok = true, message = carDef.name .. " garajina eklendi!" }
	end

	buyModFn.OnServerInvoke = function(player, kind, modId)
		if type(kind) ~= "string" or type(modId) ~= "string" then
			return { ok = false, message = "Gecersiz parca." }
		end
		local _, byId = ModCatalog.getListByKind(kind)
		local prof = DataService.getProfile(player)
		if not byId or not prof then
			return { ok = false, message = "Kategori bulunamadi." }
		end
		local item = byId[modId]
		if not item then
			return { ok = false, message = "Parca bulunamadi." }
		end
		local isOwner = GameConfig.isOwner(player)
		if item.requiresPass and not checkPass(player, item.requiresPass) then
			return { ok = false, message = "Bu parca icin " .. item.requiresPass .. " gamepass gerekli!" }
		end
		if not prof.OwnedMods[modId] then
			if not isOwner then
				if item.crateOrWrap then
					return { ok = false, message = "Bu kaplama Boya Kasasi veya Midnight Paketi ile acilir!" }
				end
				local price = item.price or 0
				if prof.Cash < price then
					return { ok = false, message = "$" .. tostring(price) .. " gerekli!" }
				end
				prof.Cash -= price
			end
			prof.OwnedMods[modId] = true
		end
		local activeCar = CarCatalog.resolveId(prof.ActiveCar)
		prof.CarMods[activeCar] = prof.CarMods[activeCar] or ModCatalog.getDefaultMods()
		prof.CarMods[activeCar][kind] = modId
		if player:GetAttribute("InLobby") ~= true then
			VehicleService.spawnCar(player, activeCar, nil, true)
		end
		DataService.syncClient(player)
		return { ok = true, message = item.name .. " uygulandi!" }
	end

	applyModsFn.OnServerInvoke = function(player, payload)
		if type(payload) ~= "table" then
			return { ok = false, message = "Gecersiz veri." }
		end
		local prof = DataService.getProfile(player)
		if not prof then
			return { ok = false, message = "Profil yok." }
		end
		local activeCar = CarCatalog.resolveId(prof.ActiveCar)
		local mods = prof.CarMods[activeCar] or ModCatalog.getDefaultMods()

		if payload.rideHeight ~= nil then
			mods.rideHeight = math.clamp(tonumber(payload.rideHeight) or 0, ModCatalog.STANCE_LIMITS.rideHeightMin, ModCatalog.STANCE_LIMITS.rideHeightMax)
		end
		if payload.camber ~= nil then
			local maxC = checkPass(player, "ProBodykitStance") and ModCatalog.STANCE_LIMITS.camberProMax or ModCatalog.STANCE_LIMITS.camberFreeMax
			mods.camber = math.clamp(tonumber(payload.camber) or 0, -maxC, 0)
		end
		if payload.wheelOffset ~= nil then
			mods.wheelOffset = math.clamp(tonumber(payload.wheelOffset) or 0.08, ModCatalog.STANCE_LIMITS.wheelOffsetMin, ModCatalog.STANCE_LIMITS.wheelOffsetMax)
		end
		if type(payload.plate) == "string" then
			if checkPass(player, "CustomPlateTint") then
				mods.plate = VehicleService.filterPlate(player, payload.plate)
			else
				return { ok = false, message = "Ozel plaka icin Custom Plate & Tint gamepass gerekli!" }
			end
		end

		prof.CarMods[activeCar] = mods
		if player:GetAttribute("InLobby") ~= true then
			VehicleService.spawnCar(player, activeCar, nil, true)
		end
		DataService.syncClient(player)
		return { ok = true, message = "Ayarlar kaydedildi!" }
	end

	savePresetFn.OnServerInvoke = function(player, slotName)
		local prof = DataService.getProfile(player)
		if not prof then
			return { ok = false, message = "Profil yok." }
		end
		local maxSlots = GarageService.getMaxPresetSlots(player)
		prof.Presets = prof.Presets or {}
		if #prof.Presets >= maxSlots then
			return { ok = false, message = "Preset limiti doldu (" .. tostring(maxSlots) .. ")." }
		end
		local cleanName = string.sub(tostring(slotName or ("Preset #" .. tostring(#prof.Presets + 1))), 1, 20)
		local carId = CarCatalog.resolveId(prof.ActiveCar)
		local modsCopy = table.clone(prof.CarMods[carId] or ModCatalog.getDefaultMods())
		table.insert(prof.Presets, { name = cleanName, carId = carId, mods = modsCopy })
		DataService.syncClient(player)
		return { ok = true, message = cleanName .. " kaydedildi!" }
	end

	loadPresetFn.OnServerInvoke = function(player, index)
		local prof = DataService.getProfile(player)
		if not prof or type(index) ~= "number" then
			return { ok = false, message = "Gecersiz preset." }
		end
		local preset = prof.Presets and prof.Presets[index]
		if not preset or not prof.OwnedCars[preset.carId] then
			return { ok = false, message = "Preset bulunamadi." }
		end
		prof.ActiveCar = preset.carId
		prof.CarMods[preset.carId] = table.clone(preset.mods)
		if player:GetAttribute("InLobby") ~= true then
			VehicleService.spawnCar(player, preset.carId, nil, true)
		end
		DataService.syncClient(player)
		return { ok = true, message = preset.name .. " yuklendi!" }
	end

	openCrateFn.OnServerInvoke = function(player)
		local prof = DataService.getProfile(player)
		if not prof then
			return { ok = false, message = "Profil yok." }
		end
		-- Nakit ile kasa acma (PolicyService kontrolu ile seffaf fallback)
		local price = 5000
		if GarageService.isPaidRandomRestricted(player) then
			return { ok = false, restricted = true, message = "Bolgenizde rastgele kasa kapali; Midnight Paketi ile dogrudan acabilirsiniz." }
		end
		local isOwner = GameConfig.isOwner(player)
		if not isOwner then
			if prof.Cash < price then
				return { ok = false, message = "Kasa icin $5,000 gerekli!" }
			end
			prof.Cash -= price
		end
		local res = GarageService.rollCrateItem(player)
		DataService.syncClient(player)
		Remotes.getEvent("CrateResult"):FireClient(player, res)
		return { ok = true, result = res }
	end
end

return GarageService
