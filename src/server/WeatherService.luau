--!strict
-- WeatherService.luau: Gece/alacakaranlik dongusu ve "Yagmurlu Gece Meet" (15 dk 2x Nakit) eventi

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WeatherService = {}

local isRaining = true
local rainyEventUntil = 0

function WeatherService.isRainyMeetActive(): boolean
	return os.time() < rainyEventUntil
end

function WeatherService.getState()
	return {
		isRaining = isRaining,
		rainyMeetActive = WeatherService.isRainyMeetActive(),
		rainyMeetLeft = math.max(0, rainyEventUntil - os.time()),
	}
end

local function applyLighting()
	if WeatherService.isRainyMeetActive() then
		Lighting.ClockTime = 23.4
		Lighting.Brightness = 0.48
		Lighting.ExposureCompensation = -0.16
		Lighting.FogColor = Color3.fromRGB(8, 8, 22)
		Lighting.FogStart = 320
		Lighting.FogEnd = 1850
	elseif isRaining then
		Lighting.ClockTime = 22.6
		Lighting.Brightness = 0.55
		Lighting.ExposureCompensation = -0.15
		Lighting.FogColor = Color3.fromRGB(7, 10, 22)
		Lighting.FogStart = 420
		Lighting.FogEnd = 2250
	else
		Lighting.ClockTime = 21.8
		Lighting.Brightness = 0.62
		Lighting.ExposureCompensation = -0.13
		Lighting.FogColor = Color3.fromRGB(11, 13, 28)
		Lighting.FogStart = 460
		Lighting.FogEnd = 2500
	end
	Remotes.getEvent("WeatherUpdated"):FireAllClients(WeatherService.getState())
end

function WeatherService.triggerRainyNightMeetEvent(buyerName: string)
	rainyEventUntil = os.time() + GameConfig.RAINY_MEET_EVENT_DURATION
	isRaining = true
	applyLighting()
	Remotes.getEvent("Notify"):FireAllClients(
		"YAGMURLU GECE MEET!",
		buyerName .. " 15 dakikalik 2X DRIFT NAKDI baslatti!",
		Color3.fromRGB(0, 238, 255)
	)
end

function WeatherService.init()
	applyLighting()
	task.spawn(function()
		while true do
			task.wait(GameConfig.WEATHER_CYCLE_SEC)
			if not WeatherService.isRainyMeetActive() then
				isRaining = not isRaining
				applyLighting()
			end
		end
	end)
end

return WeatherService
