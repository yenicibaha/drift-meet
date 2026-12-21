--!strict
-- WeatherFXController.luau: Kamera ustu yagmur parcaciklari (kapali garajda otomatik kesilir)

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local WeatherFXController = {}

local serverRaining = true
local photoRainOverride: number? = nil
local lowFX = false
local rainPart: Part? = nil
local emitter: ParticleEmitter? = nil

function WeatherFXController.setLowFX(enabled: boolean)
	lowFX = enabled
end

function WeatherFXController.setPhotoRainOverride(rate: number?)
	photoRainOverride = rate
end

function WeatherFXController.isRaining(): boolean
	return serverRaining
end

local function createRainRig()
	local p = Instance.new("Part")
	p.Name = "ClientRainVolume"
	p.Size = Vector3.new(90, 1, 90)
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Parent = workspace

	local em = Instance.new("ParticleEmitter")
	em.Name = "RainDrops"
	em.Color = ColorSequence.new(Color3.fromRGB(190, 220, 255))
	em.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	em.Size = NumberSequence.new(0.14)
	em.Lifetime = NumberRange.new(0.65, 0.85)
	em.Speed = NumberRange.new(68, 82)
	em.EmissionDirection = Enum.NormalId.Bottom
	em.Rate = 180
	em.Parent = p

	rainPart = p
	emitter = em
end

function WeatherFXController.init()
	createRainRig()

	Remotes.getEvent("WeatherUpdated").OnClientEvent:Connect(function(state)
		if type(state) == "table" then
			serverRaining = state.isRaining == true
		end
	end)

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam or not rainPart or not emitter then
			return
		end
		rainPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 32, 0))

		if lowFX then
			emitter.Rate = 0
			local atm = Lighting:FindFirstChild("DriftAtmosphere") :: Atmosphere?
			if atm then
				atm.Density = 0.1
			end
			return
		end

		-- Kapali garaj / cati altindaysa yagmuru durdur
		rayParams.FilterDescendantsInstances = { rainPart }
		local hit = workspace:Raycast(cam.CFrame.Position, Vector3.new(0, 40, 0), rayParams)
		if hit then
			emitter.Rate = 0
		elseif photoRainOverride ~= nil then
			emitter.Rate = photoRainOverride
		else
			emitter.Rate = serverRaining and 190 or 0
		end
	end)
end

return WeatherFXController
