--!strict
-- DriftController.luau: GitHub A-Chassis 1.7 (lisphm/A-Chassis) Dyno Tork Egrisi + Volan/Debriyaj +
-- Gercek PDK / Manuel Vites Gecis Kesmesi (Shift-Cut), Asagi Viteste Otomatik Ara Gazi (Heel & Toe Rev-Match),
-- Agirlik Transferi (Trail-Brake Turn-In & Squat), Clutch-Kick Volan Patlamasi,
-- 5-Katmanli Capraz-Gecisli Gercek Porsche Ses Motoru (992 GT3 RS / Flat-6 / Turbo S / Carrera GT V10)
-- + Bizim Tarzimizda Kontrollu Formula Drift Kaymasi ve Yol Miknatisi!

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

local LocalPlayer = Players.LocalPlayer
local DriftController = {}

-- Sinirsiz Vites + Her Ust Viteste %5 Max Devir Dususu + Gittikce Zorlasan Vites Atma!
local CAMERA_NAMES = { "Dinamik Takip", "Yakin Aksiyon", "Kaput", "Porsche Kokpit" }

DriftController.RADIO_STATIONS = {
	{ name = "Kapalı", id = "" },
	{ name = "Neon Skyline", id = "rbxassetid://139421275515323" },
	{ name = "Drift Phonk", id = "rbxassetid://85735197482652" },
	{ name = "Chromed Runway", id = "rbxassetid://96748526831015" },
	{ name = "Moonlight Drive", id = "rbxassetid://104157986064435" },
}

local function getEffectiveMaxRPM(engSpec: any, gear: number): number
	local g = math.max(1, gear)
	local baseRed = engSpec.redline or 8000
	local idle = engSpec.idleRPM or 950
	return math.max(idle + 450, baseRed * (0.95 ^ (g - 1)))
end

local function getGearRatio(gear: number): number
	local g = math.max(1, gear)
	return 2.68 / (1 + (g - 1) * 0.34)
end

local function getGearTopSpeed(baseMaxSpd: number, gear: number): number
	local g = math.max(1, gear)
	return baseMaxSpd * (0.35 + (g - 1) * 0.22 + ((g - 1) ^ 1.18) * 0.04)
end

local function hashStringKey(str: string): number
	local h = 131
	for i = 1, #str do
		h = (h * 31 + string.byte(str, i)) % 10000000
	end
	return h
end

DriftController.Telemetry = {
	inCar = false,
	speedKmh = 0,
	rpm = 0,
	rpmRaw = 950,
	redline = 8000,
	shiftLight = false,
	isShifting = false,
	shiftType = "PDK",
	horsePower = 0,
	torqueNm = 0,
	clutch = 0,
	wheelSpin = 0,
	gear = 1,
	manualMode = false,
	boostBar = -0.3,
	nitro = 100,
	isDrifting = false,
	angleDeg = 0,
	comboScore = 0,
	comboMult = 1,
	pendingCash = 0,
	pendingScore = 0,
	pendingCombos = 0,
	tandemActive = false,
	tandemMult = 1,
	tandemPartner = "",
	carName = "",
	cameraMode = 1,
	cameraName = CAMERA_NAMES[1],
	lightsOn = true,
	blinkerMode = "none",
	isBurnout = false,
	magnetLocked = false,
	totalKm = 0,
	radioIndex = 1,
	radioName = "Kapalı",
	overlapCutActive = false,
	overlapHeavySlow = false,
}

DriftController.ECU = {
	driftSlip = 0.60,      -- Arac drift carpani baz degeri (0.60 = 1.0x fabrika orani)
	roadMagnet = 0.68,     -- Formula Drift pist cizgisi miknatisi
	counterAssist = 0.82,  -- Spin-out onleyici kontra asistani
	steeringAngle = 43,
	suspStiffness = 1.05,
	manualTransmission = false,
}

DriftController.TouchInput = {
	throttle = 0,
	steer = 0,
	handbrake = false,
	nitro = false,
	clutch = false,
}

-- BLUR Arcade Yaris Guc-Toplama (Power-Up) Durumu (3 Slot: SURGE, SHUNT, BARGE, SHIELD)
DriftController.BlurState = {
	slots = { "SURGE", "SHUNT" } :: { string }, -- Baslangicta 2 Blur gucu hazir!
	surgeTimer = 0,
	shieldTimer = 0,
	lastUsedKind = "",
	lastUsedClock = -10,
}

DriftController.LowFX = false
DriftController.SoundMuted = false
DriftController.RaceCountdownFrozen = false

local activeCar: Model? = nil
local activeSeat: VehicleSeat? = nil
local activeCarDef: any = nil
local activeSoundPitchScale = 1.0
local photoModeLocked = false

-- Hareket & Drift Durumu
local travelYaw = 0
local bodyYaw = 0
local driftSlipRad = 0
local driftSlipVel = 0
local driftActiveState = false
local driftSide = 0
local hardSteerTimer = 0
local straightExitTimer = 0
local fwdSpeedState = 0
local prevFwdSpeed = 0
local smoothedSteer = 0
local inThrot = 0
local inBrake = 0
local brakePressure = 0 -- Gercekci kademeli fren pedali basinci (0..1)
local camReverseBlend = 0 -- Geri geri giderken (S birakilsa bile!) onden gosteren kamera gecisi
local crashRecoilVel = Vector3.zero -- Carpma etki-tepki geri savrulma hiz vektoru (Newton 3. yasa!)
local crashRecoilTimer = 0
local crashCooldown = 0
local crashShakeTimer = 0
local tireVolSmooth = 0
local airborneVelY = 0
local smoothedGroundNormal = Vector3.new(0, 1, 0)

-- GitHub A-Chassis 1.7 Motor, Volan, Debriyaj & Vites Gecis Degiskenleri
local currentGear = 1
local targetShiftGear = 1
local shiftState = "none" -- "none" | "upshift" | "downshift"
local shiftTimer = 0
local shiftCooldown = 0
local gearHoldTimer = 0   -- Otomatik viteste erken/kisa vites atmayi onleyen minimum vites tutma sayaci
local brakeHoldTimer = 0  -- S tusuna kisa dokunus = drift girisi, basili tutma = tam guc seramik fren!
local spaceHandbrakeHeld = false
local shiftKickPulse = 0  -- Vites kavradigi andaki mekanik koltuga yapistirma darbesi!
local clutchValue = 0     -- 0 = Tam Kavrama, 1 = Debriyaj Basili
local wasClutchHeld = false
local flywheelDumpBoost = 0
local rpmRaw = 950
local rpmHistory: { number } = {}
local revLimiting = false
local turboBoostBar = 0
local prevTurboBoost = 0
local lastBovClock = 0
local longGSmooth = 0     -- Boylamsal G (Gazda arkaya oturma / Frende one yigilma)
local latGSmooth = 0      -- Yanal G (Viraj yatmasi)

local steerAngleRad = 0
local wheelSpinAngle = 0
local popupAngle = 0
local nitro = GameConfig.NITRO_MAX

local comboScore = 0
local comboGrace = 0
local lastTickSent = 0
local lastSpeed = 0
local wasHighRevThrottle = false
local popCooldown = 8.0
local tandemActive = false
local tandemMult = 1
local tandemPartner = ""

local pendingDriveStuds = 0
local totalDrivenStuds = 0
local lastVisualSync = 0
local nearMissCooldowns: { [Instance]: number } = {}
local pickupCooldowns: { [Instance]: number } = {}
local cachedBpFolder: Instance? = nil
local cachedBpMapId: string = ""
local lastSyncDrift = false
local lastSyncBrake = false
local lastSyncLights = true
local blurRearHoloPart: Part? = nil
local blurShieldPart: Part? = nil

-- Cok oyunculu FPS optimizasyonu: GetDescendants() her kare calismasin diye aktif arac parcalarini onbellekle!
type CarVisualCache = {
	brakeLights: { BasePart },
	brakeLightEmitters: { Light },
	reverseLights: { BasePart },
	headlights: { { part: BasePart, light: Light? } },
	headlightBeams: { Instance },
	blinkers: { { part: BasePart, side: string } },
	paintParts: { BasePart },
	underglowBars: { BasePart },
	underglowLights: { Light },
	swJoint: Motor6D?,
	popupL: Motor6D?,
	popupR: Motor6D?,
	dashGear: TextLabel?,
	dashSpeed: TextLabel?,
	dashRpm: Frame?,
	lastBraking: boolean?,
	lastReversing: boolean?,
	lastLightsOn: boolean?,
	lastBlinkerState: string?,
}
local activeCarCache: CarVisualCache? = nil
local otherCarCache: { [Instance]: { brakeLights: { BasePart }, headlights: { BasePart }, lights: { Instance } } } = setmetatable({}, { __mode = "k" }) :: any

local function buildCarVisualCache(car: Model): CarVisualCache
	local c: CarVisualCache = {
		brakeLights = {},
		brakeLightEmitters = {},
		reverseLights = {},
		headlights = {},
		headlightBeams = {},
		blinkers = {},
		paintParts = {},
		underglowBars = {},
		underglowLights = {},
		swJoint = nil,
		popupL = nil,
		popupR = nil,
		dashGear = nil,
		dashSpeed = nil,
		dashRpm = nil,
		lastBraking = nil,
		lastReversing = nil,
		lastLightsOn = nil,
		lastBlinkerState = nil,
	}
	for _, d in ipairs(car:GetDescendants()) do
		if d:IsA("BasePart") then
			if d:GetAttribute("IsBrakeLight") then
				table.insert(c.brakeLights, d)
			elseif d:GetAttribute("IsBrakeLightEmitter") then
				local l = d:FindFirstChild("BrakeSpotLight")
				if l and l:IsA("Light") then
					table.insert(c.brakeLightEmitters, l)
				end
			elseif d:GetAttribute("IsReverseLight") then
				table.insert(c.reverseLights, d)
			elseif d:GetAttribute("IsHeadlight") then
				local l = d:FindFirstChild("HeadlightBeam")
				table.insert(c.headlights, { part = d, light = (l and l:IsA("Light")) and l or nil })
			elseif d:GetAttribute("IsHeadlightBeam") then
				local l = d:FindFirstChild("HeadlightBeam")
				if l and l:IsA("Light") then
					table.insert(c.headlightBeams, l)
				end
				for _, child in ipairs(d:GetChildren()) do
					if child:IsA("Beam") and child:GetAttribute("IsHeadlightBeam") then
						table.insert(c.headlightBeams, child)
					end
				end
			elseif d:GetAttribute("IsUnderglow") or d.Name == "UnderglowBar" or d.Name == "UnderglowLightNode" then
				if d.Name ~= "UnderglowLightNode" then
					table.insert(c.underglowBars, d)
				end
				for _, ch in ipairs(d:GetChildren()) do
					if ch:IsA("Light") then
						table.insert(c.underglowLights, ch)
					end
				end
			else
				local bs = d:GetAttribute("BlinkerSide")
				if type(bs) == "string" then
					table.insert(c.blinkers, { part = d, side = bs })
				end
			end
			if d:GetAttribute("IsCarPaint") == true or d.Name == "BodyLower" or d.Name == "HoodSlope" or d.Name == "FrontPontoon" or d.Name == "RearHaunch" or d.Name == "Roof" or d.Name == "WideFender" then
				table.insert(c.paintParts, d)
			end
		elseif d:IsA("Motor6D") then
			if d.Name == "SteeringWheelJoint" then
				c.swJoint = d
			elseif d.Name == "PopupJoint_L" then
				c.popupL = d
			elseif d.Name == "PopupJoint_R" then
				c.popupR = d
			end
		elseif d:IsA("SurfaceGui") and d.Name == "DashGui" then
			local g = d:FindFirstChild("GearText")
			local s = d:FindFirstChild("SpeedText")
			local r = d:FindFirstChild("RpmBar", true)
			c.dashGear = (g and g:IsA("TextLabel")) and g or nil
			c.dashSpeed = (s and s:IsA("TextLabel")) and s or nil
			c.dashRpm = (r and r:IsA("Frame")) and r or nil
		end
	end
	return c
end

local cameraMode = 1
local lightsOn = true
local blinkerMode = "none"
local blinkerTimer = 0
local blinkerLit = false
local camDriftSwing = 0
local camShiftPunch = 0

local wheelBaseC0: { [string]: CFrame } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local driftBankedCallback: ((any) -> ())? = nil
local firstDriftDoneCallback: ((number) -> ())? = nil

local function wrapAngle(a: number): number
	return math.atan2(math.sin(a), math.cos(a))
end

-- GitHub lisphm/A-Chassis 1.7 orijinal Desmos Tork Egrisi fonksiyonu: f(m, n, p, q, M, b, x)
local function acCurve(m: number, n: number, p: number, q: number, M: number, b: number, x: number): number
	local safeB = math.max(0.05, b)
	local denom = (safeB ^ p) - (safeB ^ m)
	if math.abs(denom) < 1e-6 then
		return 0
	end
	return math.clamp(M - (((q - n) / denom) * ((safeB ^ x) - (safeB ^ m)) + n), 0, M)
end

-- A-Chassis 1.7 Sounds.luau bant gecis penceresi (0..1 normalize RPM icin duzeltilmis gecis genisligi!)
local function bandGain(rpm: number, rangeStart: number, transStart: number, rangeEnd: number, transEnd: number): number
	local fadeIn = math.clamp((rpm - rangeStart) / math.max(0.02, transStart), 0, 1)
	local fadeOut = math.clamp(-(rpm - rangeEnd) / math.max(0.02, transEnd), 0, 1)
	return fadeIn * fadeOut
end

local BLUR_COLORS: { [string]: Color3 } = {
	SURGE = Color3.fromRGB(0, 238, 255),
	SHUNT = Color3.fromRGB(255, 42, 118),
	BARGE = Color3.fromRGB(255, 164, 24),
	SHIELD = Color3.fromRGB(56, 255, 168),
}

local BLUR_ICONS: { [string]: string } = {
	SURGE = "⚡",
	SHUNT = "💥",
	BARGE = "🟠",
	SHIELD = "🛡️",
}

local function spawnBlurPulseRing(centerCF: CFrame, col: Color3, maxRadius: number)
	local ring = Instance.new("Part")
	ring.Name = "BlurShockRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = col
	ring.Transparency = 0.18
	ring.Size = Vector3.new(0.45, 6, 6)
	ring.CFrame = centerCF * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	task.spawn(function()
		local steps = 14
		for i = 1, steps do
			local a = i / steps
			local d = 6 + (maxRadius * 2 - 6) * a
			ring.Size = Vector3.new(0.40, d, d)
			ring.Transparency = 0.18 + a * 0.78
			ring.CFrame = centerCF * CFrame.Angles(0, 0, math.rad(90))
			task.wait(0.02)
		end
		ring:Destroy()
	end)
