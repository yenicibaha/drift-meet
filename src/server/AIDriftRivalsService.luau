--!strict
-- AIDriftRivalsService.luau: Aktif Gunluk Haritada sakin ve gercekci hizda dolasan 2 Porsche Tandem/Makas Rakibi.
-- Isim etiketleri cok kucuk ve zariftir; harita degistiginde rotalari otomatik yenilenir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarBuilder = require(Shared:WaitForChild("CarBuilder"))
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

local AIDriftRivalsService = {}

type RivalState = {
	name: string,
	model: Model,
	route: { Vector3 },
	segIndex: number,
	progress: number,
	speed: number,
	baseDriftDeg: number,
	currentSlipRad: number,
}

local rivals: { RivalState } = {}
local heartbeatConn: RBXScriptConnection? = nil

local RIVAL_SPECS = {
	{
		name = "AI • 911 GT3 RS",
		carId = "Weissach992GT3RS",
		startFrac = 0.22,
		speed = 78,
		angle = 20,
		mods = { paint = "stock", bodykit = "kit_gt3_track", spoiler = "wing_none", rim = "rim_royal_gold", neon = "neon_cyan", smoke = "smoke_white", plate = "GT3RS", rideHeight = -0.22, camber = -4, wheelOffset = 0.18 },
	},
	{
		name = "AI • 964 RWB",
		carId = "RWB964Akira",
		startFrac = 0.68,
		speed = 72,
		angle = 28,
		mods = { paint = "stock", bodykit = "kit_wide_rocket", spoiler = "wing_none", rim = "rim_6spoke_gold", neon = "neon_pink", smoke = "smoke_white", plate = "RWB964", rideHeight = -0.28, camber = -7, wheelOffset = 0.24 },
	},
}

function AIDriftRivalsService.getRivals(): { { name: string, model: Model } }
	local out = {}
	for _, r in ipairs(rivals) do
		if r.model.Parent then
			table.insert(out, { name = r.name, model = r.model })
		end
	end
	return out
end

function AIDriftRivalsService.rebuildForActiveMap()
	local old = workspace:FindFirstChild("AIDriftRivals")
	if old then
		old:Destroy()
	end
	table.clear(rivals)

	local route = RoadNetwork.getTrackWaypoints(nil, 1, 1.52)
	if #route < 4 then
		return
	end

	-- Cok oyunculu FPS optimizasyonu: Tum AI rota noktalarini Heartbeat icinde degil SADECE 1 kez burada Raycast ile asfalta oturt!
	local dw = workspace:FindFirstChild("DriftWorld")
	local trackModel = dw and dw:FindFirstChild("PremadeTrackModel", true)
	if trackModel then
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { trackModel }
		for i, pt in ipairs(route) do
			local hit = workspace:Raycast(pt + Vector3.new(0, 18, 0), Vector3.new(0, -56, 0), rp)
			if not (hit and hit.Normal.Y > 0.65) then
				hit = workspace:Raycast(pt + Vector3.new(0, 85, 0), Vector3.new(0, -200, 0), rp)
			end
			if hit and hit.Normal.Y > 0.65 then
				route[i] = hit.Position + Vector3.new(0, 1.55, 0)
			end
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "AIDriftRivals"
	folder.Parent = workspace

	for _, spec in ipairs(RIVAL_SPECS) do
		local startIdx = math.clamp(math.floor(#route * spec.startFrac), 1, #route)
		local p0 = route[startIdx]
		local p1 = route[(startIdx % #route) + 1]
		local startCF = CFrame.lookAt(p0, p1)

		local model = CarBuilder.buildCar(spec.carId, spec.mods, startCF, spec.name, false)
		model:SetAttribute("IsAIDriftRival", true)

		local seat = model:FindFirstChild("DriveSeat")
		if seat then
			seat:Destroy()
		end

		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.CanCollide = false
				desc.Anchored = true
			elseif desc:IsA("ParticleEmitter") and desc.Name == "TireSmoke" then
				desc.Rate = 24
			elseif desc:IsA("Trail") and desc.Name == "SkidTrail" then
				desc.Enabled = true
			elseif desc:IsA("LinearVelocity") or desc:IsA("AlignOrientation") then
				desc:Destroy()
			end
		end

		-- OwnerTag zaten CarBuilder tarafindan cok kucuk (82x16, MaxDistance=52) uretiliyor!
		model.Parent = folder
		table.insert(rivals, {
			name = spec.name,
			model = model,
			route = route,
			segIndex = startIdx,
			progress = 0,
			speed = spec.speed,
			baseDriftDeg = spec.angle,
			currentSlipRad = 0,
		})
	end
end

function AIDriftRivalsService.init()
	AIDriftRivalsService.rebuildForActiveMap()

	if heartbeatConn then
		heartbeatConn:Disconnect()
	end
	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		local safeDt = math.min(dt, 0.05)
		for _, r in ipairs(rivals) do
			if r.model.Parent and #r.route >= 4 then
				local count = #r.route
				local p0 = r.route[r.segIndex]
				local nextIdx = (r.segIndex % count) + 1
				local p1 = r.route[nextIdx]
				local segLen = math.max(0.5, (p1 - p0).Magnitude)
				r.progress += (r.speed * safeDt) / segLen
				while r.progress >= 1 do
					r.progress -= 1
					r.segIndex = nextIdx
					p0 = r.route[r.segIndex]
					nextIdx = (r.segIndex % count) + 1
					p1 = r.route[nextIdx]
				end

				local pos = p0:Lerp(p1, r.progress)
				local pAhead = r.route[((nextIdx + 2) % count) + 1]
				local d1 = Vector3.new((p1 - p0).X, 0, (p1 - p0).Z)
				local d2 = Vector3.new((pAhead - p1).X, 0, (pAhead - p1).Z)
				local curveSign = 0
				if d1.Magnitude > 0.1 and d2.Magnitude > 0.1 then
					local crossY = d1.Unit:Cross(d2.Unit).Y
					if math.abs(crossY) > 0.03 then
						curveSign = math.sign(crossY)
					end
				end
				local targetSlip = (curveSign ~= 0) and math.rad(r.baseDriftDeg * curveSign) or 0
				r.currentSlipRad += (targetSlip - r.currentSlipRad) * math.min(1, safeDt * 5.0)

				local cf = CFrame.lookAt(pos, p1) * CFrame.Angles(0, r.currentSlipRad, 0)
				r.model:PivotTo(cf)
			end
		end
	end)
end

return AIDriftRivalsService
