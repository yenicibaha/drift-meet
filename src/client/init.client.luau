--!strict
-- init.client.luau: Lobi + Tek Gunluk Harita istemci baslaticisi

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local DriftController = require(script:WaitForChild("DriftController"))
local WeatherFXController = require(script:WaitForChild("WeatherFXController"))
local PhotoModeController = require(script:WaitForChild("PhotoModeController"))
local FTUEController = require(script:WaitForChild("FTUEController"))
local UIController = require(script:WaitForChild("UIController"))

WeatherFXController.init()
PhotoModeController.init()
DriftController.init()
FTUEController.init()
UIController.init()

task.spawn(function()
	local ok, initState = pcall(function()
		return Remotes.getFunction("GetInitialState"):InvokeServer()
	end)
	if ok and type(initState) == "table" then
		if initState.dailyMap then
			UIController.setDailyMapInfo(initState.dailyMap)
		end
		if initState.profile then
			UIController.refreshFromProfile(initState.profile)
			FTUEController.setStep(initState.profile.FTUEStep or 1)
		end
		if initState.inLobby ~= nil then
			UIController.setInLobby(initState.inLobby == true)
		end
		if initState.weather then
			UIController.setWeatherState(initState.weather)
		end
		if initState.race then
			UIController.setRaceState(initState.race)
		end
		if initState.economy then
			UIController.setEconomyState(initState.economy)
		end
		if initState.multiplier then
			UIController.setCashMultiplier(initState.multiplier)
		end
	end
end)

DriftController.setCallbacks(function(bank)
	if bank.kind == "pending" then
		UIController.pushEconomyPopup({
			tag = "BIRIKEN DRIFT",
			amount = bank.addedCash or 0,
			detail = "Menüye dönünce al!",
			color = "cyan",
		})
	elseif bank.kind == "menu_payout" then
		if (bank.cash or 0) > 0 then
			UIController.pushToast(
				"🎉 DRİFT ÖDÜLLERİ ALINDI!",
				string.format("+$%d kazandın! (%d kayma)", math.floor(bank.cash or 0), math.floor(bank.combos or 0)),
				Color3.fromRGB(88, 248, 168)
			)
		end
	else
		UIController.pushEconomyPopup({
			tag = "DRIFT",
			amount = bank.cash or 0,
			detail = tostring(bank.score or 0),
			color = "mint",
		})
	end
end, function() end)

Remotes.getEvent("ProfileUpdated").OnClientEvent:Connect(function(prof)
	UIController.refreshFromProfile(prof)
	if prof and prof.FTUEStep then
		FTUEController.setStep(prof.FTUEStep)
	end
end)

Remotes.getEvent("DailyMapChanged").OnClientEvent:Connect(function(info)
	UIController.setDailyMapInfo(info)
	if type(info) == "table" then
		UIController.pushToast("GUNUN HARITASI", tostring(info.name or ""), Color3.fromRGB(0, 224, 255))
	end
	task.delay(0.2, DriftController.realignToCarCFrame)
end)

Remotes.getEvent("CheckpointProgress").OnClientEvent:Connect(function(data)
	UIController.setCheckpointProgress(data)
end)

Remotes.getEvent("EconomyPopup").OnClientEvent:Connect(function(payload)
	UIController.pushEconomyPopup(payload)
end)

Remotes.getEvent("RaceStateUpdated").OnClientEvent:Connect(function(state)
	UIController.setRaceState(state)
end)

Remotes.getEvent("Notify").OnClientEvent:Connect(function(title, body, color)
	UIController.pushToast(tostring(title or ""), tostring(body or ""), color)
end)

Remotes.getEvent("WeatherUpdated").OnClientEvent:Connect(function(state)
	UIController.setWeatherState(state)
end)

Remotes.getEvent("CrateResult").OnClientEvent:Connect(function(res)
	if type(res) == "table" then
		local extra = (res.duplicateCash and res.duplicateCash > 0) and (" (+" .. tostring(res.duplicateCash) .. "$)") or ""
		UIController.pushToast("KASA: " .. string.upper(tostring(res.tier)), tostring(res.id) .. extra, Color3.fromRGB(255, 198, 62))
	end
end)

Remotes.getEvent("PresetChatBroadcast").OnClientEvent:Connect(function(data)
	if type(data) == "table" then
		local col = data.color and Color3.new(data.color[1], data.color[2], data.color[3]) or Color3.fromRGB(0, 232, 255)
		UIController.pushToast(tostring(data.playerName or "Oyuncu"), tostring(data.text or ""), col)
	end
end)

print("[DriftMeet] Lobi + Gunluk Harita Istemcisi hazir!")