end

local function spawnBlurShuntBolt(startCF: CFrame)
	local bolt = Instance.new("Part")
	bolt.Name = "BlurShuntBolt"
	bolt.Shape = Enum.PartType.Ball
	bolt.Size = Vector3.new(2.8, 2.8, 2.8)
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.Material = Enum.Material.Neon
	bolt.Color = BLUR_COLORS.SHUNT
	bolt.CFrame = startCF * CFrame.new(0, 0.4, -9)
	bolt.Parent = workspace

	local pl = Instance.new("PointLight")
	pl.Color = BLUR_COLORS.SHUNT
	pl.Brightness = 4
	pl.Range = 28
	pl.Parent = bolt

	task.spawn(function()
		local pos = bolt.Position
		local dir = startCF.LookVector
		for _ = 1, 28 do
			-- En yakin AI veya diger araca hafif gudumlu (homing) kilitlenme!
			local bestTarget: BasePart? = nil
			local bestDist = 115
			for _, folderName in ipairs({ "AIDriftRivals", "ActiveCars", "ActiveRaceBots" }) do
				local f = workspace:FindFirstChild(folderName)
				if f then
					for _, m in ipairs(f:GetChildren()) do
						if m:IsA("Model") and m ~= activeCar and m.PrimaryPart then
							local toT = m.PrimaryPart.Position - pos
							local d = toT.Magnitude
							if d < bestDist and toT.Unit:Dot(dir) > 0.25 then
								bestDist = d
								bestTarget = m.PrimaryPart
							end
						end
					end
				end
			end
			if bestTarget then
				dir = (dir * 0.72 + (bestTarget.Position - pos).Unit * 0.28).Unit
			end
			pos += dir * 9.5
			bolt.CFrame = CFrame.lookAt(pos, pos + dir)
			if bestTarget and (bestTarget.Position - pos).Magnitude < 11 then
				spawnBlurPulseRing(CFrame.new(bestTarget.Position), BLUR_COLORS.SHUNT, 22)
				Remotes.getEvent("NearMissTick"):FireServer()
				break
			end
			task.wait(0.018)
		end
		spawnBlurPulseRing(CFrame.new(bolt.Position), BLUR_COLORS.SHUNT, 15)
		bolt:Destroy()
	end)
end

function DriftController.useBlurPowerup(slotIdx: number?)
	if not activeCar or not activeCar.PrimaryPart or DriftController.RaceCountdownFrozen then
		return
	end
	local slots = DriftController.BlurState.slots
	local idx = math.clamp(slotIdx or 1, 1, math.max(1, #slots))
	local kind = slots[idx]
	if not kind then
		return
	end
	table.remove(slots, idx)

	local chassis = activeCar.PrimaryPart
	DriftController.BlurState.lastUsedKind = kind
	DriftController.BlurState.lastUsedClock = os.clock()

	if not DriftController.SoundMuted then
		local bov = chassis:FindFirstChild("BOV_Sound") :: Sound?
		if bov then
			bov.Volume = 0.26
			bov.PlaybackSpeed = (kind == "SURGE" and 1.32) or (kind == "SHUNT" and 0.88) or 1.12
			bov.TimePosition = 0
			bov:Play()
		end
	end

	if kind == "SURGE" then
		DriftController.BlurState.surgeTimer = 3.2
		nitro = math.min(GameConfig.NITRO_MAX, nitro + 45)
		fwdSpeedState = math.max(fwdSpeedState + 34, 65)
		camShiftPunch = 7.5
		spawnBlurPulseRing(chassis.CFrame, BLUR_COLORS.SURGE, 16)
	elseif kind == "SHUNT" then
		spawnBlurShuntBolt(chassis.CFrame)
		camShiftPunch = 4.0
	elseif kind == "BARGE" then
		spawnBlurPulseRing(chassis.CFrame, BLUR_COLORS.BARGE, 28)
		fwdSpeedState += 12
		camShiftPunch = 5.0
		Remotes.getEvent("NearMissTick"):FireServer()
	elseif kind == "SHIELD" then
		DriftController.BlurState.shieldTimer = 6.5
		spawnBlurPulseRing(chassis.CFrame, BLUR_COLORS.SHIELD, 18)
	end
end

function DriftController.setPhotoModeLocked(locked: boolean)
	photoModeLocked = locked
end

function DriftController.setRaceFrozen(frozen: boolean)
	DriftController.RaceCountdownFrozen = frozen
	if frozen then
		fwdSpeedState = 0
		driftActiveState = false
		driftSlipRad = 0
	end
end

function DriftController.realignToCarCFrame()
	if activeCar and activeCar.PrimaryPart then
		local look = activeCar.PrimaryPart.CFrame.LookVector
		bodyYaw = math.atan2(-look.X, -look.Z)
		travelYaw = bodyYaw
		driftSlipRad = 0
		driftActiveState = false
		fwdSpeedState = 0
	end
end

function DriftController.setCallbacks(onBanked: (any) -> (), onDriftScoreTick: (number) -> ())
	driftBankedCallback = onBanked
	firstDriftDoneCallback = onDriftScoreTick
end

function DriftController.getActiveCar(): Model?
	return activeCar
end

function DriftController.setLowFX(enabled: boolean)
	DriftController.LowFX = enabled
end

local radioIndex = 1
local radioSound: Sound? = nil
local overlapCutActive = false
local overlapHeavySlow = false
local lastOverlapPopClock = 0

function DriftController.setMuted(muted: boolean)
	DriftController.SoundMuted = muted
	if radioSound then
		radioSound.Volume = muted and 0 or 0.28
	end
end

function DriftController.cycleRadio(): string
	radioIndex = (radioIndex % #DriftController.RADIO_STATIONS) + 1
	local st = DriftController.RADIO_STATIONS[radioIndex]
	DriftController.Telemetry.radioIndex = radioIndex
	DriftController.Telemetry.radioName = st.name
	if not radioSound then
		local s = Instance.new("Sound")
		s.Name = "DriftMeetRadioSound"
		s.Looped = true
		s.Volume = 0.28
		s.Parent = SoundService
		radioSound = s
	end
	if radioSound then
		if st.id == "" then
			radioSound:Stop()
		else
			radioSound:Stop()
			radioSound.SoundId = st.id
			radioSound.TimePosition = 0
			radioSound.Volume = DriftController.SoundMuted and 0 or 0.28
			radioSound:Play()
		end
	end
	return st.name
end

function DriftController.cycleCamera(): string
	cameraMode = (cameraMode % #CAMERA_NAMES) + 1
	DriftController.Telemetry.cameraMode = cameraMode
	DriftController.Telemetry.cameraName = CAMERA_NAMES[cameraMode]
	return CAMERA_NAMES[cameraMode]
end

function DriftController.toggleLights(): boolean
	lightsOn = not lightsOn
	DriftController.Telemetry.lightsOn = lightsOn
	return lightsOn
end

function DriftController.setBlinker(mode: string)
	if blinkerMode == mode then
		blinkerMode = "none"
	else
		blinkerMode = mode
	end
	DriftController.Telemetry.blinkerMode = blinkerMode
end

local function playShiftAudio(isUpshift: boolean)
	if not activeCar or not activeCar.PrimaryPart or DriftController.SoundMuted then
		return
	end
	local ch = activeCar.PrimaryPart
	local engSpec = activeCarDef and activeCarDef.engine
	local isPDK = (not engSpec) or (engSpec.shiftType == "PDK")

	local gs = ch:FindFirstChild("GearShiftSound") :: Sound?
	if gs then
		gs.Volume = isPDK and 0.24 or 0.30
		gs.PlaybackSpeed = isUpshift and (isPDK and 1.24 or 0.98) or (isPDK and 1.10 or 0.88)
		gs.TimePosition = 0
		gs:Play()
	end

	-- Yuksek turbo basincinda ust vitese atarken gercek BOV tahliye sesi!
	if isUpshift and turboBoostBar > 0.55 and (os.clock() - lastBovClock) > 0.7 then
		lastBovClock = os.clock()
		local bov = ch:FindFirstChild("BOV_Sound") :: Sound?
		if bov then
			bov.Volume = math.clamp(turboBoostBar * 0.11, 0.06, 0.18)
			bov.PlaybackSpeed = 0.95 + math.clamp(turboBoostBar * 0.15, 0, 0.3)
			bov.TimePosition = 0
			bov:Play()
		end
	end
end

-- Sinirsiz Vites Degistirme Baslaticisi (Ust vites siniri yok; gittikce vites atmak zorlasir!)
local function beginGearShift(newGear: number)
	if shiftState ~= "none" or newGear == currentGear then
		return
	end
	if newGear == 0 or newGear < -1 then
		return
	end
	local engSpec = (activeCarDef and activeCarDef.engine) or CarCatalog.LIST[1].engine
	local isPDK = (engSpec.shiftType == "PDK")

	if currentGear <= 0 or newGear <= 0 then
		currentGear = newGear
		shiftCooldown = 0.22
		playShiftAudio(newGear > 0)
		return
	end

	local isUpshift = newGear > currentGear
	targetShiftGear = newGear
	shiftState = isUpshift and "upshift" or "downshift"
	local gearDelayExtra = math.min(0.18, math.max(0, newGear - 1) * 0.016)
	shiftTimer = isUpshift and ((isPDK and 0.095 or 0.175) + gearDelayExtra) or (isPDK and 0.085 or 0.15)
	shiftCooldown = (isPDK and 0.42 or 0.52) + gearDelayExtra
	gearHoldTimer = 0
	playShiftAudio(isUpshift)
end

function DriftController.shiftUp()
	if shiftState ~= "none" then
		return
	end
	if currentGear < 0 then
		beginGearShift(1)
	else
		beginGearShift(currentGear + 1)
	end
end

function DriftController.shiftDown()
	if shiftState ~= "none" then
		return
	end
	if currentGear > 1 then
		beginGearShift(currentGear - 1)
	elseif currentGear == 1 then
		-- Ileri giderken bile Geri Vitese (R) takilirsa guclu fren gorevi gorup hizla durdurur ve geriye gecer!
		beginGearShift(-1)
	end
end

function DriftController.honk()
	if activeCar and activeCar.PrimaryPart and not DriftController.SoundMuted then
		local h = activeCar.PrimaryPart:FindFirstChild("HornSound") :: Sound?
		if h then
			h:Play()
		end
	end
end

local function computeComboMult(score: number): number
	local m = 1
	for _, t in ipairs(GameConfig.MULTIPLIER_THRESHOLDS) do
		if score >= t.score then
			m = t.mult
		end
	end
	return m
end

local function setSmokeAndTrail(car: Model, active: boolean, intensity: number)
	local rate = (active and not DriftController.LowFX) and math.clamp(intensity * 54, 16, 72) or 0
	for _, d in ipairs(car:GetDescendants()) do
		if d:IsA("ParticleEmitter") and d.Name == "TireSmoke" then
			d.Rate = rate
		elseif d:IsA("Trail") and d.Name == "SkidTrail" then
			d.Enabled = active and not DriftController.LowFX
		end
	end
end

local function triggerSubtleExhaustBurble(car: Model, broadcast: boolean)
	if DriftController.LowFX then
		return
	end
	for _, d in ipairs(car:GetDescendants()) do
		if d:IsA("ParticleEmitter") and d.Name == "ExhaustFlame" then
			d:Emit(2)
		end
	end
	local chassis = car.PrimaryPart
	if chassis and not DriftController.SoundMuted then
		local pop = chassis:FindFirstChild("PopBangSound") :: Sound?
		if pop then
			pop.Volume = 0.045
			pop.PlaybackSpeed = 0.76 + math.random() * 0.16
			pop:Play()
		end
	end
	if broadcast then
		Remotes.getEvent("ExhaustPop"):FireServer()
	end
end

local function commitCombo(crashed: boolean)
	if comboScore >= 80 then
		Remotes.getEvent("DriftCommit"):FireServer(math.floor(comboScore), crashed)
	end
	comboScore = 0
	comboGrace = 0
	tandemActive = false
	tandemMult = 1
	tandemPartner = ""
end

local LOOP_SOUND_NAMES = { "ENG_Idle", "ENG_LowMid", "ENG_High", "ENG_Redline", "ENG_Offload", "TUR_Spool", "TireScreechSound" }

local attachInFlight = false
local function attachCar(seat: VehicleSeat)
	if attachInFlight then
		return
	end
	local car = seat.Parent
	if not car or not car:IsA("Model") then
		return
	end
	if activeCar == car and activeSeat == seat and car.PrimaryPart then
		return
	end
	attachInFlight = true
	if not car.PrimaryPart then
		for _ = 1, 20 do
			if not seat.Parent or seat.Parent ~= car then
				attachInFlight = false
				return
			end
			if car.PrimaryPart then
				break
			end
			task.wait(0.05)
		end
	end
	attachInFlight = false
	if not car.PrimaryPart then
		return
	end
	if activeCar and activeCar ~= car then
		-- Onceki aractan temiz ayril
		activeCar = nil
		activeSeat = nil
	end
	activeSeat = seat
	activeCar = car
	DriftController.RaceCountdownFrozen = false
	activeCarDef = CarCatalog.get(car:GetAttribute("CarId") or CarCatalog.DEFAULT_ID) or CarCatalog.LIST[1]
	local engSpec = activeCarDef.engine or CarCatalog.LIST[1].engine
	local sFamily = tostring(car:GetAttribute("SoundFamily") or engSpec.soundFamily or "gt3_flat6")
	local bank = ModCatalog.PORSCHE_SOUND_BANKS[sFamily] or ModCatalog.PORSCHE_SOUND_BANKS.gt3_flat6
	local carPitchOff = tonumber(car:GetAttribute("CarPitchOffset")) or 1.0
	activeSoundPitchScale = (bank.pitchScale or 1.0) * carPitchOff

	DriftController.Telemetry.inCar = true
	DriftController.Telemetry.carName = activeCarDef.name
	DriftController.Telemetry.redline = engSpec.redline
	DriftController.Telemetry.shiftType = engSpec.shiftType

	table.clear(wheelBaseC0)
	table.clear(rpmHistory)
	activeCarCache = buildCarVisualCache(car)
	local wf = car:FindFirstChild("Wheels")
	if wf then
		for _, j in ipairs(wf:GetDescendants()) do
			if j:IsA("Motor6D") and string.find(j.Name, "_SteerJoint") then
				wheelBaseC0[j.Name] = j.C0
			end
		end
	end

	local look = car.PrimaryPart.CFrame.LookVector
	bodyYaw = math.atan2(-look.X, -look.Z)
	travelYaw = bodyYaw
	driftSlipRad = 0
	driftSlipVel = 0
	driftActiveState = false
	driftSide = 0
	smoothedSteer = 0
	inThrot = 0
	inBrake = 0
	brakePressure = 0
	camReverseBlend = 0
	crashRecoilVel = Vector3.zero
	crashRecoilTimer = 0
	crashCooldown = 0
	crashShakeTimer = 0
	hardSteerTimer = 0
	straightExitTimer = 0
	smoothedGroundNormal = Vector3.new(0, 1, 0)

	local initVel = car.PrimaryPart.AssemblyLinearVelocity
	fwdSpeedState = Vector3.new(initVel.X, 0, initVel.Z):Dot(Vector3.new(-math.sin(bodyYaw), 0, -math.cos(bodyYaw)))
	prevFwdSpeed = fwdSpeedState
	airborneVelY = 0
	lastSpeed = math.abs(fwdSpeedState)
	currentGear = 1
	shiftState = "none"
	shiftTimer = 0
	gearHoldTimer = 0
	brakeHoldTimer = 0
	spaceHandbrakeHeld = false
	shiftKickPulse = 0
	flywheelDumpBoost = 0
	turboBoostBar = 0
	rpmRaw = engSpec.idleRPM + 550 -- Mars ani kisa devir yukselmesi (startup flare!)
	tireVolSmooth = 0

	-- Space tusunun Roblox karakterini koltuktan ziplatmasini %100 engelle; Space SADECE El Freni olsun!
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			hum.JumpPower = 0
			hum.JumpHeight = 0
		end)
	end
	pcall(function()
		ContextActionService:UnbindAction("PorscheSpaceHandbrake")
	end)
	ContextActionService:BindActionAtPriority("PorscheSpaceHandbrake", function(_actionName, inputState, _inputObj)
		if inputState == Enum.UserInputState.Begin then
			spaceHandbrakeHeld = true
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			spaceHandbrakeHeld = false
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 120, Enum.KeyCode.Space)

	-- Gercek Porsche Mars Sesi + 5-Bant Motor Loop Baslatma!
	if not DriftController.SoundMuted then
		local ign = car.PrimaryPart:FindFirstChild("IGN_Startup") :: Sound?
		if ign then
			ign.TimePosition = 0
			ign:Play()
		end
	end
	for _, sName in ipairs(LOOP_SOUND_NAMES) do
		local snd = car.PrimaryPart:FindFirstChild(sName) :: Sound?
		if snd and not snd.IsPlaying then
			snd:Play()
		end
	end

	local linVel = car.PrimaryPart:FindFirstChild("DriftVelocity") :: LinearVelocity?
	if linVel then
		linVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		linVel.MaxForce = 520000
	end
	local bodyAlign = car.PrimaryPart:FindFirstChild("BodyAlign") :: AlignOrientation?
	if bodyAlign then
		bodyAlign.MaxTorque = 700000
		bodyAlign.Responsiveness = 36
	end
	local prompt = seat:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = false
	end
	local ownTag = car.PrimaryPart:FindFirstChild("OwnerTag") :: BillboardGui?
	if ownTag then
		ownTag.Enabled = false
	end
end

local function detachCar()
	if blurRearHoloPart then
		blurRearHoloPart:Destroy()
		blurRearHoloPart = nil
	end
	if blurShieldPart then
		blurShieldPart:Destroy()
		blurShieldPart = nil
	end
	activeCarCache = nil
	spaceHandbrakeHeld = false
	pcall(function()
		ContextActionService:UnbindAction("PorscheSpaceHandbrake")
	end)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum.JumpPower = 50
			hum.JumpHeight = 7.2
		end)
	end
	if activeCar and activeCar.PrimaryPart then
		commitCombo(false)
		setSmokeAndTrail(activeCar, false, 0)
		for _, sName in ipairs(LOOP_SOUND_NAMES) do
			local snd = activeCar.PrimaryPart:FindFirstChild(sName) :: Sound?
			if snd then snd.Volume = 0 end
		end
		local linVel = activeCar.PrimaryPart:FindFirstChild("DriftVelocity") :: LinearVelocity?
		if linVel then
			linVel.VectorVelocity = Vector3.zero
			linVel.MaxForce = 0
		end
		local bodyAlign = activeCar.PrimaryPart:FindFirstChild("BodyAlign") :: AlignOrientation?
		if bodyAlign then
			bodyAlign.MaxTorque = 0
		end
		if activeSeat then
			local prompt = activeSeat:FindFirstChildOfClass("ProximityPrompt")
			if prompt then prompt.Enabled = true end
		end
		local ownTag = activeCar.PrimaryPart:FindFirstChild("OwnerTag") :: BillboardGui?
		if ownTag then
			ownTag.Enabled = true
		end
	end
	if not photoModeLocked then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			if hum then
				cam.CameraSubject = hum
			end
			cam.FieldOfView = 70
		end
	end
	activeSeat = nil
	activeCar = nil
	activeCarDef = nil
	driftActiveState = false
	driftSlipRad = 0
	fwdSpeedState = 0
	shiftState = "none"
	DriftController.Telemetry.inCar = false
	DriftController.Telemetry.speedKmh = 0
	DriftController.Telemetry.isDrifting = false
	DriftController.Telemetry.comboScore = 0
	DriftController.Telemetry.comboMult = 1
	DriftController.Telemetry.magnetLocked = false
end

-- A-Chassis 1.7 Cok-Katmanli Gercek Porsche Ses Mikseri
local function updatePorscheEngineAudio(chassis: BasePart, rpm: number, engSpec: any, effThrottle: number, dt: number, isDrifting: boolean, groundedCount: number, angleDeg: number)
	if DriftController.SoundMuted then
		for _, sName in ipairs(LOOP_SOUND_NAMES) do
			local s = chassis:FindFirstChild(sName) :: Sound?
			if s then s.Volume = 0 end
		end
		return
	end

	-- 6 karelik RPM yumusatma (A-Chassis Sounds.luau rpmHistory)
	table.insert(rpmHistory, rpm)
	if #rpmHistory > 6 then
		table.remove(rpmHistory, 1)
	end
	local smoothRpm = 0
	for _, v in ipairs(rpmHistory) do
		smoothRpm += v
	end
	smoothRpm /= #rpmHistory

	local idle = engSpec.idleRPM
	local red = engSpec.redline
	local rpmNorm = math.clamp((smoothRpm - idle) / math.max(500, red - idle), 0, 1.05)
	local pScale = activeSoundPitchScale

	-- 1) ENG_Idle (Rolanti Boxer / V10 / V8 homurtusu: 0 .. 34% devir)
	local sIdle = chassis:FindFirstChild("ENG_Idle") :: Sound?
	if sIdle then
		local g = bandGain(rpmNorm, -0.35, 0.12, 0.36, 0.18)
		sIdle.Volume = g * (0.40 - effThrottle * 0.08)
		sIdle.PlaybackSpeed = (0.88 + rpmNorm * 0.52) * pScale
	end

	-- 2) ENG_LowMid (Alt-Orta Devir Tok Cekis: 10% .. 66% devir)
	local sLow = chassis:FindFirstChild("ENG_LowMid") :: Sound?
	if sLow then
		local g = bandGain(rpmNorm, 0.08, 0.15, 0.68, 0.18)
		sLow.Volume = g * (0.26 + effThrottle * 0.30)
		sLow.PlaybackSpeed = (0.72 + rpmNorm * 0.72) * pScale
		local eq = sLow:FindFirstChild("ToneEQ") :: EqualizerSoundEffect?
		if eq then
			eq.HighGain = -4 + effThrottle * 6
		end
	end

	-- 3) ENG_High (Ust Devir Metalik Porsche Boxer / V10 Kukremesi: 38% .. 96% devir)
	local sHigh = chassis:FindFirstChild("ENG_High") :: Sound?
	if sHigh then
		local g = bandGain(rpmNorm, 0.36, 0.18, 1.04, 0.14)
		sHigh.Volume = g * (0.28 + effThrottle * 0.34)
		sHigh.PlaybackSpeed = (0.78 + rpmNorm * 0.58) * pScale
		local eq = sHigh:FindFirstChild("ToneEQ") :: EqualizerSoundEffect?
		if eq then
			eq.MidGain = 1 + effThrottle * 4
			eq.HighGain = -2 + effThrottle * 7
		end
	end

	-- 4) ENG_Redline (Yuksek Devir GT3 / Carrera GT V10 Ciglik Katmani: 72% .. 105% devir)
	local sRed = chassis:FindFirstChild("ENG_Redline") :: Sound?
	if sRed then
		local g = math.clamp((rpmNorm - 0.70) / 0.24, 0, 1)
		sRed.Volume = g * (0.26 + effThrottle * 0.32)
		sRed.PlaybackSpeed = (0.88 + (rpmNorm - 0.70) * 0.66) * pScale
	end

	-- 5) ENG_Offload (Gazdan Ayagini Cekince / Vites Arasinda Kompresyon Hiriltisi)
	local sOff = chassis:FindFirstChild("ENG_Offload") :: Sound?
	if sOff then
		local offFactor = math.clamp(1 - effThrottle * 1.5, 0, 1) * math.clamp((rpmNorm - 0.16) / 0.25, 0, 1)
		sOff.Volume = offFactor * 0.28
		sOff.PlaybackSpeed = (0.76 + rpmNorm * 0.54) * pScale
	end

	-- 6) TUR_Spool (Turbolu araclarda basinc isligi, Taycan EV'de elektrik turbin sesi!)
	local sTur = chassis:FindFirstChild("TUR_Spool") :: Sound?
	if sTur then
		if engSpec.soundFamily == "taycan_ev" then
			sTur.Volume = 0.20 + effThrottle * 0.25
			sTur.PlaybackSpeed = 0.65 + rpmNorm * 1.15
		elseif engSpec.turboCount > 0 and turboBoostBar > 0.05 then
			local bNorm = math.clamp(turboBoostBar / math.max(0.8, engSpec.maxBoostBar), 0, 1.2)
			sTur.Volume = bNorm * 0.24
			sTur.PlaybackSpeed = 0.80 + bNorm * 0.64
		else
			sTur.Volume = 0
		end
	end

	-- 7) Lastik Kayma Sesi
	local tire = chassis:FindFirstChild("TireScreechSound") :: Sound?
	local targetTireVol = (isDrifting and groundedCount > 0)
		and math.clamp((angleDeg - 9) / 40 * 0.16, 0.03, 0.16)
		or 0
	tireVolSmooth += (targetTireVol - tireVolSmooth) * math.min(1, dt * 9.0)
	if tire then
		tire.Volume = tireVolSmooth
		tire.PlaybackSpeed = 0.94 + math.clamp(angleDeg / 130, 0, 0.24)
	end
end

local function updateCarVisuals(car: Model, dt: number, fwdSpeed: number, wheelSpinExtra: number, visualSteerNorm: number, braking: boolean, reversing: boolean, wheelOffsets: { [string]: number }?, isBurnout: boolean)
	local spinRate = isBurnout and 26 or (fwdSpeed * 0.72)
	wheelSpinAngle += spinRate * dt
	local targetSteerRad = math.rad(math.clamp(visualSteerNorm, -1, 1) * DriftController.ECU.steeringAngle)
	steerAngleRad += (targetSteerRad - steerAngleRad) * math.min(1, dt * 12)

	local wheelFolder = car:FindFirstChild("Wheels")
	if wheelFolder then
		for _, j in ipairs(wheelFolder:GetDescendants()) do
			if j:IsA("Motor6D") then
				if string.find(j.Name, "_SteerJoint") then
					local prefix = string.sub(j.Name, 1, 2)
					local base = wheelBaseC0[j.Name] or j.C0
					local dy = wheelOffsets and (wheelOffsets[prefix] or 0) or 0
					local isFront = (prefix == "FL" or prefix == "FR")
					if isFront then
						j.C0 = CFrame.new(base.Position + Vector3.new(0, dy, 0)) * (base - base.Position) * CFrame.Angles(0, steerAngleRad, 0)
					else
						j.C0 = CFrame.new(base.Position + Vector3.new(0, dy, 0)) * (base - base.Position)
					end
				elseif string.find(j.Name, "_SpinJoint") then
					local prefix = string.sub(j.Name, 1, 2)
					local rearSlipMult = ((prefix == "RL" or prefix == "RR") and (1 + wheelSpinExtra * 0.85)) or 1
					j.C1 = CFrame.Angles(wheelSpinAngle * rearSlipMult, 0, 0)
				end
			end
		end
	end

	local vc = activeCarCache
	if not vc then
		vc = buildCarVisualCache(car)
		activeCarCache = vc
	end

	if vc.swJoint then
		vc.swJoint.C1 = CFrame.Angles(0, 0, -steerAngleRad * 1.95)
	end

	local targetPop = lightsOn and math.rad(68) or 0
	popupAngle += (targetPop - popupAngle) * math.min(1, dt * 8)
	if vc.popupL then
		vc.popupL.C1 = CFrame.new(0, 0, -0.45) * CFrame.Angles(popupAngle, 0, 0)
	end
	if vc.popupR then
		vc.popupR.C1 = CFrame.new(0, 0, -0.45) * CFrame.Angles(popupAngle, 0, 0)
	end

	blinkerTimer += dt
	if blinkerTimer >= 0.44 then
		blinkerTimer = 0
		blinkerLit = not blinkerLit
	end

	-- Sadece durum degisince renk/isik guncelle (sifir GetDescendants!)
	if vc.lastBraking ~= braking then
		vc.lastBraking = braking
		local col = braking and Color3.fromRGB(255, 68, 82) or Color3.fromRGB(165, 16, 28)
		for _, p in ipairs(vc.brakeLights) do p.Color = col end
		local emBright = braking and 3.4 or 0.65
		for _, em in ipairs(vc.brakeLightEmitters) do em.Brightness = emBright end
	end
	if vc.lastReversing ~= reversing then
		vc.lastReversing = reversing
		local col = reversing and Color3.fromRGB(245, 250, 255) or Color3.fromRGB(70, 76, 88)
		for _, p in ipairs(vc.reverseLights) do p.Color = col end
	end
	if vc.lastLightsOn ~= lightsOn then
		vc.lastLightsOn = lightsOn
		local col = lightsOn and Color3.fromRGB(238, 248, 255) or Color3.fromRGB(48, 54, 68)
		for _, item in ipairs(vc.headlights) do
			item.part.Color = col
			if item.light then item.light.Enabled = lightsOn end
		end
		for _, beam in ipairs(vc.headlightBeams) do
			if beam:IsA("Light") or beam:IsA("Beam") then
				beam.Enabled = lightsOn
			end
		end
	end
	local blinkKey = blinkerLit and blinkerMode or "off"
	if vc.lastBlinkerState ~= blinkKey then
		vc.lastBlinkerState = blinkKey
		for _, item in ipairs(vc.blinkers) do
			local on = blinkerLit and (blinkerMode == "hazard" or (blinkerMode == "left" and item.side == "Left") or (blinkerMode == "right" and item.side == "Right"))
			item.part.Color = on and Color3.fromRGB(255, 168, 20) or Color3.fromRGB(78, 46, 12)
		end
	end

	if vc.dashGear then
		vc.dashGear.Text = (currentGear == -1 and "R") or (currentGear == 0 and "N") or tostring(currentGear)
		vc.dashGear.TextColor3 = DriftController.Telemetry.shiftLight and Color3.fromRGB(255, 64, 72) or Color3.fromRGB(255, 204, 46)
	end
	if vc.dashSpeed then
		vc.dashSpeed.Text = string.format("%03d", DriftController.Telemetry.speedKmh)
	end
	if vc.dashRpm then
		vc.dashRpm.Size = UDim2.fromScale(math.clamp(DriftController.Telemetry.rpm, 0, 1), 1)
		vc.dashRpm.BackgroundColor3 = DriftController.Telemetry.shiftLight and Color3.fromRGB(255, 58, 72) or Color3.fromRGB(0, 238, 255)
	end

	local t = os.clock()
	local animPaint = car:GetAttribute("AnimatedPaint")
	if animPaint == "aurora" or animPaint == "cyber" then
		local col = (animPaint == "aurora")
			and Color3.fromHSV((t * 0.14) % 1, 0.78, 1)
			or Color3.fromHSV(0.5 + math.sin(t * 2.2) * 0.18, 0.9, 1)
		for _, p in ipairs(vc.paintParts) do
			p.Color = col
		end
	end

	if car:GetAttribute("RGBNeon") == true then
		local col = Color3.fromHSV((t * 0.35) % 1, 0.95, 1)
		for _, bar in ipairs(vc.underglowBars) do
			bar.Color = col
		end
		for _, pl in ipairs(vc.underglowLights) do
			pl.Color = col
		end
	end
end

local function updateCamera(_car: Model, chassis: BasePart, moveDir3D: Vector3, speed: number, dt: number, nitroActive: boolean)
	if photoModeLocked then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local forward = chassis.CFrame.LookVector
	camShiftPunch += (shiftKickPulse * 2.6 - camShiftPunch) * math.min(1, dt * 16)

	if cameraMode == 4 then
		cam.CameraType = Enum.CameraType.Scriptable
		local headOffset = Vector3.new(-((activeCarDef.size.X or 7.6) * 0.21), 2.32, 0.55 - camShiftPunch * 0.08)
		local eyePos = chassis.CFrame:PointToWorldSpace(headOffset)
		local lookTarget = chassis.CFrame:PointToWorldSpace(headOffset + Vector3.new(0, -0.15, -14))
		cam.CFrame = CFrame.lookAt(eyePos, lookTarget)
		cam.FieldOfView = 76 + camShiftPunch + (nitroActive and 5 or 0)
	elseif cameraMode == 3 then
		cam.CameraType = Enum.CameraType.Scriptable
		local hoodPos = chassis.CFrame:PointToWorldSpace(Vector3.new(0, 2.45, -2.4))
		local target = chassis.CFrame:PointToWorldSpace(Vector3.new(0, 1.95, -32))
		cam.CFrame = CFrame.lookAt(hoodPos, target)
		cam.FieldOfView = 75 + math.clamp(speed / 11, 0, 14) + camShiftPunch
	else
		-- Hiz Hissettiren + Vites Gecis Darbeli + Geri Giderken Otomatik Onden Gosteren Takip Kamerasi!
		cam.CameraType = Enum.CameraType.Scriptable
		local baseDist = (cameraMode == 2) and 15.2 or 20.8
		local dist = baseDist + math.clamp(longGSmooth * 0.9, -1.2, 1.8) - camShiftPunch * 0.35
		local height = (cameraMode == 2) and 5.1 or 6.9

		-- Geri tusu birakilsa bile arac geri akiyorsa (fwdSpeedState < -1.2) kamera otomatik onde dursun!
		local targetRev = (fwdSpeedState < -1.2) and 1 or ((fwdSpeedState > 1.5) and 0 or camReverseBlend)
		camReverseBlend += (targetRev - camReverseBlend) * math.min(1, dt * (targetRev > 0.5 and 5.0 or 5.5))

		local targetSwing = math.clamp(driftSlipRad * 0.52, -0.44, 0.44) * (1 - camReverseBlend)
		camDriftSwing += (targetSwing - camDriftSwing) * math.min(1, dt * 5.5)

		local baseDir = (speed > 10 and moveDir3D.Magnitude > 0.1 and camReverseBlend < 0.25) and moveDir3D.Unit or forward
		local blendedDir = (baseDir * 0.68 + forward * 0.32)
		blendedDir = (blendedDir.Magnitude < 0.05) and forward or blendedDir.Unit

		-- Geri viteste / geri kayarken kamerayi aracin yanindan yumusakca ONUNE dondur (180 deg)
		if camReverseBlend > 0.005 then
			local revAng = math.pi * camReverseBlend
			local cA = math.cos(revAng)
			local sA = math.sin(revAng)
			blendedDir = Vector3.new(
				blendedDir.X * cA - blendedDir.Z * sA,
				blendedDir.Y,
				blendedDir.X * sA + blendedDir.Z * cA
			).Unit
		end

		local rightVec = blendedDir:Cross(Vector3.new(0, 1, 0))
		rightVec = (rightVec.Magnitude > 0.05) and rightVec.Unit or Vector3.new(1, 0, 0)

		local shakeOffset = Vector3.zero
		if crashShakeTimer > 0 then
			local amp = math.clamp(crashShakeTimer * 2.8, 0, 0.95)
			shakeOffset = Vector3.new((math.random() - 0.5) * amp, (math.random() - 0.5) * amp, (math.random() - 0.5) * amp)
		end
		local sideOffset = rightVec * (camDriftSwing * 4.2) + shakeOffset
		local desiredPos = chassis.Position - blendedDir * dist + Vector3.new(0, height, 0) + sideOffset
		local lookAtPt = chassis.Position + blendedDir * 9.0 + Vector3.new(0, 1.75, 0)
		local desiredCF = CFrame.lookAt(desiredPos, lookAtPt) * CFrame.Angles(0, 0, -camDriftSwing * 0.05)

		cam.CFrame = cam.CFrame:Lerp(desiredCF, math.min(1, dt * 9.5))
		local targetFov = 69 + math.clamp(speed / 9.2, 0, 17) + camShiftPunch + (nitroActive and 7 or 0)
		cam.FieldOfView += (targetFov - cam.FieldOfView) * math.min(1, dt * 6.5)
	end
end

local function checkNearMiss(myChassis: BasePart, speedStuds: number)
	if speedStuds < GameConfig.NEAR_MISS_MIN_SPEED then
		return
	end
	local now = os.clock()
	local myPos = myChassis.Position

	local function tryTarget(targetModel: Model)
		if targetModel == activeCar or not targetModel.PrimaryPart then
			return
		end
		local lastHit = nearMissCooldowns[targetModel]
		if lastHit and (now - lastHit) < GameConfig.NEAR_MISS_COOLDOWN then
			return
		end
		local d = (targetModel.PrimaryPart.Position - myPos).Magnitude
		if d > 5.2 and d <= GameConfig.NEAR_MISS_DISTANCE then
			nearMissCooldowns[targetModel] = now
			Remotes.getEvent("NearMissTick"):FireServer()
		end
	end

	local activeCarsFolder = workspace:FindFirstChild("ActiveCars")
	if activeCarsFolder then
		for _, m in ipairs(activeCarsFolder:GetChildren()) do
			if m:IsA("Model") then tryTarget(m) end
		end
	end
	local rivalsFolder = workspace:FindFirstChild("AIDriftRivals")
	if rivalsFolder then
		for _, m in ipairs(rivalsFolder:GetChildren()) do
			if m:IsA("Model") then tryTarget(m) end
		end
	end
end

function DriftController.init()
	local driftBankedEv = Remotes.getEvent("DriftBanked")
	driftBankedEv.OnClientEvent:Connect(function(payload)
		if type(payload) ~= "table" then return end
		if payload.kind == "tandem" then
			tandemActive = payload.active == true
			tandemMult = payload.mult or 1
			tandemPartner = payload.partnerName or ""
		elseif payload.kind == "pending" then
			DriftController.Telemetry.pendingCash = tonumber(payload.cash) or 0
			DriftController.Telemetry.pendingScore = tonumber(payload.score) or 0
			DriftController.Telemetry.pendingCombos = tonumber(payload.combos) or 0
			if driftBankedCallback then
				driftBankedCallback(payload)
			end
		elseif payload.kind == "menu_payout" then
			DriftController.Telemetry.pendingCash = 0
			DriftController.Telemetry.pendingScore = 0
			DriftController.Telemetry.pendingCombos = 0
			if driftBankedCallback then
				driftBankedCallback(payload)
			end
		elseif payload.kind == "bank" and driftBankedCallback then
			driftBankedCallback(payload)
		end
	end)

	Remotes.getEvent("ExhaustPop").OnClientEvent:Connect(function(carModel)
		if carModel and carModel:IsA("Model") and carModel ~= activeCar then
			triggerSubtleExhaustBurble(carModel, false)
		end
	end)

	Remotes.getEvent("CarVisualSync").OnClientEvent:Connect(function(carModel, isDriftingOther, isBrakingOther, lightsOther)
		if not carModel or not carModel:IsA("Model") or carModel == activeCar then
			return
		end
		setSmokeAndTrail(carModel, isDriftingOther == true, 0.85)
		local oc = otherCarCache[carModel]
		if not oc then
			oc = { brakeLights = {}, headlights = {}, lights = {} }
			for _, p in ipairs(carModel:GetDescendants()) do
				if p:IsA("BasePart") then
					if p:GetAttribute("IsBrakeLight") then
						table.insert(oc.brakeLights, p)
					elseif p:GetAttribute("IsHeadlight") then
						table.insert(oc.headlights, p)
						local l = p:FindFirstChild("HeadlightBeam")
						if l and l:IsA("Light") then table.insert(oc.lights, l) end
					elseif p:GetAttribute("IsHeadlightBeam") then
						local l = p:FindFirstChild("HeadlightBeam")
						if l and l:IsA("Light") then table.insert(oc.lights, l) end
						for _, child in ipairs(p:GetChildren()) do
							if child:IsA("Beam") and child:GetAttribute("IsHeadlightBeam") then
								table.insert(oc.lights, child)
							end
						end
					end
				end
			end
			otherCarCache[carModel] = oc
		end
		local bCol = isBrakingOther and Color3.fromRGB(255, 86, 98) or Color3.fromRGB(165, 16, 28)
		local hCol = lightsOther and Color3.fromRGB(238, 248, 255) or Color3.fromRGB(48, 54, 68)
		for _, p in ipairs(oc.brakeLights) do p.Color = bCol end
		for _, p in ipairs(oc.headlights) do p.Color = hCol end
		for _, l in ipairs(oc.lights) do
			if l:IsA("Light") or l:IsA("Beam") then
				l.Enabled = lightsOther
			end
		end
	end)

	local function hookCharacter(char: Model)
		local hum = char:WaitForChild("Humanoid") :: Humanoid
		hum.Seated:Connect(function(active, seatPart)
			if active and seatPart and seatPart:IsA("VehicleSeat") then
				attachCar(seatPart)
			else
				detachCar()
			end
		end)
		if hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
			attachCar(hum.SeatPart)
		end
	end

	if LocalPlayer.Character then
		task.spawn(hookCharacter, LocalPlayer.Character)
	end
	LocalPlayer.CharacterAdded:Connect(hookCharacter)

	-- Kisayollar: R = Arabadan In (veya Yayayken Bin), F = Araci Duzelt, Space = El Freni, E/Q = Vites!
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp or photoModeLocked then
			return
		end
		local kc = input.KeyCode
		if kc == Enum.KeyCode.R then
			if activeCar then
				if not DriftController.RaceCountdownFrozen then
					Remotes.getEvent("ExitCar"):FireServer()
				end
			elseif LocalPlayer:GetAttribute("InLobby") ~= true then
				Remotes.getEvent("SpawnCar"):FireServer()
			end
			return
		end
		if not activeCar then
			return
		end
		if kc == Enum.KeyCode.F or kc == Enum.KeyCode.LeftAlt or kc == Enum.KeyCode.One then
			DriftController.useBlurPowerup(1)
		elseif kc == Enum.KeyCode.Two then
			DriftController.useBlurPowerup(2)
		elseif kc == Enum.KeyCode.Three then
			DriftController.useBlurPowerup(3)
		elseif kc == Enum.KeyCode.H then
			Remotes.getEvent("FlipCar"):FireServer()
			task.delay(0.12, DriftController.realignToCarCFrame)
		elseif kc == Enum.KeyCode.V then
			DriftController.cycleCamera()
		elseif kc == Enum.KeyCode.L then
			DriftController.toggleLights()
		elseif kc == Enum.KeyCode.Z then
			DriftController.setBlinker("left")
		elseif kc == Enum.KeyCode.X then
			DriftController.setBlinker("right")
		elseif kc == Enum.KeyCode.B then
			DriftController.setBlinker("hazard")
		elseif kc == Enum.KeyCode.G then
			DriftController.honk()
		elseif kc == Enum.KeyCode.M then
			DriftController.ECU.manualTransmission = not DriftController.ECU.manualTransmission
			DriftController.Telemetry.manualMode = DriftController.ECU.manualTransmission
		elseif kc == Enum.KeyCode.E then
			-- PDK Paddle Shift+: Hem manuelde hem otomatikte direksiyon kulakcigi gibi ust vitese gecirir!
			DriftController.shiftUp()
		elseif kc == Enum.KeyCode.Q then
			-- PDK Paddle Shift-: Asagi vitese ara gazli (rev-match) indirir!
			DriftController.shiftDown()
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		local safeDt = math.min(dt, 0.04)
		local dt60 = safeDt * 60

		-- Arac calistirma guvenlik agi: Koltukta oturuyorsak ama attachCar geciktiyse aninda bagla!
		if not activeCar or not activeSeat or not activeCar.Parent or not activeCar.PrimaryPart then
			local ch = LocalPlayer.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if hum and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
				task.spawn(attachCar, hum.SeatPart)
			end
			return
		end

		local chassis = activeCar.PrimaryPart
		local stats = activeCarDef.stats
		local engSpec = activeCarDef.engine or CarCatalog.LIST[1].engine
		local ecu = DriftController.ECU

		if DriftController.RaceCountdownFrozen then
			local look = chassis.CFrame.LookVector
			bodyYaw = math.atan2(-look.X, -look.Z)
			travelYaw = bodyYaw
			driftSlipRad = 0
			driftActiveState = false
			fwdSpeedState = 0
		end

		-- =========================================================================
		-- 1. A-CHASSIS GAZ / FREN / DIREKSIYON / DEBRIYAJ GIRDILERI
		-- =========================================================================
		local wDown = UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) or DriftController.TouchInput.throttle > 0
		local sDown = UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) or DriftController.TouchInput.throttle < 0
		local isBurnout = (not DriftController.RaceCountdownFrozen) and wDown and sDown and math.abs(fwdSpeedState) < 22

		local rawThrot = (wDown and not sDown) and 1 or 0
		local rawBrake = (sDown and not wDown) and 1 or 0
		-- A-Chassis Inputs(dt) yumusatma
		if inThrot <= rawThrot then
			inThrot = math.min(rawThrot, inThrot + 0.16 * dt60)
		else
			inThrot = math.max(rawThrot, inThrot - 0.24 * dt60)
		end
		if inBrake <= rawBrake then
			inBrake = math.min(rawBrake, inBrake + 0.42 * dt60) -- Aninda keskin fren tepkisi!
		else
			inBrake = math.max(rawBrake, inBrake - 0.30 * dt60)
		end
		if sDown and not wDown then
			brakeHoldTimer += safeDt
		else
			brakeHoldTimer = 0
		end

		local rawSteer = DriftController.TouchInput.steer
		if not photoModeLocked and rawSteer == 0 then
			if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
				rawSteer = 1
			elseif UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
				rawSteer = -1
			end
		end
		-- Cocuk dostu, cok yavas, yumusak ve TAM kontrollu A/D direksiyon tepkisi!
		local speedDecay = 1 - math.clamp(math.abs(fwdSpeedState) / 260, 0, 0.28)
		local steerRate = (rawSteer == 0) and 4.6 or (2.95 * speedDecay)
		smoothedSteer += (rawSteer - smoothedSteer) * math.min(1, safeDt * steerRate)
		local steer = smoothedSteer

		local handbrake = DriftController.TouchInput.handbrake or (not photoModeLocked and (spaceHandbrakeHeld or UserInputService:IsKeyDown(Enum.KeyCode.Space)))
		local playerClutchHeld = DriftController.TouchInput.clutch or (not photoModeLocked and UserInputService:IsKeyDown(Enum.KeyCode.C))
		local usingNitro = (not DriftController.RaceCountdownFrozen) and (DriftController.TouchInput.nitro or (not photoModeLocked and (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift))))

		-- =========================================================================
		-- 2. YUZEY EGIMI & 4-TEKER SUSPANSIYON RAYCAST
		-- =========================================================================
		rayParams.FilterDescendantsInstances = { activeCar }
		local rayLen = 5.4
		local targetClearance = 1.80
		local wheelOffsets: { [string]: number } = {}
		local groundedCount = 0
		local normalSum = Vector3.zero
		local distSum = 0

		for _, key in ipairs({ "FL", "FR", "RL", "RR" }) do
			local att = chassis:FindFirstChild("SuspAtt_" .. key) :: Attachment?
			if att then
				local origin = att.WorldPosition
				local hit = workspace:Raycast(origin, -chassis.CFrame.UpVector * rayLen, rayParams)
				if not hit then
					hit = workspace:Raycast(origin, Vector3.new(0, -rayLen, 0), rayParams)
				end
				if hit and hit.Normal.Y > 0.35 then
					groundedCount += 1
					local dist = (origin - hit.Position).Magnitude
					normalSum += hit.Normal
					distSum += dist
					wheelOffsets[key] = math.clamp((targetClearance - dist) * 0.70, -0.54, 0.46)
				else
					wheelOffsets[key] = -0.48
				end
			end
		end

		if groundedCount == 0 then
			local cHit = workspace:Raycast(chassis.Position, Vector3.new(0, -5.8, 0), rayParams)
			if cHit and cHit.Normal.Y > 0.35 then
				groundedCount = 1
				normalSum = cHit.Normal
				distSum = (chassis.Position - cHit.Position).Magnitude + 0.25
			end
		end

		local targetNormal = (groundedCount > 0 and normalSum.Magnitude > 0.01) and normalSum.Unit or Vector3.new(0, 1, 0)
		smoothedGroundNormal = (smoothedGroundNormal + (targetNormal - smoothedGroundNormal) * math.min(1, safeDt * 15)).Unit

		-- =========================================================================
		-- 3. SINIRSIZ VITES + HER UST VITESTE %5 MAX DEVIR DUSUSU + GITTIKCE ZORLASAN VITES!
		-- =========================================================================
		local absSpeed = math.abs(fwdSpeedState)
		local nitroActive = false
		if usingNitro and wDown and nitro > 2 then
			nitroActive = true
			nitro = math.max(0, nitro - GameConfig.NITRO_DRAIN_PER_SEC * safeDt)
		else
			nitro = math.min(GameConfig.NITRO_MAX, nitro + (DriftController.Telemetry.isDrifting and GameConfig.NITRO_REGEN_DRIFT or GameConfig.NITRO_REGEN_IDLE) * safeDt)
		end

		DriftController.BlurState.surgeTimer = math.max(0, DriftController.BlurState.surgeTimer - safeDt)
		DriftController.BlurState.shieldTimer = math.max(0, DriftController.BlurState.shieldTimer - safeDt)
		local surgeActive = DriftController.BlurState.surgeTimer > 0

		local speedBoostMult = ((surgeActive and 1.32) or (nitroActive and 1.22) or 1.0)
		local effMaxRpmNow = getEffectiveMaxRPM(engSpec, currentGear)
		local effShiftRpmNow = effMaxRpmNow * 0.96

		-- Ic ice gecme / Cakisma Korumasi: Iki arac birbirine carpmaz; ic iceyken DEVİR KESİCİ devreye girer
		-- ve rastgele secilen (iki istemcide de eslesen!) aractan biri daha cok yavaslayip ayrilirlar!
		overlapCutActive = false
		overlapHeavySlow = false
		local myCarPos = chassis.Position
		local myKey = LocalPlayer.UserId
		local overlapEpoch = math.floor(workspace:GetServerTimeNow() / 1.8)

		local function checkOverlapFolder(folderName: string)
			local fld = workspace:FindFirstChild(folderName)
			if not fld then
				return
			end
			for _, m in ipairs(fld:GetChildren()) do
				if m:IsA("Model") and m ~= activeCar and m.PrimaryPart then
					local d = (m.PrimaryPart.Position - myCarPos).Magnitude
					if d < 11.8 then
						overlapCutActive = true
						local otherOwner = m:GetAttribute("OwnerUserId")
						local otherKey = (type(otherOwner) == "number") and otherOwner or hashStringKey(m.Name)
						local lo = math.min(myKey, otherKey)
						local hi = math.max(myKey, otherKey)
						local coin = ((lo * 73856093 + hi * 19349663 + overlapEpoch * 83492791) % 1000)
						local thisIsHeavy = if myKey == lo then (coin < 500) else (coin >= 500)
						if thisIsHeavy then
							overlapHeavySlow = true
						end
					end
				end
			end
		end
		checkOverlapFolder("ActiveCars")
		checkOverlapFolder("AIDriftRivals")
		checkOverlapFolder("ActiveRaceBots")

		shiftCooldown = math.max(0, shiftCooldown - safeDt)
		gearHoldTimer += safeDt
		shiftKickPulse = math.max(0, shiftKickPulse - safeDt * 5.8)
		flywheelDumpBoost = math.max(0, flywheelDumpBoost - safeDt * 2.8)

		local shiftLockTriggered = false

		-- Aktif Vites Gecis Zamanlayicisi
		if shiftState ~= "none" then
			shiftTimer -= safeDt
			if shiftTimer <= 0 then
				local wasUpshift = (shiftState == "upshift")
				currentGear = targetShiftGear
				shiftState = "none"
				gearHoldTimer = 0
				effMaxRpmNow = getEffectiveMaxRPM(engSpec, currentGear)
				effShiftRpmNow = effMaxRpmNow * 0.96
				if wasUpshift and inThrot > 0.4 then
					shiftKickPulse = (engSpec.shiftType == "PDK") and 0.92 or 0.78
				elseif not wasUpshift and absSpeed > 28 and math.abs(rawSteer) > 0.35 then
					shiftLockTriggered = true
				end
			end
		elseif not ecu.manualTransmission and shiftCooldown <= 0 and not DriftController.RaceCountdownFrozen then
			-- Sinirsiz Vites + Gittikce Zorlasan Otomatik Vites Atma!
			if sDown and not wDown and fwdSpeedState <= 1.5 then
				currentGear = -1
				gearHoldTimer = 0
			elseif wDown and currentGear <= 0 and fwdSpeedState >= -1.5 then
				currentGear = 1
				shiftCooldown = 0.35
				gearHoldTimer = 0
			elseif currentGear >= 1 then
				local gearMaxSpdNow = getGearTopSpeed(stats.topSpeed, currentGear) * speedBoostMult
				-- Drift atarken vites yukseltme artik kilitlenmez (0.80 ile akici power-shift!)
				local upshiftSpeedGate = driftActiveState and (gearMaxSpdNow * 0.80) or (gearMaxSpdNow * 0.90)
				local reqHold = driftActiveState and (0.52 + math.min(currentGear - 1, 14) * 0.14) or (0.72 + math.min(currentGear - 1, 14) * 0.20)
				if (not overlapCutActive) and gearHoldTimer >= reqHold and (absSpeed >= upshiftSpeedGate or rpmRaw >= effShiftRpmNow) and inThrot > 0.20 then
					beginGearShift(currentGear + 1)
				elseif currentGear > 1 and gearHoldTimer >= 0.45 then
					local prevGearMax = getGearTopSpeed(stats.topSpeed, currentGear - 1) * speedBoostMult
					if absSpeed < (prevGearMax * 0.64) and (not driftActiveState or absSpeed < prevGearMax * 0.50) then
						beginGearShift(currentGear - 1)
					end
				end
			end
		end

		-- =========================================================================
		-- 4. %5 MAX DEVIR DUSUSLU MOTOR DEVIRLENMESI + CAKISMA DEVIR KESICI!
		-- =========================================================================
		local curRatio = (currentGear >= 1) and getGearRatio(currentGear) or 3.10
		local gearTopSpeed = (currentGear >= 1) and (getGearTopSpeed(stats.topSpeed, currentGear) * speedBoostMult) or (stats.topSpeed * 0.28)
		local targetTopRpm = ecu.manualTransmission and effMaxRpmNow or effShiftRpmNow
		local driftSlipRpmBonus = (driftActiveState and inThrot > 0.25) and math.min(220, math.abs(math.deg(driftSlipRad)) * 5) or 0
		local wheelCoupledRpm = math.min(
			effMaxRpmNow,
			engSpec.idleRPM + (absSpeed / math.max(10, gearTopSpeed)) * (targetTopRpm - engSpec.idleRPM) + driftSlipRpmBonus
		)

		local gThrot = inThrot
		if currentGear == -1 and not ecu.manualTransmission then
			gThrot = inBrake
		end
		if isBurnout or (DriftController.RaceCountdownFrozen and wDown) then
			gThrot = 1.0
		end
		if shiftState == "upshift" then
			gThrot = 0.05
		elseif shiftState == "downshift" then
			gThrot = 0.92
		end

		-- Cakisma (ic ice) aninda gercek DEVİR KESİCİ patlamasi!
		if overlapCutActive then
			revLimiting = true
			local pulse = (math.sin(os.clock() * 46) > 0)
			gThrot = pulse and 0.04 or 0.35
			if (os.clock() - lastOverlapPopClock) > 0.22 then
				lastOverlapPopClock = os.clock()
				triggerSubtleExhaustBurble(activeCar, false)
			end
		else
			revLimiting = false
			if ecu.manualTransmission and rpmRaw >= (effMaxRpmNow - 40) and shiftState == "none" then
				gThrot = math.min(gThrot, 0.55)
			end
		end

		local launchSlip = (currentGear == 1 and absSpeed < 16 and gThrot > 0.3) and math.clamp(1 - absSpeed / 16, 0, 0.38) or 0
		if shiftState ~= "none" or playerClutchHeld or isBurnout or DriftController.RaceCountdownFrozen then
			clutchValue = 1.0
		else
			clutchValue = launchSlip
		end

		if wasClutchHeld and not playerClutchHeld and rpmRaw > (wheelCoupledRpm + 700) then
			local rpmDiff = rpmRaw - wheelCoupledRpm
			flywheelDumpBoost = math.clamp(rpmDiff / 2600, 0.35, 1.35)
		end
		wasClutchHeld = playerClutchHeld

		local freeRevUp = 4800 * gThrot * safeDt
		local freeRevDown = (1800 + ((rpmRaw - engSpec.idleRPM) / math.max(1000, engSpec.redline - engSpec.idleRPM)) * 2600) * (1 - gThrot) * safeDt
		local freeWheelRpm = math.clamp(rpmRaw + freeRevUp - freeRevDown, engSpec.idleRPM, effMaxRpmNow)

		if shiftState == "upshift" then
			local nextTop = getGearTopSpeed(stats.topSpeed, targetShiftGear) * speedBoostMult
			local nextMaxRpm = getEffectiveMaxRPM(engSpec, targetShiftGear)
			local nextWheelRpm = engSpec.idleRPM + (absSpeed / math.max(10, nextTop)) * (nextMaxRpm - engSpec.idleRPM)
			rpmRaw += (nextWheelRpm - rpmRaw) * math.min(1, safeDt * 18)
		elseif shiftState == "downshift" then
			local prevTop = getGearTopSpeed(stats.topSpeed, math.max(1, targetShiftGear)) * speedBoostMult
			local prevMaxRpm = getEffectiveMaxRPM(engSpec, math.max(1, targetShiftGear))
			local targetMatchRpm = math.min(prevMaxRpm - 140, engSpec.idleRPM + (absSpeed / math.max(10, prevTop)) * (prevMaxRpm - engSpec.idleRPM) + 260)
			rpmRaw += (targetMatchRpm - rpmRaw) * math.min(1, safeDt * 22)
		else
			local blendedTargetRpm = wheelCoupledRpm * (1 - clutchValue) + math.max(freeWheelRpm, wheelCoupledRpm * 0.94) * clutchValue
			if overlapCutActive then
				local cutJitter = (math.sin(os.clock() * 48) > 0) and -380 or 210
				blendedTargetRpm = math.clamp(blendedTargetRpm + cutJitter, engSpec.idleRPM, effMaxRpmNow)
			end
			rpmRaw += (blendedTargetRpm - rpmRaw) * math.min(1, safeDt * 14)
		end
		rpmRaw = math.clamp(rpmRaw, engSpec.idleRPM, effMaxRpmNow)

		-- A-Chassis 1.7 Detomiks Dyno Tork & Beygir Hesabi!
		local xRpm = rpmRaw / 1000
		local nIdleLoss = acCurve(engSpec.idleRPM / 1000, engSpec.idleTorque, engSpec.peakTorqueRPM / 1000, engSpec.peakTorque, engSpec.peakTorque, 0.30, xRpm)
		local nRedLoss = acCurve(engSpec.peakTorqueRPM / 1000, engSpec.peakTorque, engSpec.redline / 1000, engSpec.redlineTorque, engSpec.peakTorque, 1 / 0.34, xRpm)
		local vvlGain = (engSpec.vvlTorque > 0)
			and (engSpec.vvlTorque - acCurve(engSpec.vvlRPM / 1000, 0, (engSpec.vvlRPM + 1100) / 1000, engSpec.vvlTorque, engSpec.vvlTorque, 0.14, xRpm))
			or 0
		local naTorque = math.max(engSpec.idleTorque * 0.8, engSpec.peakTorque - nIdleLoss - nRedLoss + vvlGain)

		-- Gercek Twin-Turbo / Tek-Turbo Basinc Doldurma (Spool Lag & Surge)
		local turboTorque = 0
		if engSpec.turboCount > 0 then
			local spoolCurve = math.clamp((rpmRaw - (engSpec.idleRPM + 700)) / math.max(1200, engSpec.peakTorqueRPM - engSpec.idleRPM), 0, 1.12)
			local boostGoal = (gThrot ^ 1.8) * engSpec.maxBoostBar * spoolCurve + (nitroActive and 0.25 or 0)
			if boostGoal > turboBoostBar then
				local spoolRate = (engSpec.turboCount == 1) and 2.6 or 3.8 -- Tek buyuk turbo (930) daha gec ama daha sert dolar!
				turboBoostBar += (boostGoal - turboBoostBar) * math.min(1, safeDt * spoolRate)
			else
				turboBoostBar += (boostGoal - turboBoostBar) * math.min(1, safeDt * 6.5)
			end
			turboBoostBar = math.clamp(turboBoostBar, -0.35, engSpec.maxBoostBar + 0.25)
			turboTorque = math.max(0, turboBoostBar) * (engSpec.peakTorque * 0.34)
		else
			-- Atmosferik vakum gostergesi
			local vacGoal = -0.42 + gThrot * 0.42
			turboBoostBar += (vacGoal - turboBoostBar) * math.min(1, safeDt * 8.0)
		end
		prevTurboBoost = turboBoostBar

		local totalEngineTorque = naTorque + turboTorque
		local currentHP = (totalEngineTorque * xRpm) / 5.252
		local normTorqueFactor = totalEngineTorque / math.max(180, engSpec.peakTorque)

		-- =========================================================================
		-- 5. SINIRSIZ VITES HIZLANMA (GITTIKCE ZORLASAN) + GUCLU FREN & CAKISMA YAVASLATMASI
		-- =========================================================================
		local gearHardnessMult = 1 / (1 + math.max(0, currentGear - 1) * 0.25)
		local ratioThrustMult = (0.42 + (curRatio / 2.68) * 0.44) * gearHardnessMult
		local shiftCutMult = (shiftState ~= "none") and 0.08 or (1.0 + shiftKickPulse * 0.26 + flywheelDumpBoost * 0.22)
		-- Drift atarken yan surtunmeden dolayi ivmelenme bir tik zorlasir (%12..%28)!
		local driftDragRatio = math.clamp(math.abs(driftSlipRad) / math.rad(38), 0, 1)
		local driftAccelMult = driftActiveState and (1 - driftDragRatio * 0.28) or 1.0
		local driveAccel = stats.accel
			* normTorqueFactor
			* ratioThrustMult
			* shiftCutMult
			* driftAccelMult
			* ((surgeActive and 1.48) or (nitroActive and 1.38) or 1.0)

		local maxSpd = stats.topSpeed * speedBoostMult
		-- Her aracin modeline ve fiyatina gore GERCEKCI, KADEMELI fren sistemi!
		-- Ucuz/klasik modeller (356: 38, 944: 42) daha uzun mesafede ve yumusak durur; PCCB/hiper modeller (GT3 RS: 96, 918: 99) keskin tutar!
		local brakeRating = math.clamp(stats.braking or 55, 32, 100)
		local brakeCommand = (currentGear == -1 and not ecu.manualTransmission) and inThrot or inBrake
		local wantsBraking = (sDown and not wDown and currentGear >= 1) or (currentGear == -1 and fwdSpeedState > 0.5)
		local pedalTarget = wantsBraking and math.max(0.45, brakeCommand) or 0
		local rampRate = wantsBraking and (3.2 + (brakeRating / 100) * 3.6) or 9.5
		brakePressure += (pedalTarget - brakePressure) * math.min(1, safeDt * rampRate)
		brakePressure = math.clamp(brakePressure, 0, 1)

		local highSpeedFade = (brakeRating < 62 and absSpeed > 95) and math.clamp(1 - ((absSpeed - 95) / 260) * (1 - brakeRating / 72), 0.68, 1.0) or 1.0
		local absPulse = (brakePressure > 0.85 and absSpeed > 24) and (0.94 + math.sin(os.clock() * 44) * 0.06) or 1.0
		local aeroBrakeAssist = (absSpeed / 160) * 18
		local realBrakeDecel = (38 + brakeRating * 0.92 + aeroBrakeAssist) * highSpeedFade * absPulse * math.max(0.32, brakePressure)

		local brakeToDrift = (sDown and not wDown and brakeHoldTimer < 0.24 and currentGear >= 1 and math.abs(rawSteer) > 0.36 and fwdSpeedState > 38)

		local wheelSpinRatio = 0
		if isBurnout then
			wheelSpinRatio = 1.4
		elseif gThrot > 0.55 and shiftState == "none" then
			local rawSpin = (curRatio / 2.68) * normTorqueFactor * (0.38 + flywheelDumpBoost * 0.9) - (absSpeed / math.max(40, maxSpd)) * 0.45
			if driftActiveState then
				rawSpin += 0.45
			end
			wheelSpinRatio = math.clamp(rawSpin, 0, 1.25)
		end

		if DriftController.RaceCountdownFrozen then
			fwdSpeedState = 0
		elseif isBurnout then
			fwdSpeedState *= math.max(0, 1 - 3.6 * safeDt)
		elseif currentGear == -1 then
			if fwdSpeedState > 0.5 then
				fwdSpeedState = math.max(0, fwdSpeedState - realBrakeDecel * 1.04 * safeDt)
			else
				local revThrot = ecu.manualTransmission and inThrot or inBrake
				local revStopBrake = ecu.manualTransmission and inBrake or inThrot
				if revStopBrake > 0.05 and fwdSpeedState < -0.5 then
					fwdSpeedState = math.min(0, fwdSpeedState + realBrakeDecel * revStopBrake * safeDt)
				elseif revThrot > 0.05 then
					fwdSpeedState = math.max(-52, fwdSpeedState - (stats.accel * 0.68 + 16) * revThrot * safeDt)
				else
					fwdSpeedState *= math.max(0, 1 - 0.65 * safeDt)
				end
			end
		else
			-- ILERI VITESLER (1 .. SINIRSIZ! Araba hizlanabildigi kadar hizlanir!)
			if fwdSpeedState < -0.5 and (gThrot > 0.05 or brakeCommand > 0.05) then
				fwdSpeedState = math.min(0, fwdSpeedState + realBrakeDecel * safeDt)
			elseif sDown and not wDown then
				if brakeToDrift then
					fwdSpeedState = math.max(24, fwdSpeedState - realBrakeDecel * 0.46 * safeDt)
				else
					fwdSpeedState = math.max(0, fwdSpeedState - realBrakeDecel * safeDt)
				end
			else
				if gThrot > 0.06 and not playerClutchHeld then
					-- Yapay maxSpd tavani KALDIRILDI; drift atarken de vitesin ust sinirina kadar hizlanip vites yukseltir!
					local driftCap = gearTopSpeed
					if fwdSpeedState < driftCap then
						-- Cok yuksek hizlarda giderek artan gercekci hava direnci (aero drag)
						local gentleAero = 1 / (1 + (absSpeed / math.max(140, maxSpd * 1.15)) ^ 1.8)
						fwdSpeedState = math.min(driftCap, fwdSpeedState + driveAccel * math.max(0.18, gentleAero) * gThrot * safeDt)
					else
						fwdSpeedState += (driftCap - fwdSpeedState) * math.min(1, safeDt * 2.2)
					end
				end

				if gThrot <= 0.06 then
					-- Gaz birakildiginda araba aniden durmaz; gercekci ve akici sekilde uzun suzulur!
					local engineBraking = (0.075 + (curRatio / 2.68) * 0.085) * (1 - clutchValue)
					local driftScrub = driftActiveState and (0.09 * driftDragRatio) or 0
					fwdSpeedState *= math.max(0, 1 - (engineBraking + driftScrub) * safeDt)
				end
			end
		end

		-- Ic ice gecme durumunda rastgele secilen aractan biri COK DAHA FAZLA yavaslar -> hemen ayrilirlar!
		if overlapCutActive then
			local slowRate = overlapHeavySlow and 5.2 or 1.4
			fwdSpeedState *= math.max(0, 1 - slowRate * safeDt)
		end

		if handbrake and fwdSpeedState > 10 then
			-- Space El Freni: Drift baslatir ve gaz kesikken arka tekerleri kademeli yavaslatir
			local hbDecel = (gThrot > 0.25) and (stats.accel * 0.35) or (realBrakeDecel * 0.62)
			fwdSpeedState = math.max(0, fwdSpeedState - hbDecel * safeDt)
		end

		-- =========================================================================
		-- 6. A-CHASSIS AGIRLIK TRANSFERI (G-FORCES) + ARACA OZEL FORMULA DRIFT FIZIGI
		-- =========================================================================
		local rawLongAccel = (fwdSpeedState - prevFwdSpeed) / math.max(0.008, safeDt)
		prevFwdSpeed = fwdSpeedState
		longGSmooth += (math.clamp(rawLongAccel / 68, -1.4, 1.4) - longGSmooth) * math.min(1, safeDt * 10)

		-- Trail-Braking On Aks Tutus Artisi: Fren yaparken on tekerlere binen yuk donus keskinligini artirir!
		local frontWeightBite = 1.0 + math.clamp(-longGSmooth * 0.22, -0.08, 0.26)

		local carSlip = math.clamp((stats.driftSlip or 0.58) * (ecu.driftSlip / 0.60), 0.26, 0.94)
		local powerOversteer = (flywheelDumpBoost > 0.32 or (wheelSpinRatio > 0.52 and carSlip >= 0.62)) and math.abs(rawSteer) > 0.32
		local autoDriftSpeedRatio = 0.85 - carSlip * 0.32
		if math.abs(rawSteer) > 0.62 and fwdSpeedState > (maxSpd * autoDriftSpeedRatio) then
			hardSteerTimer += safeDt
		else
			hardSteerTimer = math.max(0, hardSteerTimer - safeDt * 3.0)
		end

		local autoSlipTrigger = (carSlip >= 0.54) and (hardSteerTimer > (0.48 - carSlip * 0.32))
		local wantsDriftStart = (not DriftController.RaceCountdownFrozen)
			and (fwdSpeedState > 22)
			and (math.abs(steer) > 0.20)
			and (
				handbrake
				or brakeToDrift
				or shiftLockTriggered
				or powerOversteer
				or autoSlipTrigger
			)

		if isBurnout then
			driftActiveState = false
			local donutSpin = (math.abs(steer) > 0.1 and steer or 1) * 1.9 * safeDt
			bodyYaw = wrapAngle(bodyYaw + donutSpin)
			travelYaw = bodyYaw
			driftSlipRad = 0
			driftSlipVel = 0
		elseif fwdSpeedState >= 18 then
			-- Gercekci maksimum aci (34°..44° — asiri yengec yurumesi yok!)
			local maxAngleRad = math.rad(math.clamp(28 + carSlip * 18, 34, 44))
			local speedNorm = math.clamp((fwdSpeedState - 16) / 56, 0, 1)
			local absSteer = math.abs(steer)
			-- Hafif dokunuslarla AZ AZ yanlayabilmek icin yumusak ustel direksiyon egrisi!
			local steerCurve = math.sign(steer) * (absSteer ^ 1.35)

			-- Kucuk acili gaz/direksiyon driftleri de dogal olarak tetiklenir (micro-drift destegi)
			local gentlePowerSlide = (absSteer > 0.22 and gThrot > 0.35 and fwdSpeedState > 26)
			if wantsDriftStart or gentlePowerSlide then
				if not driftActiveState then
					driftActiveState = true
					driftSide = (steer >= 0) and 1 or -1
					straightExitTimer = 0
				end
			end

			local targetSlipRad = 0
			if handbrake then
				local hbDir = (absSteer > 0.08) and math.sign(steer) or ((driftSide ~= 0) and driftSide or 1)
				local hbAmt = math.max(0.52, absSteer)
				targetSlipRad = hbDir * maxAngleRad * math.min(0.95, 0.58 + hbAmt * 0.38) * math.clamp(speedNorm + 0.35, 0.4, 1)
			elseif driftActiveState then
				-- Gaz + direksiyona orantili aci: hafif dokunusta 5°..14°, tam turda 24°..34°!
				local throttleDrive = math.clamp(0.28 + gThrot * 0.72, 0.28, 1.0)
				local driftScale = 0.78 * (0.78 + carSlip * 0.28)
				targetSlipRad = steerCurve * maxAngleRad * driftScale * throttleDrive * math.clamp(speedNorm + 0.25, 0.35, 1.0)
				if absSteer > 0.14 and math.abs(targetSlipRad) > math.rad(4) then
					driftSide = (steer >= 0) and 1 or -1
				end
			else
				-- Normal duz/hafif virajda ufak arka esneme (2°..6°)
				targetSlipRad = steerCurve * math.rad(6.5) * speedNorm
			end

			-- Yay-Sonumleyici (Underdamped Spring-Damper) Arka Aks Dinamigi:
			-- Birakinca veya ters yone kirinca arka takim dogal ataletle 0°'i gecip TERS ACIYA GERI TEPER (~%22-28 recoil)!
			local isCounterFlick = (driftSlipRad * steer < -0.02) and (math.abs(driftSlipRad) > math.rad(5))
			local isReleasing = (absSteer < 0.10 and not handbrake) or (gThrot < 0.12 and math.abs(driftSlipRad) > math.rad(8) and not handbrake)
			local springK = 15.0
			local dampC = 5.4 -- Kontrollu tutus (zeta ~0.70) — istedigin kucuk aciyi rahat tut!
			if isCounterFlick then
				springK = 36.0
				dampC = 4.3 -- Keskin gecis ve gercekci ters aciya savrulma (zeta ~0.36)
			elseif isReleasing then
				springK = 28.0
				dampC = 4.5 -- Gaz/direksiyon birakinca dogal ters aci geri tepmesi (zeta ~0.42 -> ~%23 recoil!)
			elseif handbrake then
				springK = 19.0
				dampC = 5.2
			end

			local slipAccel = (targetSlipRad - driftSlipRad) * springK - driftSlipVel * dampC
			driftSlipVel = math.clamp(driftSlipVel + slipAccel * safeDt, -math.rad(195), math.rad(195))
			driftSlipRad += driftSlipVel * safeDt

			-- Maksimum fiziksel aci limiti ve duvar sekmesi engelleme
			if driftSlipRad > maxAngleRad then
				driftSlipRad = maxAngleRad
				if driftSlipVel > 0 then driftSlipVel = -driftSlipVel * 0.18 end
			elseif driftSlipRad < -maxAngleRad then
				driftSlipRad = -maxAngleRad
				if driftSlipVel < 0 then driftSlipVel = -driftSlipVel * 0.18 end
			end

			-- Drift tamamen sonumlenince temiz kapat (geri tepme bitince)
			if driftActiveState and not handbrake and absSteer < 0.08 and math.abs(driftSlipRad) < math.rad(2.4) and math.abs(driftSlipVel) < math.rad(14) then
				straightExitTimer += safeDt
				if straightExitTimer > 0.18 then
					driftActiveState = false
					driftSlipRad = 0
					driftSlipVel = 0
				end
			else
				straightExitTimer = 0
			end

			if driftActiveState then
				local driftTurnInput = steer * 0.58 + (driftSlipRad / math.max(0.25, maxAngleRad)) * 0.28
				local speedTurnScale = math.clamp(fwdSpeedState / 46, 0.38, 0.96)
				local turnDelta = driftTurnInput * stats.turnRate * 0.68 * speedTurnScale * frontWeightBite * safeDt
				travelYaw = wrapAngle(travelYaw + turnDelta)
				latGSmooth += (math.clamp(driftTurnInput * (absSpeed / 76), -1.4, 1.4) - latGSmooth) * math.min(1, safeDt * 6.5)
			else
				local gripTurnScale = math.clamp(fwdSpeedState / 36, 0.28, 0.94)
				local turnDelta = steer * stats.turnRate * 0.70 * gripTurnScale * frontWeightBite * safeDt
				travelYaw = wrapAngle(travelYaw + turnDelta)
				latGSmooth += (math.clamp(steer * (absSpeed / 72), -1.2, 1.2) - latGSmooth) * math.min(1, safeDt * 7.0)
			end

			bodyYaw = wrapAngle(travelYaw + driftSlipRad)
		else
			driftActiveState = false
			driftSlipVel *= math.max(0, 1 - 12 * safeDt)
			driftSlipRad += (0 - driftSlipRad) * math.min(1, safeDt * 11)
			latGSmooth += (0 - latGSmooth) * math.min(1, safeDt * 8)
			if math.abs(fwdSpeedState) > 0.8 then
				local revSign = (fwdSpeedState < 0) and -1 or 1
				local lowScale = math.clamp(math.abs(fwdSpeedState) / 16, 0.24, 0.94)
				travelYaw = wrapAngle(travelYaw + steer * stats.turnRate * 0.84 * lowScale * revSign * safeDt)
			end
			bodyYaw = wrapAngle(travelYaw + driftSlipRad)
		end

		-- =========================================================================
		-- 7. YOL MIKNATISI (HAZIR ROBLOX HARITALARINDA NAZIK DESTEK, OZEL PISTLERDE TAM DESTEK)
		-- =========================================================================
		local activeMapDef = RoadNetwork.getActiveMapDef()
		local isPremadeMap = (activeMapDef and (activeMapDef :: any).isPremade == true)
		local effMagnet = isPremadeMap and (ecu.roadMagnet * 0.22) or ecu.roadMagnet

		local flatTravelDir = Vector3.new(-math.sin(travelYaw), 0, -math.cos(travelYaw))
		local guide = RoadNetwork.getMagnetGuidance(chassis.Position, flatTravelDir)
		local lateralMagnetVec = Vector3.zero
		local magnetLocked = false

		if guide.onRoad and effMagnet > 0.02 and fwdSpeedState > 16 and not isBurnout then
			local roadTanFlat = Vector3.new(guide.tangent.X, 0, guide.tangent.Z)
			if roadTanFlat.Magnitude > 0.1 then
				local roadYaw = math.atan2(-roadTanFlat.X, -roadTanFlat.Z)
				local yawDiff = wrapAngle(roadYaw - travelYaw)

				if math.abs(yawDiff) < math.rad(75) then
					magnetLocked = true
					local edgeFactor = math.clamp((guide.edgeRatio - 0.32) / 0.68, 0, 1.15)
					local driftBoost = driftActiveState and 1.12 or 0.52
					local curveFollow = yawDiff * (0.92 + edgeFactor * 1.85) * effMagnet * driftBoost * safeDt
					if math.abs(rawSteer) > 0.5 and (rawSteer * yawDiff < -0.05) and guide.edgeRatio < 0.76 then
						curveFollow *= 0.28
					end
					travelYaw = wrapAngle(travelYaw + math.clamp(curveFollow, -2.1 * safeDt, 2.1 * safeDt))
					bodyYaw = wrapAngle(travelYaw + driftSlipRad)
					flatTravelDir = Vector3.new(-math.sin(travelYaw), 0, -math.cos(travelYaw))

					if not isPremadeMap and guide.edgeRatio > 0.52 then
						local pullStrength = math.clamp((guide.edgeRatio - 0.52) / 0.52, 0, 1.2)
							* effMagnet
							* math.clamp(fwdSpeedState * 0.38, 10, 48)
						local flatInward = Vector3.new(guide.inwardDir.X, 0, guide.inwardDir.Z)
						if flatInward.Magnitude > 0.05 then
							lateralMagnetVec = flatInward.Unit * pullStrength
						end
					end

					if not isPremadeMap and guide.edgeRatio >= 0.94 then
						local outwardYaw = yawDiff
						if (guide.signedLateral > 0 and outwardYaw > 0) or (guide.signedLateral < 0 and outwardYaw < 0) then
							travelYaw = wrapAngle(travelYaw + outwardYaw * math.min(1, safeDt * 13))
							bodyYaw = wrapAngle(travelYaw + driftSlipRad)
							flatTravelDir = Vector3.new(-math.sin(travelYaw), 0, -math.cos(travelYaw))
						end
					end
				end
			end
		end
		DriftController.Telemetry.magnetLocked = magnetLocked

		-- =========================================================================
		-- 8. CARPMA EFEKTI + HIZ SIFIRLAMA + ETKI-TEPKI KUVVETI (NEWTON 3. YASA)
		-- =========================================================================
		crashCooldown = math.max(0, crashCooldown - safeDt)
		crashShakeTimer = math.max(0, crashShakeTimer - safeDt)
		if crashRecoilTimer > 0 then
			crashRecoilTimer = math.max(0, crashRecoilTimer - safeDt)
			crashRecoilVel *= math.max(0, 1 - 6.8 * safeDt)
		else
			crashRecoilVel = Vector3.zero
		end

		local carHalfLen = ((activeCarDef and activeCarDef.size.Z) or 15.6) * 0.5
		if crashCooldown <= 0 and math.abs(fwdSpeedState) > 14 then
			local dwCrash = workspace:FindFirstChild("DriftWorld")
			local trackCrash = dwCrash and dwCrash:FindFirstChild("PremadeTrackModel", true)
			if trackCrash then
				local crp = RaycastParams.new()
				crp.FilterType = Enum.RaycastFilterType.Include
				crp.FilterDescendantsInstances = { trackCrash }
				local probeDir = (fwdSpeedState >= 0) and chassis.CFrame.LookVector or -chassis.CFrame.LookVector
				local probeFlat = Vector3.new(probeDir.X, 0, probeDir.Z)
				if probeFlat.Magnitude > 0.05 then
					probeFlat = probeFlat.Unit
					local probeRight = chassis.CFrame.RightVector
					local hitWall: RaycastResult? = nil
					for _, latOff in ipairs({ 0, -2.4, 2.4 }) do
						local orig = chassis.Position + Vector3.new(0, 0.85, 0) + probeRight * latOff
						local r = workspace:Raycast(orig, probeFlat * (carHalfLen + 1.35), crp)
						if r and r.Instance and r.Instance.CanCollide and r.Normal.Y < 0.58 then
							if not hitWall or r.Distance < hitWall.Distance then
								hitWall = r
							end
						end
					end
					if hitWall then
						local impactSpd = math.abs(fwdSpeedState)
						-- 1) HIZI ANINDA SIFIRLA!
						fwdSpeedState = 0
						-- 2) ETKI-TEPKI KUVVETI (Duvar normali yonunde ters sicrama!)
						local nFlat = Vector3.new(hitWall.Normal.X, 0, hitWall.Normal.Z)
						nFlat = (nFlat.Magnitude > 0.05) and nFlat.Unit or (-probeFlat)
						local bounceMag = math.clamp(impactSpd * 0.36, 9, 34)
						crashRecoilVel = nFlat * bounceMag
						crashRecoilTimer = 0.30
						crashCooldown = 0.38
						crashShakeTimer = math.clamp(impactSpd / 110, 0.16, 0.42)
						driftSlipVel = 0
						driftSlipRad *= 0.25
						if comboScore > 120 and DriftController.BlurState.shieldTimer <= 0 then
							commitCombo(true)
						end
						-- 3) CARPMA EFEKTI (Kivilcim patlamasi + sok halkasi + tok carpma sesi!)
						pcall(function()
							local fx = Instance.new("Part")
							fx.Name = "CrashSparkBurst"
							fx.Size = Vector3.new(0.4, 0.4, 0.4)
							fx.Position = hitWall.Position + hitWall.Normal * 0.35
							fx.Anchored = true
							fx.CanCollide = false
							fx.Transparency = 1
							fx.Parent = workspace

							local sparks = Instance.new("ParticleEmitter")
							sparks.Color = ColorSequence.new(Color3.fromRGB(255, 224, 96), Color3.fromRGB(255, 78, 22))
							sparks.LightEmission = 1
							sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
							sparks.Lifetime = NumberRange.new(0.22, 0.48)
							sparks.Speed = NumberRange.new(18, 46)
							sparks.SpreadAngle = Vector2.new(85, 85)
							sparks.Acceleration = Vector3.new(0, -68, 0)
							sparks.EmissionDirection = Enum.NormalId.Top
							sparks.Rate = 0
							sparks.Parent = fx
							sparks:Emit(math.clamp(math.floor(impactSpd * 0.35), 14, 38))

							if not DriftController.SoundMuted then
								local snd = Instance.new("Sound")
								snd.SoundId = "rbxassetid://9114223166"
								snd.Volume = math.clamp(impactSpd / 160, 0.22, 0.55)
								snd.PlaybackSpeed = 0.85 + math.random() * 0.22
								snd.Parent = fx
								snd:Play()
							end
							spawnBlurPulseRing(CFrame.new(hitWall.Position + hitWall.Normal * 0.25), Color3.fromRGB(255, 162, 42), math.clamp(impactSpd * 0.14, 7, 16))
							game:GetService("Debris"):AddItem(fx, 0.9)
						end)
					end
				end
			end
		end

		local actualVel = chassis.AssemblyLinearVelocity
		local actualFlatSpeed = Vector3.new(actualVel.X, 0, actualVel.Z).Magnitude
		if DriftController.BlurState.shieldTimer <= 0 and (lastSpeed - actualFlatSpeed) > (GameConfig.WALL_HIT_IMPULSE * 1.8) and comboScore > 200 and not guide.onRoad then
			commitCombo(true)
			fwdSpeedState = 0
		end
		lastSpeed = math.abs(fwdSpeedState)

		-- =========================================================================
		-- 9. 3D ZEMIN UYUMLU HIZ + GERCEKCI PORSCHE SQUAT / DIVE / VITES DARBESI
		-- =========================================================================
		local desiredHorizontal = flatTravelDir * fwdSpeedState + lateralMagnetVec + crashRecoilVel
		local linVel = chassis:FindFirstChild("DriftVelocity") :: LinearVelocity?
		local bodyAlign = chassis:FindFirstChild("BodyAlign") :: AlignOrientation?

		if linVel then
			if groundedCount > 0 then
				airborneVelY = 0
				local avgDist = distSum / groundedCount
				local slopeVel = desiredHorizontal - smoothedGroundNormal * desiredHorizontal:Dot(smoothedGroundNormal)
				if slopeVel.Magnitude > 1e-3 and desiredHorizontal.Magnitude > 1e-3 then
					slopeVel = slopeVel.Unit * desiredHorizontal.Magnitude
				end
				local heightErr = targetClearance - avgDist
				local magnetDownStick = (heightErr < 0) and (-3.2 - math.abs(fwdSpeedState) * 0.055 * (0.4 + ecu.roadMagnet)) or 0
				local normalVel = math.clamp(heightErr * 21 * ecu.suspStiffness + magnetDownStick, -36, 26)

				linVel.MaxForce = 520000
				linVel.VectorVelocity = slopeVel + smoothedGroundNormal * normalVel
			else
				airborneVelY = math.max(-120, airborneVelY - 94 * safeDt)
				linVel.MaxForce = 280000
				linVel.VectorVelocity = Vector3.new(desiredHorizontal.X, airborneVelY, desiredHorizontal.Z)
			end
		end

		if bodyAlign then
			local rawBodyFwd = Vector3.new(-math.sin(bodyYaw), 0, -math.cos(bodyYaw))
			local up = smoothedGroundNormal
			local right = rawBodyFwd:Cross(up)
			right = (right.Magnitude < 1e-4) and Vector3.new(1, 0, 0) or right.Unit
			local alignedFwd = up:Cross(right).Unit
			local surfaceCF = CFrame.fromMatrix(Vector3.zero, right, up, -alignedFwd)

			-- A-Chassis G-Force Govde Transferi: Gazda arkaya oturma (squat), frende burnun dalmasi (dive), vites gecisinde sarsinti!
			local shiftPitchKick = (shiftState == "upshift" and -0.022) or (shiftKickPulse * 0.032)
			local pitchTilt = math.clamp(longGSmooth * 0.026 + shiftPitchKick, -0.055, 0.055)
			local rollTilt = math.clamp(-latGSmooth * 0.048, -0.082, 0.082)
			bodyAlign.CFrame = surfaceCF * CFrame.Angles(pitchTilt, 0, rollTilt)
		end

		-- Cok nadir ve kisik yuksek devir gaz kesme egzoz homurtusu
		popCooldown = math.max(0, popCooldown - safeDt)
		local isHighRev = (gThrot > 0.7 and rpmRaw > (engSpec.redline - 650))
		if wasHighRevThrottle and gThrot <= 0.1 and popCooldown <= 0 then
			popCooldown = 12.0
			if math.random() < 0.30 then
				triggerSubtleExhaustBurble(activeCar, true)
			end
		end
		if isHighRev then
			wasHighRevThrottle = true
		elseif gThrot <= 0.1 then
			wasHighRevThrottle = false
		end

		-- =========================================================================
		-- 9. BLUR POWER-UP TOPLAMA + 3D ARKA TAMPON BLUR HOLOGRAMI + KALKAN KUBBESI
		-- =========================================================================
		-- Harita degistiginde BlurPowerupPickups klasorunu tek sefer onbellekle ve eski referanslari temizle!
		local activeMapNow = tostring(workspace:GetAttribute("ActiveMapId") or "")
		if activeMapNow ~= cachedBpMapId or not cachedBpFolder or not cachedBpFolder.Parent then
			cachedBpMapId = activeMapNow
			local dw = workspace:FindFirstChild("DriftWorld")
			cachedBpFolder = dw and dw:FindFirstChild("BlurPowerupPickups", true) or nil
			table.clear(pickupCooldowns)
		end
		local bpFolder = cachedBpFolder
		if bpFolder then
			local nowClk = os.clock()
			for _, pad in ipairs(bpFolder:GetChildren()) do
				if pad:IsA("BasePart") then
					local cdUntil = pickupCooldowns[pad] or 0
					if nowClk >= cdUntil then
						if pad.Transparency > 0.5 then
							pad.Transparency = 0.08
						end
						if (pad.Position - chassis.Position).Magnitude <= 14.5 then
							local pKind = tostring(pad:GetAttribute("BlurKind") or "SURGE")
							pickupCooldowns[pad] = nowClk + 7.5
							pad.Transparency = 0.88
							if #DriftController.BlurState.slots < 3 then
								table.insert(DriftController.BlurState.slots, pKind)
							else
								DriftController.BlurState.slots[3] = pKind
							end
							spawnBlurPulseRing(CFrame.new(pad.Position), BLUR_COLORS[pKind] or Color3.fromRGB(0, 238, 255), 11)
							if not DriftController.SoundMuted then
								local gs = chassis:FindFirstChild("GearShiftSound") :: Sound?
								if gs then
									gs.Volume = 0.25
									gs.PlaybackSpeed = 1.48
									gs.TimePosition = 0
									gs:Play()
								end
							end
						end
					end
				end
			end
		end

		-- BLUR 3D Holografik Arka Tampon Gostergesi ( Tipki BLUR oyunundaki gibi arabanin arkasinda suzulen 3 neon guc kutusu!)
		if not blurRearHoloPart or not blurRearHoloPart.Parent then
			local hp = Instance.new("Part")
			hp.Name = "BlurRearHologram"
			hp.Size = Vector3.new(4.8, 1.15, 0.08)
			hp.Anchored = true
			hp.CanCollide = false
			hp.CastShadow = false
			hp.Transparency = 1
			hp.Parent = workspace

			local sg = Instance.new("SurfaceGui")
			sg.Name = "HoloGui"
			sg.Face = Enum.NormalId.Back
			sg.AlwaysOnTop = false
			sg.LightInfluence = 0
			sg.CanvasSize = Vector2.new(320, 76)
			sg.Parent = hp

			for sIdx = 1, 3 do
				local slotF = Instance.new("Frame")
				slotF.Name = "Slot_" .. tostring(sIdx)
				slotF.Size = UDim2.fromOffset(84, 58)
				slotF.Position = UDim2.fromOffset(18 + (sIdx - 1) * 98, 9)
				slotF.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
				slotF.BackgroundTransparency = 0.22
				slotF.Parent = sg
				Instance.new("UICorner", slotF).CornerRadius = UDim.new(0, 12)
				local st = Instance.new("UIStroke", slotF)
				st.Name = "HoloStroke"
				st.Thickness = 2.5
				st.Color = Color3.fromRGB(56, 84, 120)

				local ic = Instance.new("TextLabel")
				ic.Name = "Icon"
				ic.Size = UDim2.fromScale(1, 1)
				ic.BackgroundTransparency = 1
				ic.Text = ""
				ic.TextColor3 = Color3.new(1, 1, 1)
				ic.Font = Enum.Font.GothamBlack
				ic.TextSize = 28
				ic.Parent = slotF
			end
			blurRearHoloPart = hp
		end
		if blurRearHoloPart then
			local rearZ = (activeCarDef.size.Z or 15.6) * 0.5 + 1.35
			blurRearHoloPart.CFrame = chassis.CFrame * CFrame.new(0, 1.35, rearZ) * CFrame.Angles(math.rad(-14), 0, 0)
			local sg = blurRearHoloPart:FindFirstChild("HoloGui") :: SurfaceGui?
			if sg then
				for sIdx = 1, 3 do
					local sf = sg:FindFirstChild("Slot_" .. tostring(sIdx)) :: Frame?
					if sf then
						local k = DriftController.BlurState.slots[sIdx]
						local col = (k and BLUR_COLORS[k]) or Color3.fromRGB(48, 62, 88)
						local st = sf:FindFirstChild("HoloStroke") :: UIStroke?
						local ic = sf:FindFirstChild("Icon") :: TextLabel?
						if st then st.Color = col end
						if ic then
							ic.Text = (k and BLUR_ICONS[k]) or "•"
							ic.TextColor3 = col
						end
						sf.BackgroundColor3 = k and col:Lerp(Color3.fromRGB(10, 14, 24), 0.72) or Color3.fromRGB(12, 16, 26)
					end
				end
			end
		end

		-- BLUR Aktif Kalkan Kubbesi (SHIELD aktifken araci neon zumrut-mavi enerji kalkani sarar!)
		if DriftController.BlurState.shieldTimer > 0 then
			if not blurShieldPart or not blurShieldPart.Parent then
				local sp = Instance.new("Part")
				sp.Name = "BlurHoloShieldDome"
				sp.Shape = Enum.PartType.Ball
				sp.Size = Vector3.new(18, 10, 20)
				sp.Anchored = true
				sp.CanCollide = false
				sp.CastShadow = false
				sp.Material = Enum.Material.ForceField
				sp.Color = BLUR_COLORS.SHIELD
				sp.Transparency = 0.25
				sp.Parent = workspace
				blurShieldPart = sp
			end
			if blurShieldPart then
				blurShieldPart.CFrame = chassis.CFrame * CFrame.new(0, 1.0, 0)
			end
		elseif blurShieldPart then
			blurShieldPart:Destroy()
			blurShieldPart = nil
		end

		if groundedCount > 0 and fwdSpeedState > 10 and not isBurnout then
			local stepStuds = fwdSpeedState * safeDt
			pendingDriveStuds += stepStuds
			totalDrivenStuds += stepStuds
			if pendingDriveStuds >= 250 then
				local sendChunk = pendingDriveStuds
				pendingDriveStuds = 0
				Remotes.getEvent("DriveDistanceTick"):FireServer(sendChunk)
			end
			checkNearMiss(chassis, fwdSpeedState)
		end

		local angleDeg = math.abs(math.deg(driftSlipRad))
		local isDrifting = isBurnout or (
			(fwdSpeedState >= GameConfig.MIN_DRIFT_SPEED)
			and (angleDeg >= GameConfig.MIN_DRIFT_ANGLE_DEG)
		)

		if isDrifting then
			local effectiveAngle = isBurnout and 35 or angleDeg
			local delta = (isBurnout and 420 or (absSpeed * (effectiveAngle / 18) * 22)) * safeDt
			comboScore += delta
			comboGrace = GameConfig.COMBO_GRACE_TIME
			if firstDriftDoneCallback then
				firstDriftDoneCallback(comboScore)
			end
			if (os.clock() - lastTickSent) >= 0.40 then
				lastTickSent = os.clock()
				Remotes.getEvent("DriftTick"):FireServer(math.min(delta * 8, GameConfig.MAX_SCORE_PER_TICK), effectiveAngle)
			end
		elseif comboScore > 0 then
			comboGrace -= safeDt
			if comboGrace <= 0 then
				commitCombo(false)
			end
		end

		-- 5-Katmanli Gercek Porsche Ses Motorunu Guncelle!
		updatePorscheEngineAudio(chassis, rpmRaw, engSpec, gThrot, safeDt, isDrifting or wheelSpinRatio > 0.75, groundedCount, math.max(angleDeg, wheelSpinRatio * 20))

		setSmokeAndTrail(activeCar, (isDrifting or wheelSpinRatio > 0.8) and groundedCount > 0, isBurnout and 1.1 or math.clamp(math.max(angleDeg / 28, wheelSpinRatio * 0.7), 0.35, 1.2))

		local brakingNow = (brakeCommand > 0.1 and fwdSpeedState > 2) or handbrake
		local driftNow = isDrifting and groundedCount > 0
		local syncNow = os.clock()
		local syncChanged = (driftNow ~= lastSyncDrift) or (brakingNow ~= lastSyncBrake) or (lightsOn ~= lastSyncLights)
		if (syncChanged and (syncNow - lastVisualSync) >= 0.22) or (syncNow - lastVisualSync) >= 1.25 then
			lastVisualSync = syncNow
			lastSyncDrift = driftNow
			lastSyncBrake = brakingNow
			lastSyncLights = lightsOn
			Remotes.getEvent("CarVisualSync"):FireServer(driftNow, brakingNow, lightsOn)
		end

		local visualCounterSteer = driftActiveState and math.clamp(-driftSlipRad * 0.85 + steer * 0.38, -1, 1) or steer
		local rpmNorm = math.clamp((rpmRaw - engSpec.idleRPM) / math.max(500, engSpec.redline - engSpec.idleRPM), 0, 1)

		-- Gercekci KM/H Olcegi (104..168 studs/s -> 208..336 KM/H)
		DriftController.Telemetry.speedKmh = math.floor(absSpeed * 2.0 + 0.5)
		DriftController.Telemetry.rpm = rpmNorm
		DriftController.Telemetry.rpmRaw = math.floor(rpmRaw)
		DriftController.Telemetry.redline = math.floor(effMaxRpmNow)
		DriftController.Telemetry.shiftLight = overlapCutActive or (rpmRaw >= (effShiftRpmNow - 220))
		DriftController.Telemetry.overlapCutActive = overlapCutActive
		DriftController.Telemetry.overlapHeavySlow = overlapHeavySlow
		DriftController.Telemetry.isShifting = (shiftState ~= "none")
		DriftController.Telemetry.shiftType = engSpec.shiftType
		DriftController.Telemetry.horsePower = math.floor(currentHP)
		DriftController.Telemetry.torqueNm = math.floor(totalEngineTorque * 1.356)
		DriftController.Telemetry.clutch = clutchValue
		DriftController.Telemetry.wheelSpin = wheelSpinRatio
		DriftController.Telemetry.gear = currentGear
		DriftController.Telemetry.boostBar = turboBoostBar
		DriftController.Telemetry.nitro = nitro
		DriftController.Telemetry.isDrifting = isDrifting
		DriftController.Telemetry.isBurnout = isBurnout
		DriftController.Telemetry.angleDeg = math.floor(isBurnout and 35 or angleDeg)
		DriftController.Telemetry.comboScore = math.floor(comboScore)
		DriftController.Telemetry.comboMult = computeComboMult(comboScore)
		DriftController.Telemetry.tandemActive = tandemActive
		DriftController.Telemetry.tandemMult = tandemMult
		DriftController.Telemetry.tandemPartner = tandemPartner
		DriftController.Telemetry.totalKm = math.floor((totalDrivenStuds / GameConfig.DRIVE_STUDS_PER_KM) * 10) / 10

		updateCarVisuals(
			activeCar,
			safeDt,
			fwdSpeedState,
			wheelSpinRatio,
			visualCounterSteer,
			brakingNow,
			currentGear == -1 or (sDown and fwdSpeedState < -1),
			wheelOffsets,
			isBurnout
		)
		updateCamera(activeCar, chassis, desiredHorizontal, absSpeed, safeDt, nitroActive)
	end)
end

return DriftController
