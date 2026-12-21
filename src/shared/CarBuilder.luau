--!strict
-- CarBuilder.luau: Otantik Porsche siluetli (alcak egimli frunk kaputu + iki yanda yuksek kavisli camurluk pontonlari,
-- kurbaga goz / 4-nokta Matrix LED / Taycan gozyasi / 944 Pop-Up farlar, damla fastback tavan, genis arka kalcalar,
-- motor kapagi panjurlari, 930 Whale-Tail / 964 Ducktail / 992 GT3 RS Swan-Neck DRS / 959 Hoop / RWB GT kanatlar,
-- 918 ustten alev egzozu, Carrera GT V10 cift motor kamburu, 911 Dakar tavan ralli sepeti, PCCB sari/kirmizi kaliperler
-- ve 5 halkali Porsche gosterge kokpiti) 85-120 parcalik prosedurel 3D arac insa motoru.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))

local CarBuilder = {}

local function resolveMaterial(name: string?): Enum.Material
	if name == "Metal" then
		return Enum.Material.Metal
	elseif name == "DiamondPlate" then
		return Enum.Material.DiamondPlate
	elseif name == "Neon" then
		return Enum.Material.Neon
	elseif name == "Glass" then
		return Enum.Material.Glass
	end
	return Enum.Material.SmoothPlastic
end

local function makePart(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, parent: Instance, className: string?): BasePart
	local p = Instance.new(className or "Part") :: BasePart
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = true
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart): WeldConstraint
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
	return w
end

local function addWheelAssembly(
	chassis: BasePart,
	wheelFolder: Folder,
	name: string,
	localPos: Vector3,
	radius: number,
	rimDef: any,
	camberDeg: number,
	isFront: boolean,
	isLeft: boolean,
	smokeDef: any,
	caliperColor: Color3,
	extraRearWidth: number,
	isPreview: boolean?
)
	local rimColor = rimDef and rimDef.color or Color3.fromRGB(220, 226, 238)
	local rimMat = (rimDef and rimDef.neon) and Enum.Material.Neon or Enum.Material.Metal
	local dish = (rimDef and rimDef.dish or 0.25) + (isFront and 0 or extraRearWidth * 0.35)
	local tireWidth = (isFront and 1.12 or (1.32 + extraRearWidth)) + dish * 0.55
	local sign = isLeft and -1 or 1
	local camberRad = math.rad(camberDeg) * sign

	-- 1. Knuckle (suspansiyon + direksiyon + kamber)
	local knuckle = Instance.new("Part")
	knuckle.Name = name .. "_Knuckle"
	knuckle.Size = Vector3.new(0.4, 0.4, 0.4)
	knuckle.Transparency = 1
	knuckle.CanCollide = false
	knuckle.Massless = true
	knuckle.CFrame = chassis.CFrame * CFrame.new(localPos) * CFrame.Angles(0, 0, camberRad)
	knuckle.Parent = wheelFolder

	local steerJoint = Instance.new("Motor6D")
	steerJoint.Name = name .. "_SteerJoint"
	steerJoint.Part0 = chassis
	steerJoint.Part1 = knuckle
	steerJoint.C0 = CFrame.new(localPos) * CFrame.Angles(0, 0, camberRad)
	steerJoint.C1 = CFrame.new()
	steerJoint.Parent = knuckle

	-- Delikli PCCB Seramik Fren Diski
	local rotor = makePart(
		name .. "_BrakeRotor",
		Vector3.new(0.24, radius * 1.18, radius * 1.18),
		knuckle.CFrame * CFrame.new(-sign * (tireWidth * 0.20), 0, 0),
		Color3.fromRGB(168, 174, 184),
		Enum.Material.Metal,
		wheelFolder
	)
	local _srotor = rotor :: Part
	_srotor.Shape = Enum.PartType.Cylinder
	weld(knuckle, rotor)

	-- Porsche PCCB Sari / Guards Kirmizi 6-Piston Kaliper
	local finalCaliperCol = (rimDef and rimDef.neon) and Color3.fromRGB(0, 238, 255) or caliperColor
	local caliper = makePart(
		name .. "_Caliper",
		Vector3.new(0.44, 0.80, 0.58),
		knuckle.CFrame * CFrame.new(-sign * (tireWidth * 0.25), radius * 0.28, isFront and (radius * 0.26) or (-radius * 0.26)),
		finalCaliperCol,
		Enum.Material.SmoothPlastic,
		wheelFolder
	)
	weld(knuckle, caliper)

	-- 2. SpinHub (gercek X-ekseni teker donusu)
	local hub = Instance.new("Part")
	hub.Name = name .. "_SpinHub"
	hub.Size = Vector3.new(0.35, 0.35, 0.35)
	hub.Transparency = 1
	hub.CanCollide = false
	hub.Massless = true
	hub.CFrame = knuckle.CFrame
	hub.Parent = wheelFolder

	local spinJoint = Instance.new("Motor6D")
	spinJoint.Name = name .. "_SpinJoint"
	spinJoint.Part0 = knuckle
	spinJoint.Part1 = hub
	spinJoint.C0 = CFrame.new()
	spinJoint.C1 = CFrame.new()
	spinJoint.Parent = hub

	-- Michelin-tarzi genis yanakli performans lastigi
	local tire = makePart(
		name .. "_Tire",
		Vector3.new(tireWidth, radius * 2, radius * 2),
		hub.CFrame,
		Color3.fromRGB(18, 20, 24),
		Enum.Material.SmoothPlastic,
		wheelFolder
	)
	local _stire = tire :: Part
	_stire.Shape = Enum.PartType.Cylinder
	weld(hub, tire)

	-- Fuchs / BBS RS derin jant kasnagi (outer lip)
	local barrel = makePart(
		name .. "_RimBarrel",
		Vector3.new(tireWidth + 0.06, radius * 1.48, radius * 1.48),
		hub.CFrame,
		rimColor,
		rimMat,
		wheelFolder
	)
	local _sbarrel = barrel :: Part
	_sbarrel.Shape = Enum.PartType.Cylinder
	barrel.Reflectance = rimMat == Enum.Material.Metal and 0.48 or 0
	weld(hub, barrel)

	local inner = makePart(
		name .. "_RimInner",
		Vector3.new(tireWidth + 0.08, radius * 1.28, radius * 1.28),
		hub.CFrame,
		Color3.fromRGB(20, 22, 28),
		Enum.Material.Metal,
		wheelFolder
	)
	local _sinner = inner :: Part
	_sinner.Shape = Enum.PartType.Cylinder
	weld(hub, inner)

	-- 5-yaprak Fuchs / GT3 Center-Lock jant kollari
	local spokeCount = math.clamp(rimDef and rimDef.spokes or 5, 5, 10)
	local faceOffsetX = sign * (tireWidth * 0.44 - dish * 0.16)
	local spokePairs = math.max(3, math.floor((spokeCount + 1) / 2))
	for i = 0, spokePairs - 1 do
		local ang = (i / spokePairs) * math.pi
		local sp = makePart(
			name .. "_Spoke" .. tostring(i),
			Vector3.new(0.18, radius * 1.30, 0.22),
			hub.CFrame * CFrame.new(faceOffsetX - sign * 0.06, 0, 0) * CFrame.Angles(ang, 0, 0),
			rimColor,
			rimMat,
			wheelFolder
		)
		weld(hub, sp)
	end

	-- GT3 Center-Lock kirmizi/altin tek somun gobek
	local cap = makePart(
		name .. "_CenterLock",
		Vector3.new(0.26, radius * 0.34, radius * 0.34),
		hub.CFrame * CFrame.new(faceOffsetX - sign * 0.04, 0, 0),
		finalCaliperCol,
		Enum.Material.Metal,
		wheelFolder
	)
	local _scap = cap :: Part
	_scap.Shape = Enum.PartType.Cylinder
	weld(hub, cap)

	-- Arka lastiklere renkli drift dumani + cift siyah lastik izi
	if not isFront and not isPreview then
		local att0 = Instance.new("Attachment")
		att0.Name = "SmokeAtt"
		att0.Position = Vector3.new(0, -radius * 0.72, 0.25)
		att0.Parent = knuckle

		local att1 = Instance.new("Attachment")
		att1.Name = "TrailAtt1"
		att1.Position = Vector3.new(-tireWidth * 0.40, -radius * 0.92, 0)
		att1.Parent = knuckle

		local att2 = Instance.new("Attachment")
		att2.Name = "TrailAtt2"
		att2.Position = Vector3.new(tireWidth * 0.40, -radius * 0.92, 0)
		att2.Parent = knuckle

		local smokeColor = smokeDef and smokeDef.color or Color3.fromRGB(238, 240, 246)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "TireSmoke"
		emitter.Color = (smokeDef and smokeDef.rainbow)
			and ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 65, 175)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 238, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 224, 68)),
			})
			or ColorSequence.new(smokeColor)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(0.45, 3.8),
			NumberSequenceKeypoint.new(1, 7.2),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.30),
			NumberSequenceKeypoint.new(0.65, 0.68),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		emitter.Lifetime = NumberRange.new(0.75, 1.45)
		emitter.Rate = 0
		emitter.Speed = NumberRange.new(2.5, 7)
		emitter.SpreadAngle = Vector2.new(38, 38)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-75, 75)
		emitter.Parent = att0

		local trail = Instance.new("Trail")
		trail.Name = "SkidTrail"
		trail.Attachment0 = att1
		trail.Attachment1 = att2
		trail.Color = ColorSequence.new(Color3.fromRGB(12, 12, 16))
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.32),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		trail.Lifetime = 2.8
		trail.Enabled = false
		trail.Parent = knuckle
	end
end

local function buildPorscheInterior(
	visualFolder: Folder,
	chassis: BasePart,
	bodySize: Vector3,
	bodyY: number,
	cabinZ: number,
	accentColor: Color3,
	isOpenTop: boolean,
	hasRollcage: boolean,
	isPreview: boolean?
)
	local floorY = bodyY - bodySize.Y * 0.22
	local floor = makePart("InteriorFloor", Vector3.new(bodySize.X * 0.74, 0.2, bodySize.Z * 0.42), chassis.CFrame * CFrame.new(0, floorY, cabinZ), Color3.fromRGB(20, 22, 28), Enum.Material.SmoothPlastic, visualFolder)
	weld(chassis, floor)

	-- Yuksek egimli Carrera GT / 992 orta konsol
	local console = makePart("CenterConsole", Vector3.new(0.98, 0.82, bodySize.Z * 0.30), chassis.CFrame * CFrame.new(0, floorY + 0.46, cabinZ - 0.12), Color3.fromRGB(26, 28, 36), Enum.Material.SmoothPlastic, visualFolder)
	weld(chassis, console)

	-- Weissach Karbon Canak Koltuklar (Bucket Seats)
	for _, side in ipairs({ -1, 1 }) do
		local sx = side * (bodySize.X * 0.21)
		local cushion = makePart("SeatBase", Vector3.new(1.62, 0.30, 1.62), chassis.CFrame * CFrame.new(sx, floorY + 0.34, cabinZ + 0.55), Color3.fromRGB(26, 28, 36), Enum.Material.SmoothPlastic, visualFolder)
		weld(chassis, cushion)
		local back = makePart("SeatBack", Vector3.new(1.52, 1.78, 0.32), chassis.CFrame * CFrame.new(sx, floorY + 1.15, cabinZ + 1.32) * CFrame.Angles(math.rad(-15), 0, 0), side == -1 and Color3.fromRGB(204, 34, 48) or Color3.fromRGB(32, 36, 46), Enum.Material.SmoothPlastic, visualFolder)
		weld(chassis, back)
		local headrest = makePart("Headrest", Vector3.new(0.82, 0.56, 0.28), chassis.CFrame * CFrame.new(sx, floorY + 2.08, cabinZ + 1.52), Color3.fromRGB(20, 22, 28), Enum.Material.SmoothPlastic, visualFolder)
		weld(chassis, headrest)
	end

	-- Weissach / RWB Yaris Rollcage (Takla Kafesi)
	if hasRollcage and not isOpenTop then
		for _, side in ipairs({ -1, 1 }) do
			local rx = side * (bodySize.X * 0.32)
			local bar = makePart("RollcageSide", Vector3.new(0.16, 1.9, 0.16), chassis.CFrame * CFrame.new(rx, floorY + 1.45, cabinZ + 1.45), accentColor, Enum.Material.Metal, visualFolder)
			weld(chassis, bar)
		end
		local crossBar = makePart("RollcageCross", Vector3.new(bodySize.X * 0.64, 0.16, 0.16), chassis.CFrame * CFrame.new(0, floorY + 2.25, cabinZ + 1.45), accentColor, Enum.Material.Metal, visualFolder)
		weld(chassis, crossBar)
	end

	-- Yatay Porsche Dashboard + Sport Chrono Saat
	local dashZ = cabinZ - bodySize.Z * 0.165
	local dash = makePart("Dashboard", Vector3.new(bodySize.X * 0.76, 0.84, 1.55), chassis.CFrame * CFrame.new(0, floorY + 1.14, dashZ), Color3.fromRGB(20, 22, 28), Enum.Material.SmoothPlastic, visualFolder)
	weld(chassis, dash)

	local chrono = makePart("SportChronoClock", Vector3.new(0.32, 0.34, 0.34), chassis.CFrame * CFrame.new(0, floorY + 1.62, dashZ + 0.12) * CFrame.Angles(0, math.pi * 0.5, 0), Color3.fromRGB(245, 198, 46), Enum.Material.Metal, visualFolder)
	local _schrono = chrono :: Part
	_schrono.Shape = Enum.PartType.Cylinder
	weld(chassis, chrono)

	-- Ikonik 5-Halkali Porsche Gosterge Paneli + Canli Dijital Telemetri
	local cluster = makePart("DashCluster", Vector3.new(1.92, 0.68, 0.12), chassis.CFrame * CFrame.new(-bodySize.X * 0.21, floorY + 1.52, dashZ + 0.76) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(10, 14, 24), Enum.Material.SmoothPlastic, visualFolder)
	weld(chassis, cluster)
	if not isPreview then
		local sg = Instance.new("SurfaceGui")
		sg.Name = "DashGui"
		sg.Face = Enum.NormalId.Back
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 90
		sg.Parent = cluster

		local gear = Instance.new("TextLabel")
		gear.Name = "GearText"
		gear.Size = UDim2.fromScale(0.35, 0.72)
		gear.Position = UDim2.fromScale(0.04, 0.04)
		gear.BackgroundTransparency = 1
		gear.Text = "1"
		gear.TextColor3 = Color3.fromRGB(255, 204, 46)
		gear.Font = Enum.Font.GothamBlack
		gear.TextScaled = true
		gear.Parent = sg

		local spd = Instance.new("TextLabel")
		spd.Name = "SpeedText"
		spd.Size = UDim2.fromScale(0.55, 0.65)
		spd.Position = UDim2.fromScale(0.41, 0.08)
		spd.BackgroundTransparency = 1
		spd.Text = "000"
		spd.TextColor3 = Color3.fromRGB(255, 255, 255)
		spd.Font = Enum.Font.GothamBlack
		spd.TextScaled = true
		spd.Parent = sg

		local rpmBg = Instance.new("Frame")
		rpmBg.Size = UDim2.fromScale(0.92, 0.16)
		rpmBg.Position = UDim2.fromScale(0.04, 0.78)
		rpmBg.BackgroundColor3 = Color3.fromRGB(30, 34, 48)
		rpmBg.BorderSizePixel = 0
		rpmBg.Parent = sg
		local rpmFill = Instance.new("Frame")
		rpmFill.Name = "RpmBar"
		rpmFill.Size = UDim2.fromScale(0.2, 1)
		rpmFill.BackgroundColor3 = Color3.fromRGB(0, 238, 255)
		rpmFill.Parent = rpmBg
	end

	-- PDK / Manuel Vites + Hidrolik Drift El Freni
	local shifter = makePart("Shifter", Vector3.new(0.14, 0.76, 0.14), chassis.CFrame * CFrame.new(-0.08, floorY + 1.05, dashZ + 1.42) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(198, 206, 220), Enum.Material.Metal, visualFolder)
	weld(chassis, shifter)
	local knob = makePart("ShiftKnob", Vector3.new(0.28, 0.28, 0.28), chassis.CFrame * CFrame.new(-0.08, floorY + 1.43, dashZ + 1.35), Color3.fromRGB(245, 196, 46), Enum.Material.Metal, visualFolder)
	local _sknob = knob :: Part
	_sknob.Shape = Enum.PartType.Ball
	weld(chassis, knob)

	local hydro = makePart("HydroHandbrake", Vector3.new(0.16, 1.38, 0.18), chassis.CFrame * CFrame.new(0.26, floorY + 1.26, dashZ + 1.82) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(235, 42, 62), Enum.Material.Metal, visualFolder)
	weld(chassis, hydro)

	-- 3-Kollu GT3 Alcantara Direksiyon (ustte sari merkez seridi ile!)
	local wheelPos = CFrame.new(-bodySize.X * 0.21, floorY + 1.42, dashZ + 1.14) * CFrame.Angles(math.rad(-20), 0, 0)
	local swHub = Instance.new("Part")
	swHub.Name = "SteeringWheelHub"
	swHub.Size = Vector3.new(0.28, 0.28, 0.24)
	swHub.Color = accentColor
	swHub.Material = Enum.Material.Metal
	swHub.CanCollide = false
	swHub.Massless = true
	swHub.CFrame = chassis.CFrame * wheelPos
	swHub.Parent = visualFolder

	local swJoint = Instance.new("Motor6D")
	swJoint.Name = "SteeringWheelJoint"
	swJoint.Part0 = chassis
	swJoint.Part1 = swHub
	swJoint.C0 = wheelPos
	swJoint.C1 = CFrame.new()
	swJoint.Parent = swHub

	for i = 0, 7 do
		local ang = (i / 8) * math.pi * 2
		local r = 0.51
		local seg = makePart(
			"SW_Rim_" .. tostring(i),
			Vector3.new(0.45, 0.11, 0.11),
			swHub.CFrame * CFrame.new(math.cos(ang) * r, math.sin(ang) * r, 0) * CFrame.Angles(0, 0, ang + math.pi * 0.5),
			(i == 2) and Color3.fromRGB(255, 208, 36) or Color3.fromRGB(22, 24, 30),
			Enum.Material.SmoothPlastic,
			visualFolder
		)
		weld(swHub, seg)
	end
	local swSpoke = makePart("SW_Spoke", Vector3.new(0.94, 0.13, 0.08), swHub.CFrame, Color3.fromRGB(175, 182, 198), Enum.Material.Metal, visualFolder)
	weld(swHub, swSpoke)
end

local function buildPorscheWing(
	visualFolder: Folder,
	chassis: BasePart,
	spoilerDef: any,
	stockWing: string,
	bodySize: Vector3,
	paintColor: Color3,
	accentColor: Color3,
	baseTopY: number
)
	-- Oyuncu ozel bir kanat taktiysa onu uygula; "wing_none" ise aracin kendi otantik fabrika Porsche kanadini kur!
	local useCustom = spoilerDef and spoilerDef.id and spoilerDef.id ~= "wing_none"

	if not useCustom then
		if stockWing == "none" then
			return
		elseif stockWing == "ducktail" then
			-- 911 Carrera RS 2.7 / 964 ikonik yukari kivrik Ducktail ordek kuyrugu
			local duck = makePart(
				"PorscheDucktail",
				Vector3.new(bodySize.X * 0.78, 0.78, 1.35),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.22, bodySize.Z * 0.43) * CFrame.Angles(math.rad(-32), 0, 0),
				paintColor,
				Enum.Material.SmoothPlastic,
				visualFolder,
				"WedgePart"
			)
			weld(chassis, duck)
			local grille = makePart(
				"DucktailGrille",
				Vector3.new(bodySize.X * 0.52, 0.12, 0.75),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.16, bodySize.Z * 0.37) * CFrame.Angles(math.rad(14), 0, 0),
				Color3.fromRGB(18, 20, 26),
				Enum.Material.DiamondPlate,
				visualFolder
			)
			weld(chassis, grille)
			return
		elseif stockWing == "whaletail" then
			-- 930 Turbo ikonik genis yatay Whale-Tail + kalin siyah kaucuk cerceve
			local base = makePart(
				"WhaleTailBase",
				Vector3.new(bodySize.X * 0.72, 0.48, 1.45),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.18, bodySize.Z * 0.39),
				paintColor,
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, base)
			local tray = makePart(
				"WhaleTailTray",
				Vector3.new(bodySize.X * 0.90, 0.24, 1.95),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.46, bodySize.Z * 0.43) * CFrame.Angles(math.rad(-5), 0, 0),
				paintColor,
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, tray)
			local rubber = makePart(
				"WhaleTailRubberLip",
				Vector3.new(bodySize.X * 0.94, 0.30, 0.48),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.50, bodySize.Z * 0.515),
				Color3.fromRGB(20, 22, 26),
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, rubber)
			return
		elseif stockWing == "hoop_959" then
			-- Porsche 959 entegre arka camurluktan camurluga donen govde rengi kemer kanat
			local zRear = bodySize.Z * 0.43
			for _, side in ipairs({ -1, 1 }) do
				local leg = makePart(
					"Hoop959Side",
					Vector3.new(0.42, 1.05, 1.55),
					chassis.CFrame * CFrame.new(side * (bodySize.X * 0.46), baseTopY + 0.38, zRear) * CFrame.Angles(0, 0, -side * math.rad(10)),
					paintColor,
					Enum.Material.SmoothPlastic,
					visualFolder
				)
				weld(chassis, leg)
			end
			local arch = makePart(
				"Hoop959Top",
				Vector3.new(bodySize.X * 0.94, 0.26, 1.55),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.92, zRear + 0.06) * CFrame.Angles(math.rad(-4), 0, 0),
				paintColor,
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, arch)
			return
		elseif stockWing == "swan_gt3rs" or stockWing == "swan_gt4" or stockWing == "rwb_gt" or stockWing == "gt2_biplane" then
			local isRS = (stockWing == "swan_gt3rs" or stockWing == "rwb_gt")
			local h = isRS and 2.15 or 1.45
			local w = bodySize.X * (isRS and 1.12 or 0.98)
			local zRear = bodySize.Z * 0.44
			local pillarSpread = bodySize.X * (stockWing == "rwb_gt" and 0.34 or 0.20)
			for _, side in ipairs({ -1, 1 }) do
				local p = makePart(
					"SwanNeckPillar",
					Vector3.new(0.18, h, 0.78),
					chassis.CFrame * CFrame.new(side * pillarSpread, baseTopY + h * 0.48, zRear - 0.12) * CFrame.Angles(math.rad(10), 0, 0),
					Color3.fromRGB(22, 24, 30),
					Enum.Material.Metal,
					visualFolder
				)
				weld(chassis, p)
				-- Ustten kanca (Swan-neck hook)
				if stockWing == "swan_gt3rs" or stockWing == "swan_gt4" then
					local hook = makePart(
						"SwanNeckHook",
						Vector3.new(0.18, 0.34, 0.85),
						chassis.CFrame * CFrame.new(side * pillarSpread, baseTopY + h + 0.14, zRear + 0.10),
						Color3.fromRGB(22, 24, 30),
						Enum.Material.Metal,
						visualFolder
					)
					weld(chassis, hook)
				end
				local endp = makePart(
					"GTWingEndplate",
					Vector3.new(0.16, isRS and 1.25 or 0.85, 1.95),
					chassis.CFrame * CFrame.new(side * (w * 0.5), baseTopY + h - 0.1, zRear + 0.18),
					stockWing == "rwb_gt" and paintColor or accentColor,
					Enum.Material.SmoothPlastic,
					visualFolder
				)
				weld(chassis, endp)
			end
			local blade = makePart(
				"GTWingMainBlade",
				Vector3.new(w, 0.22, 1.52),
				chassis.CFrame * CFrame.new(0, baseTopY + h, zRear + 0.18) * CFrame.Angles(math.rad(-9), 0, 0),
				(stockWing == "gt2_biplane" or stockWing == "rwb_gt") and paintColor or Color3.fromRGB(24, 26, 32),
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, blade)
			if stockWing == "swan_gt3rs" or stockWing == "gt2_biplane" then
				local drsFlap = makePart(
					"GTWingDRSFlap",
					Vector3.new(w * 0.96, 0.16, 0.68),
					chassis.CFrame * CFrame.new(0, baseTopY + h + 0.24, zRear + 0.52) * CFrame.Angles(math.rad(-18), 0, 0),
					accentColor,
					Enum.Material.SmoothPlastic,
					visualFolder
				)
				weld(chassis, drsFlap)
			end
			return
		elseif stockWing == "active_992" then
			local act = makePart(
				"ActiveAeroWing",
				Vector3.new(bodySize.X * 0.84, 0.22, 1.15),
				chassis.CFrame * CFrame.new(0, baseTopY + 0.42, bodySize.Z * 0.44) * CFrame.Angles(math.rad(-11), 0, 0),
				paintColor,
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, act)
			for _, side in ipairs({ -1, 1 }) do
				local strut = makePart(
					"ActiveStrut",
					Vector3.new(0.18, 0.44, 0.35),
					chassis.CFrame * CFrame.new(side * bodySize.X * 0.24, baseTopY + 0.20, bodySize.Z * 0.43),
					Color3.fromRGB(24, 26, 32),
					Enum.Material.Metal,
					visualFolder
				)
				weld(chassis, strut)
			end
			return
		end
	end

	-- Modifiye dukkanindan secilen ozel spoyler
	local style = spoilerDef.style
	local h = spoilerDef.height or 1.4
	local w = bodySize.X * (spoilerDef.width or 1.05)
	local zRear = bodySize.Z * 0.45
	local bladeColor = spoilerDef.carbon and Color3.fromRGB(26, 28, 34)
		or (spoilerDef.neon and Color3.fromRGB(0, 238, 255) or paintColor)
	local bladeMat = spoilerDef.neon and Enum.Material.Neon
		or (spoilerDef.carbon and Enum.Material.DiamondPlate or Enum.Material.SmoothPlastic)

	if style == "lip" or style == "ducktail" then
		local lip = makePart(
			"SpoilerLip",
			Vector3.new(w, style == "ducktail" and h or 0.32, style == "ducktail" and 1.15 or 0.8),
			chassis.CFrame * CFrame.new(0, baseTopY + (style == "ducktail" and h * 0.32 or 0.14), zRear) * CFrame.Angles(math.rad(-26), 0, 0),
			bladeColor,
			bladeMat,
			visualFolder
		)
		weld(chassis, lip)
		return
	end

	local pillarSpread = bodySize.X * (style == "chassis" and 0.28 or 0.34)
	for _, side in ipairs({ -1, 1 }) do
		local p = makePart(
			"SpoilerPillar",
			Vector3.new(0.24, h, style == "chassis" and 1.15 or 0.68),
			chassis.CFrame * CFrame.new(side * pillarSpread, baseTopY + h * 0.48, zRear - (style == "chassis" and 0.22 or 0)),
			accentColor,
			Enum.Material.Metal,
			visualFolder
		)
		weld(chassis, p)
	end

	local blade = makePart(
		"SpoilerBlade",
		Vector3.new(w, 0.24, 1.48),
		chassis.CFrame * CFrame.new(0, baseTopY + h, zRear + 0.18) * CFrame.Angles(math.rad(-10), 0, 0),
		bladeColor,
		bladeMat,
		visualFolder
	)
	weld(chassis, blade)

	if style == "twin" then
		local blade2 = makePart(
			"SpoilerBlade2",
			Vector3.new(w * 0.92, 0.18, 1.1),
			chassis.CFrame * CFrame.new(0, baseTopY + h * 0.62, zRear + 0.05) * CFrame.Angles(math.rad(-8), 0, 0),
			bladeColor,
			bladeMat,
			visualFolder
		)
		weld(chassis, blade2)
	end

	for _, side in ipairs({ -1, 1 }) do
		local plate = makePart(
			"SpoilerEndplate",
			Vector3.new(0.16, 0.95, 1.9),
			chassis.CFrame * CFrame.new(side * (w * 0.5), baseTopY + h, zRear + 0.18),
			style == "split" and Color3.fromRGB(255, 65, 175) or accentColor,
			spoilerDef.neon and Enum.Material.Neon or Enum.Material.SmoothPlastic,
			visualFolder
		)
		weld(chassis, plate)
	end
end

local function addLongRangeHeadlightRig(chassis: BasePart, visualFolder: Folder, bodySizeZ: number, isPreview: boolean?)
	if isPreview then
		return
	end
	-- Odakli fener tipi LED far sistemi (sabit, sifir titresimli, soguk beyaz LED huzme!)
	local noseZ = -(bodySizeZ * 0.5)
	for _, spec in ipairs({
		{ name = "HeadlightLampL", x = -2.15, y = 0.62 },
		{ name = "HeadlightLampR", x = 2.15, y = 0.62 },
	}) do
		local node = Instance.new("Part")
		node.Name = spec.name
		node.Size = Vector3.new(0.42, 0.28, 0.16)
		node.Color = Color3.fromRGB(224, 244, 255)
		node.Material = Enum.Material.Neon
		node.Transparency = 0.12
		node.CanCollide = false
		node.Massless = true
		node.CastShadow = false
		node.CFrame = chassis.CFrame * CFrame.new(spec.x, spec.y, noseZ + 0.02)
		node:SetAttribute("IsHeadlight", true)
		node:SetAttribute("IsHeadlightBeam", true)
		node.Parent = visualFolder
		weld(chassis, node)

		-- Dar acili, guclu LED fener isigi (Angle = 46, Brightness = 3.4, Range = 60)
		local spot = Instance.new("SpotLight")
		spot.Name = "HeadlightBeam"
		spot.Face = Enum.NormalId.Front
		spot.Color = Color3.fromRGB(218, 240, 255)
		spot.Brightness = 3.4
		spot.Range = 60
		spot.Angle = 46
		spot.Shadows = false
		spot.Enabled = true
		spot.Parent = node
	end
end

-- Arka Kirmizi LED Stop Isigi Yayici (Frende parlak kirmizi olarak asfalti aydinlatir!)
local function addRearBrakeLightRig(chassis: BasePart, visualFolder: Folder, bodySizeZ: number, yOffset: number, isPreview: boolean?)
	if isPreview then
		return
	end
	local node = Instance.new("Part")
	node.Name = "RearBrakeEmitter"
	node.Size = Vector3.new(0.3, 0.3, 0.3)
	node.Transparency = 1
	node.CanCollide = false
	node.Massless = true
	node.CastShadow = false
	node.CFrame = chassis.CFrame * CFrame.new(0, yOffset, bodySizeZ * 0.50 + 0.12)
	node:SetAttribute("IsBrakeLightEmitter", true)
	node.Parent = visualFolder
	weld(chassis, node)

	local spot = Instance.new("SpotLight")
	spot.Name = "BrakeSpotLight"
	spot.Face = Enum.NormalId.Back
	spot.Color = Color3.fromRGB(255, 28, 44)
	spot.Brightness = 0.65
	spot.Range = 22
	spot.Angle = 115
	spot.Shadows = false
	spot.Enabled = true
	spot.Parent = node
end

-- 4 Tarafli Neon LED Alt Aydinlatma Kiti (Parlak LED serit + yere yansiyan sabit renk havuzu!)
local function addCarNeonKit(chassis: BasePart, visualFolder: Folder, bodySize: Vector3, yOffset: number, neonColor: Color3, isPreview: boolean?)
	local w = math.max(4.5, bodySize.X * 0.80)
	local l = math.max(9.2, bodySize.Z * 0.74)
	local bars = {
		{ name = "UnderglowBar_L", size = Vector3.new(0.28, 0.16, l), off = Vector3.new(-w * 0.5, yOffset, 0) },
		{ name = "UnderglowBar_R", size = Vector3.new(0.28, 0.16, l), off = Vector3.new(w * 0.5, yOffset, 0) },
		{ name = "UnderglowBar_F", size = Vector3.new(w * 0.86, 0.16, 0.28), off = Vector3.new(0, yOffset, -l * 0.52) },
		{ name = "UnderglowBar_B", size = Vector3.new(w * 0.86, 0.16, 0.28), off = Vector3.new(0, yOffset, l * 0.52) },
	}
	for _, b in ipairs(bars) do
		local bar = makePart(b.name, b.size, chassis.CFrame * CFrame.new(b.off), neonColor, Enum.Material.Neon, visualFolder)
		bar.CastShadow = false
		bar:SetAttribute("IsUnderglow", true)
		weld(chassis, bar)
	end
	if not isPreview then
		local centerNode = Instance.new("Part")
		centerNode.Name = "UnderglowLightNode"
		centerNode.Size = Vector3.new(w * 0.72, 0.12, l * 0.72)
		centerNode.Transparency = 1
		centerNode.CanCollide = false
		centerNode.Massless = true
		centerNode.CastShadow = false
		centerNode.CFrame = chassis.CFrame * CFrame.new(0, yOffset - 0.12, 0)
		centerNode.Parent = visualFolder
		weld(chassis, centerNode)

		local pl = Instance.new("PointLight")
		pl.Name = "UnderglowLight"
		pl.Color = neonColor
		pl.Brightness = 1.65
		pl.Range = 20
		pl.Shadows = false
		pl.Parent = centerNode

		local sl = Instance.new("SurfaceLight")
		sl.Name = "UnderglowSurfaceLight"
		sl.Face = Enum.NormalId.Bottom
		sl.Color = neonColor
		sl.Brightness = 2.6
		sl.Range = 12
		sl.Angle = 155
		sl.Shadows = false
		sl.Parent = centerNode
	end
end

function CarBuilder.buildCar(carId: string, mods: any, spawnCF: CFrame, ownerName: string?, isPreview: boolean?): Model
	local carDef = CarCatalog.get(carId) or CarCatalog.LIST[1]
	local cfg = mods or ModCatalog.getDefaultMods()

	local paintDef = ModCatalog.PAINTS_BY_ID[cfg.paint] or ModCatalog.PAINTS[1]
	local kitDef = ModCatalog.BODYKITS_BY_ID[cfg.bodykit] or ModCatalog.BODYKITS[1]
	local spoilerDef = ModCatalog.SPOILERS_BY_ID[cfg.spoiler] or ModCatalog.SPOILERS[1]
	local rimDef = ModCatalog.RIMS_BY_ID[cfg.rim] or ModCatalog.RIMS[1]
	local neonDef = ModCatalog.NEONS_BY_ID[cfg.neon] or ModCatalog.NEONS[1]
	local tintDef = ModCatalog.TINTS_BY_ID[cfg.tint] or ModCatalog.TINTS[1]
	local smokeDef = ModCatalog.SMOKES_BY_ID[cfg.smoke] or ModCatalog.TIRE_SMOKES[1]
	local flameDef = ModCatalog.FLAMES_BY_ID[cfg.flame] or ModCatalog.EXHAUST_FLAMES[1]
	local soundDef = ModCatalog.SOUNDS_BY_ID[cfg.sound] or ModCatalog.EXHAUST_SOUNDS[1]

	local isSafari = carDef.bodyStyle == "911_safari"
	local isOpenTop = (carDef.bodyStyle == "speedster_356" or carDef.bodyStyle == "spyder_718" or carDef.bodyStyle == "carrera_gt")
	local isHyper = (carDef.bodyStyle == "hyper_918" or carDef.bodyStyle == "carrera_gt")
	local isRWB = (carDef.bodyStyle == "911_rwb")
	local isGT3RS = (carDef.bodyStyle == "911_gt3rs")
	local isPanamera = (carDef.bodyStyle == "panamera" or carDef.bodyStyle == "taycan")
	local hasPopup = (carDef.headlightStyle == "popup")

	local rideHeight = math.clamp(tonumber(cfg.rideHeight) or 0, ModCatalog.STANCE_LIMITS.rideHeightMin, ModCatalog.STANCE_LIMITS.rideHeightMax) + (isSafari and 0.34 or 0)
	local camber = math.clamp(tonumber(cfg.camber) or (isRWB and -6 or -2), -ModCatalog.STANCE_LIMITS.camberProMax, 0)
	local wheelOffset = math.clamp(tonumber(cfg.wheelOffset) or (isRWB and 0.24 or 0.10), ModCatalog.STANCE_LIMITS.wheelOffsetMin, ModCatalog.STANCE_LIMITS.wheelOffsetMax)

	local bodySize = carDef.size
	-- Oyuncu stok boyadaysa (paint_crimson veya bos) aracin kendi karakteristik Porsche rengini kullanabilsin; diger boyalarda secilen boyayi uygula
	local useCarSignatureColor = (cfg.paint == nil or cfg.paint == "" or (isPreview and cfg.paint == "stock"))
	local paintColor = useCarSignatureColor and carDef.baseColor or (paintDef.color or carDef.baseColor)
	local paintMat = resolveMaterial(paintDef.material)
	local paintRef = paintDef.reflectance or 0.28
	local accentColor = kitDef.carbonTrim and Color3.fromRGB(26, 28, 34) or carDef.accentColor
	local trimMat = kitDef.neonTrim and Enum.Material.Neon or (kitDef.carbonTrim and Enum.Material.DiamondPlate or Enum.Material.SmoothPlastic)
	local trimColor = kitDef.neonTrim and Color3.fromRGB(0, 238, 255) or accentColor
	local extraFlare = (kitDef.flare or 0) + (isRWB and 0.55 or (isGT3RS and 0.32 or 0.16))

	-- PCCB Seramik Sari (GT/Hyper modellerde) veya Guards Kirmizi kaliperler
	local caliperColor = (isGT3RS or isHyper or carDef.tier == "CarbonMaster" or carDef.tier == "MidnightSecret")
		and Color3.fromRGB(255, 204, 24)
		or Color3.fromRGB(228, 34, 48)

	local model = Instance.new("Model")
	model.Name = (ownerName and (ownerName .. "_") or "") .. carDef.id
	model:SetAttribute("CarId", carDef.id)
	model:SetAttribute("CarName", carDef.name)
	model:SetAttribute("HasPopup", hasPopup)
	model:SetAttribute("AnimatedPaint", paintDef.animated or "")
	model:SetAttribute("RGBNeon", neonDef.rgb == true)
	model:SetAttribute("IsRainbowSmoke", smokeDef.rainbow == true)

	-- Surtunmesiz fiziksel cekirdek (Yokuslarda takilmayi %100 onler; 3D yuzey-uyumlu NFS fizigi tasir!)
	local chassis = Instance.new("Part")
	chassis.Name = "ChassisCore"
	chassis.Size = Vector3.new(bodySize.X * 0.82, 1.25, bodySize.Z * 0.82)
	chassis.CFrame = spawnCF
	chassis.Transparency = 1
	chassis.CanCollide = not isPreview
	chassis.CustomPhysicalProperties = PhysicalProperties.new(2.2, 0.0, 0.0, 100, 100)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local visualFolder = Instance.new("Folder")
	visualFolder.Name = "Visuals"
	visualFolder.Parent = model

	local wheelFolder = Instance.new("Folder")
	wheelFolder.Name = "Wheels"
	wheelFolder.Parent = model

	local bodyY = 0.68 + rideHeight
	local usePremadeMesh = false

	-- =========================================================
	-- 0. HAZIR 3D MESHPART ARAC YUKLEYICI (SilviaS15 = 105 MeshPart / FormulaOne = 57 PBR MeshPart)
	--    Kutu/pikselli gorunum yerine gercek puruzsuz 3D Roblox arac govdesi!
	--    Not: ReplicatedStorage.PremadeCars icine "Weissach992GT3RS" vb. koyulursa otomatik onu kullanir!
	-- =========================================================
	local premadeCarsFolder = ReplicatedStorage:FindFirstChild("PremadeCars")
	local isFormulaChoice = (carDef.id == "Weissach918" or carDef.id == "CarreraV10GT")
	local premadeTemplate: Instance? = nil
	local templateKey = ""
	if premadeCarsFolder then
		local exact = premadeCarsFolder:FindFirstChild(carDef.id)
		if exact then
			premadeTemplate = exact
			templateKey = carDef.id
		elseif isFormulaChoice and premadeCarsFolder:FindFirstChild("FormulaOne") then
			premadeTemplate = premadeCarsFolder:FindFirstChild("FormulaOne")
			templateKey = "FormulaOne"
		elseif premadeCarsFolder:FindFirstChild("SilviaS15") then
			premadeTemplate = premadeCarsFolder:FindFirstChild("SilviaS15")
			templateKey = "SilviaS15"
		end
	end

	if premadeTemplate then
		usePremadeMesh = true
		model:SetAttribute("IsPremadeMesh", true)
		model:SetAttribute("PremadeCarKey", templateKey)

		local clone = premadeTemplate:Clone()
		local isF1 = (templateKey == "FormulaOne")
		local isS15 = (templateKey == "SilviaS15")

		-- Kaynak modelin teker merkezini ve yonunu (-Z ileri) tam hizala
		local srcOrigin = isS15 and Vector3.new(-24.51, 0.05, -0.87)
			or (isF1 and Vector3.new(-42.45, 0.0, -131.52) or Vector3.zero)
		local yawFix = isF1 and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()
		local srcPivot = CFrame.new(srcOrigin)
		local targetPivot = chassis.CFrame * CFrame.new(0, -1.78 + rideHeight * 0.65, 0) * yawFix

		local paintPanelNames: { [string]: boolean } = {
			["Body"] = true,
			["Front Fenders"] = true,
			["Bumper"] = true,
			["Rear Bumper"] = true,
			["Side Skirt"] = true,
			["Door Paint"] = true,
			["Bootlid Paint"] = true,
			["Right Mirror Paint"] = true,
			["Left Mirror Paint"] = true,
			["Wing Mount"] = true,
			["Body Door Jam"] = true,
			["Door Jam Paint"] = true,
		}
		local skipNames: { [string]: boolean } = {
			["Cam"] = true,
			["DownforceF"] = true,
			["SS"] = true,
			["RPM1"] = true,
			["RPM2"] = true,
			["RPM3"] = true,
			["Sony XAV-W601"] = true,
			["Interior"] = true,
			["Dashboard"] = true,
			["Rollcage"] = true,
		}

		local wheelCenters: { [string]: Vector3 } = {}
		local srcWheels = clone:FindFirstChild("Wheels")
		local srcBody = clone:FindFirstChild("Body")

		local function prepPart(p: BasePart, isBodyMesh: boolean)
			local rel = srcPivot:ToObjectSpace(p.CFrame)
			p.CFrame = targetPivot * rel
			p.Anchored = false
			p.CanCollide = false
			p.Massless = true
			p.CastShadow = true

			if isBodyMesh then
				if skipNames[p.Name] or p.Transparency >= 0.96 then
					p:Destroy()
					return
				end
				if p.Name == "Wing" and spoilerDef.id == "wing_none" and (carDef.stockWing == "none" or carDef.stockWing == "ducktail") then
					p.Transparency = 1
				end
				if isS15 then
					if paintPanelNames[p.Name] or (p.Name == "Bonnet" and not kitDef.carbonTrim) then
						p.Color = paintColor
						p.Material = (paintMat == Enum.Material.Neon) and Enum.Material.Neon or Enum.Material.SmoothPlastic
						p.Reflectance = math.max(paintRef, 0.24)
						p:SetAttribute("IsCarPaint", true)
					elseif p.Name == "Wing" or p.Name == "Splitter" then
						p.Color = trimColor
					elseif string.find(p.Name, "Headlight") and p.Name ~= "Headlight Trim" and p.Name ~= "Headlight Housing" then
						p:SetAttribute("IsHeadlight", true)
					elseif string.find(p.Name, "Rear Light") then
						p:SetAttribute("IsBrakeLight", true)
					end
				elseif isF1 then
					local ln = string.lower(p.Name)
					if p.Material ~= Enum.Material.Glass and p.Transparency < 0.3 and (string.find(ln, "chassis") or string.find(ln, "body") or string.find(ln, "wing") or string.find(ln, "nose") or string.find(ln, "halo") or string.find(ln, "sidepod")) then
						p:SetAttribute("IsCarPaint", true)
					end
				end
			end
		end

		-- Body parcalarini topla ve ChassisCore'a kaynakla
		if srcBody then
			local bodyParts = {}
			for _, d in ipairs(srcBody:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(bodyParts, d)
				end
			end
			for _, p in ipairs(bodyParts) do
				p.Parent = visualFolder
				prepPart(p, true)
				if p.Parent then
					weld(chassis, p)
				end
			end
		else
			-- Eger ozel Toolbox modeli Body klasoru kullanmiyorsa tum parcalari kaynakla
			local allParts = {}
			for _, d in ipairs(clone:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(allParts, d)
				end
			end
			for _, p in ipairs(allParts) do
				p.Parent = visualFolder
				prepPart(p, true)
				if p.Parent then
					weld(chassis, p)
				end
			end
		end

		-- Gercek MeshPart Tekerlekleri direksiyon (FL/FR) ve donme (SpinJoint) eklemlerine bagla!
		if srcWheels then
			for _, wKey in ipairs({ "FL", "FR", "RL", "RR" }) do
				local wInst = srcWheels:FindFirstChild(wKey)
				if wInst then
					local mainWheel: BasePart? = nil
					local subParts: { BasePart } = {}
					if wInst:IsA("BasePart") then
						mainWheel = wInst
						for _, d in ipairs(wInst:GetDescendants()) do
							if d:IsA("BasePart") then
								table.insert(subParts, d)
							end
						end
					elseif wInst:IsA("Model") then
						for _, d in ipairs(wInst:GetDescendants()) do
							if d:IsA("BasePart") then
								if not mainWheel then mainWheel = d end
								table.insert(subParts, d)
							end
						end
					end

					if mainWheel then
						local isFront = (wKey == "FL" or wKey == "FR")
						local isLeft = (wKey == "FL" or wKey == "RL")
						local sign = isLeft and -1 or 1
						local camberRad = math.rad(camber) * sign
						local relWheel = srcPivot:ToObjectSpace(mainWheel.CFrame)
						local localPos = (CFrame.new(0, -1.78 + rideHeight * 0.65, 0) * yawFix * relWheel).Position
						wheelCenters[wKey] = localPos

						local knuckle = Instance.new("Part")
						knuckle.Name = wKey .. "_Knuckle"
						knuckle.Size = Vector3.new(0.4, 0.4, 0.4)
						knuckle.Transparency = 1
						knuckle.CanCollide = false
						knuckle.Massless = true
						knuckle.CFrame = chassis.CFrame * CFrame.new(localPos) * CFrame.Angles(0, 0, camberRad)
						knuckle.Parent = wheelFolder

						local steerJoint = Instance.new("Motor6D")
						steerJoint.Name = wKey .. "_SteerJoint"
						steerJoint.Part0 = chassis
						steerJoint.Part1 = knuckle
						steerJoint.C0 = CFrame.new(localPos) * CFrame.Angles(0, 0, camberRad)
						steerJoint.C1 = CFrame.new()
						steerJoint.Parent = knuckle

						local hub = Instance.new("Part")
						hub.Name = wKey .. "_SpinHub"
						hub.Size = Vector3.new(0.4, 0.4, 0.4)
						hub.Transparency = 1
						hub.CanCollide = false
						hub.Massless = true
						hub.CFrame = knuckle.CFrame
						hub.Parent = wheelFolder

						local spinJoint = Instance.new("Motor6D")
						spinJoint.Name = wKey .. "_SpinJoint"
						spinJoint.Part0 = knuckle
						spinJoint.Part1 = hub
						spinJoint.C0 = CFrame.new()
						spinJoint.C1 = CFrame.new()
						spinJoint.Parent = hub

						-- Ana tekerlek ve jant parcalarini hub'a bagla
						local partsToAttach = {}
						if wInst:IsA("BasePart") then
							table.insert(partsToAttach, wInst)
						end
						for _, sp in ipairs(subParts) do
							if sp ~= mainWheel or not wInst:IsA("BasePart") then
								table.insert(partsToAttach, sp)
							end
						end
						for _, wp in ipairs(partsToAttach) do
							wp.Parent = wheelFolder
							wp.CFrame = targetPivot * srcPivot:ToObjectSpace(wp.CFrame)
							wp.Anchored = false
							wp.CanCollide = false
							wp.Massless = true
							wp.CastShadow = true
							local wln = string.lower(wp.Name)
							if wp.Name == "Rim" or string.find(wln, "rim") or string.find(wln, "spoke") then
								if rimDef and rimDef.id ~= "rim_stock" then
									wp.Color = rimDef.color or wp.Color
								end
							end
							weld(hub, wp)
						end

						if not isPreview then
							local att = Instance.new("Attachment")
							att.Name = "SuspAtt_" .. wKey
							att.Position = Vector3.new(localPos.X, 0.25, localPos.Z)
							att.Parent = chassis

							-- Arka tekerlek dumani & lastik izi
							if not isFront then
								local sAtt = Instance.new("Attachment")
								sAtt.Name = "SmokeAtt_" .. wKey
								sAtt.Position = Vector3.new(0, -1.05, 0.2)
								sAtt.Parent = knuckle

								local smoke = Instance.new("ParticleEmitter")
								smoke.Name = "TireSmoke"
								smoke.Color = ColorSequence.new(smokeDef.color or Color3.fromRGB(235, 240, 250))
								smoke.Size = NumberSequence.new({
									NumberSequenceKeypoint.new(0, 1.1),
									NumberSequenceKeypoint.new(0.5, 3.0),
									NumberSequenceKeypoint.new(1, 5.2),
								})
								smoke.Transparency = NumberSequence.new({
									NumberSequenceKeypoint.new(0, 0.28),
									NumberSequenceKeypoint.new(1, 1.0),
								})
								smoke.Lifetime = NumberRange.new(0.75, 1.25)
								smoke.Speed = NumberRange.new(1.5, 4.0)
								smoke.SpreadAngle = Vector2.new(28, 28)
								smoke.Rate = 0
								smoke.Enabled = true
								smoke.Parent = sAtt

								local t0 = Instance.new("Attachment")
								t0.Position = Vector3.new(-0.45, -1.12, 0.1)
								t0.Parent = knuckle
								local t1 = Instance.new("Attachment")
								t1.Position = Vector3.new(0.45, -1.12, 0.1)
								t1.Parent = knuckle

								local skid = Instance.new("Trail")
								skid.Name = "SkidTrail"
								skid.Attachment0 = t0
								skid.Attachment1 = t1
								skid.Color = ColorSequence.new(Color3.fromRGB(16, 18, 22))
								skid.Transparency = NumberSequence.new({
									NumberSequenceKeypoint.new(0, 0.35),
									NumberSequenceKeypoint.new(1, 1.0),
								})
								skid.Lifetime = 1.6
								skid.Enabled = false
								skid.Parent = knuckle
							end
						end
					end
				end
			end
		end

		clone:Destroy()

		-- Parlak On Far Isiklari (Gece/gunduz pisti aydinlatir!) + Arka Stop Lambasi
		for _, side in ipairs({ -1, 1 }) do
			local hl = makePart("BeamEmitter", Vector3.new(0.4, 0.3, 0.2), chassis.CFrame * CFrame.new(side * 2.4, 0.15, -bodySize.Z * 0.50), Color3.fromRGB(245, 250, 255), Enum.Material.Neon, visualFolder)
			hl:SetAttribute("IsHeadlight", true)
			hl.Transparency = 0.25
			weld(chassis, hl)

			local bl = makePart("BrakeGlow", Vector3.new(0.95, 0.24, 0.14), chassis.CFrame * CFrame.new(side * 2.1, 0.22, bodySize.Z * 0.49), Color3.fromRGB(180, 18, 28), Enum.Material.Neon, visualFolder)
			bl:SetAttribute("IsBrakeLight", true)
			bl.Transparency = 0.25
			weld(chassis, bl)
		end

		-- 4 Tarafli Alt Neon Kiti (Tum araclarda aktif!)
		local activeNeonCol = neonDef.enabled and neonDef.color or (carDef.accentColor or Color3.fromRGB(0, 238, 255))
		if cfg.neon ~= "neon_off" then
			addCarNeonKit(chassis, visualFolder, bodySize, -1.05, activeNeonCol, isPreview)
		end

		-- Egzoz Alev Efekti
		for _, side in ipairs({ -1, 1 }) do
			local tip = makePart("ExhaustTip", Vector3.new(0.45, 0.45, 0.45), chassis.CFrame * CFrame.new(side * 1.4, -0.78, bodySize.Z * 0.49), Color3.fromRGB(148, 174, 228), Enum.Material.Metal, visualFolder)
			tip.Transparency = 1
			weld(chassis, tip)
			if not isPreview then
				local att = Instance.new("Attachment")
				att.Name = "FlameAtt"
				att.Parent = tip
				local flame = Instance.new("ParticleEmitter")
				flame.Name = "ExhaustFlame"
				flame.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, flameDef.color1),
					ColorSequenceKeypoint.new(1, flameDef.color2),
				})
				flame.LightEmission = 1
				flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0.05) })
				flame.Lifetime = NumberRange.new(0.08, 0.14)
				flame.Speed = NumberRange.new(8, 16)
				flame.EmissionDirection = Enum.NormalId.Back
				flame.Rate = 0
				flame.Enabled = true
				flame.Parent = att
			end
		end
	end

	-- Eger offline bake (PremadeCars yuklu degilse) calisiyorsa prosedurel yedek govdeyi olustur
	if not usePremadeMesh then
	local cabinLen = isPanamera and bodySize.Z * 0.48 or (isHyper and bodySize.Z * 0.36 or bodySize.Z * 0.40)
	local cabinH = (carDef.bodyStyle == "speedster_356") and bodySize.Y * 0.34 or (isHyper and bodySize.Y * 0.42 or bodySize.Y * 0.50)
	local cabinZ = isHyper and -0.25 or -0.15

	-- =========================================================
	-- 1. PORSCHE GOVDE ANATOMISI: ALCAK FRUNK + YUKSEK PONTON CAMURLUKLAR + GENIS ARKA KALCALAR
	-- =========================================================
	-- Ana orta govde omurgasi
	local lowerBody = makePart(
		"BodyLower",
		Vector3.new(bodySize.X * 0.94 + extraFlare * 0.25, bodySize.Y * 0.46, bodySize.Z * 0.96),
		chassis.CFrame * CFrame.new(0, bodyY - 0.10, 0),
		paintColor,
		paintMat,
		visualFolder
	)
	lowerBody.Reflectance = paintRef
	weld(chassis, lowerBody)

	-- IMZA PORSCHE DETAYI #1: ALCAYAN ORTA FRUNK KAPUTU (Yan camurluklardan daha alcak!)
	local hoodLen = bodySize.Z * 0.34
	local frunkSlope = makePart(
		"HoodSlope",
		Vector3.new(bodySize.X * 0.52, bodySize.Y * 0.22, hoodLen),
		chassis.CFrame * CFrame.new(0, bodyY + bodySize.Y * 0.17, -bodySize.Z * 0.30) * CFrame.Angles(0, math.pi, 0),
		(isGT3RS and kitDef.carbonTrim) and Color3.fromRGB(24, 26, 32) or paintColor,
		paintMat,
		visualFolder,
		"WedgePart"
	)
	frunkSlope.Reflectance = paintRef
	weld(chassis, frunkSlope)

	-- GT3 / GT4 On Kaput Hava Tahliye Yarigi ("Smile Vent" / GT3 RS Nostrils)
	if isGT3RS or carDef.bodyStyle == "mid_718" or carDef.bodyStyle == "spyder_718" or isRWB then
		if isGT3RS then
			for _, side in ipairs({ -1, 1 }) do
				local nostril = makePart(
					"GT3HoodNostril",
					Vector3.new(0.82, 0.12, 1.35),
					chassis.CFrame * CFrame.new(side * 0.95, bodyY + bodySize.Y * 0.22, -bodySize.Z * 0.29) * CFrame.Angles(math.rad(9), 0, 0),
					Color3.fromRGB(18, 20, 26),
					Enum.Material.DiamondPlate,
					visualFolder
				)
				weld(chassis, nostril)
			end
		else
			local smileVent = makePart(
				"GT3SmileVent",
				Vector3.new(bodySize.X * 0.42, 0.10, 0.38),
				chassis.CFrame * CFrame.new(0, bodyY + bodySize.Y * 0.11, -bodySize.Z * 0.445) * CFrame.Angles(math.rad(12), 0, 0),
				Color3.fromRGB(16, 18, 24),
				Enum.Material.DiamondPlate,
				visualFolder
			)
			weld(chassis, smileVent)
		end
	end

	-- IMZA PORSCHE DETAYI #2: SOL VE SAG YUKSEK PONTON ON CAMURLUKLAR (Farlara dogru uzanan iki kabarık omuz!)
	for _, side in ipairs({ -1, 1 }) do
		local fx = side * (bodySize.X * 0.36 + extraFlare * 0.10)
		local pontoon = makePart(
			"FrontPontoon",
			Vector3.new(bodySize.X * 0.24 + extraFlare * 0.22, bodySize.Y * 0.28, hoodLen * 0.96),
			chassis.CFrame * CFrame.new(fx, bodyY + bodySize.Y * 0.25, -bodySize.Z * 0.29) * CFrame.Angles(0, math.pi, 0),
			paintColor,
			paintMat,
			visualFolder,
			"WedgePart"
		)
		pontoon.Reflectance = paintRef
		weld(chassis, pontoon)

		local pontoonCrest = makePart(
			"FrontPontoonCrest",
			Vector3.new(bodySize.X * 0.22 + extraFlare * 0.18, 0.22, hoodLen * 0.58),
			chassis.CFrame * CFrame.new(fx, bodyY + bodySize.Y * 0.27, -bodySize.Z * 0.21) * CFrame.Angles(math.rad(7), 0, 0),
			paintColor,
			paintMat,
			visualFolder
		)
		pontoonCrest.Reflectance = paintRef
		weld(chassis, pontoonCrest)

		-- 992 GT3 RS On Camurluk Ust Solungaclari (Shark-gill Fender Louvers)
		if isGT3RS then
			for g = 0, 2 do
				local gill = makePart(
					"FenderLouver",
					Vector3.new(0.72, 0.12, 0.18),
					chassis.CFrame * CFrame.new(fx, bodyY + bodySize.Y * 0.39, -bodySize.Z * 0.31 + g * 0.42) * CFrame.Angles(math.rad(-22), 0, 0),
					Color3.fromRGB(18, 20, 26),
					Enum.Material.Metal,
					visualFolder
				)
				weld(chassis, gill)
			end
		end

		-- IMZA PORSCHE DETAYI #3: KASLI GENIS ARKA KALCALAR (911 / RWB / Turbo Rear Haunches — onden daha genis!)
		local rearExtra = bodySize.X * 0.06 + extraFlare * 0.45
		local rx = side * (bodySize.X * 0.38 + rearExtra * 0.45)
		local haunch = makePart(
			"RearHaunch",
			Vector3.new(bodySize.X * 0.28 + rearExtra, bodySize.Y * 0.48, bodySize.Z * 0.40),
			chassis.CFrame * CFrame.new(rx, bodyY + 0.08, bodySize.Z * 0.26),
			paintColor,
			paintMat,
			visualFolder
		)
		haunch.Reflectance = paintRef
		weld(chassis, haunch)

		local haunchSlope = makePart(
			"RearHaunchSlope",
			Vector3.new(bodySize.X * 0.26 + rearExtra * 0.85, 0.28, bodySize.Z * 0.32),
			chassis.CFrame * CFrame.new(rx, bodyY + bodySize.Y * 0.30, bodySize.Z * 0.28) * CFrame.Angles(math.rad(-6), 0, 0),
			paintColor,
			paintMat,
			visualFolder
		)
		haunchSlope.Reflectance = paintRef
		weld(chassis, haunchSlope)

		-- Turbo / 718 / GT3 RS Yan Hava Girisi (Side Air Scoop)
		if carDef.bodyStyle == "mid_718" or carDef.bodyStyle == "spyder_718" or carDef.id == "Stuttgart992T" or isGT3RS or isHyper then
			local scoop = makePart(
				"SideTurboScoop",
				Vector3.new(0.28, 0.62, 1.45),
				chassis.CFrame * CFrame.new(side * (bodySize.X * 0.50 + rearExtra * 0.35), bodyY + 0.14, bodySize.Z * 0.14),
				Color3.fromRGB(16, 18, 24),
				Enum.Material.DiamondPlate,
				visualFolder
			)
			weld(chassis, scoop)
		end
	end

	-- On Tampon + 3 Parcali GT Hava Izgaralari + Splitter
	local frontBumper = makePart(
		"FrontBumper",
		Vector3.new(bodySize.X * 0.96 + extraFlare * 0.35, bodySize.Y * 0.34, 1.28),
		chassis.CFrame * CFrame.new(0, bodyY - bodySize.Y * 0.18, -bodySize.Z * 0.48),
		paintColor,
		paintMat,
		visualFolder
	)
	frontBumper.Reflectance = paintRef
	weld(chassis, frontBumper)

	for _, gx in ipairs({ -bodySize.X * 0.32, 0, bodySize.X * 0.32 }) do
		local gw = (gx == 0) and (bodySize.X * 0.36) or (bodySize.X * 0.20)
		local gPart = makePart(
			"FrontAeroIntake",
			Vector3.new(gw, bodySize.Y * 0.22, 0.24),
			chassis.CFrame * CFrame.new(gx, bodyY - bodySize.Y * 0.20, -bodySize.Z * 0.525),
			Color3.fromRGB(14, 16, 22),
			Enum.Material.DiamondPlate,
			visualFolder
		)
		weld(chassis, gPart)
	end

	local lip = makePart(
		"FrontSplitter",
		Vector3.new(bodySize.X + extraFlare * 0.80, 0.18, 1.10 + (kitDef.lip or 0.2)),
		chassis.CFrame * CFrame.new(0, bodyY - bodySize.Y * 0.34, -bodySize.Z * 0.51 - (kitDef.lip or 0.2) * 0.18),
		isSafari and Color3.fromRGB(190, 198, 212) or trimColor,
		isSafari and Enum.Material.Metal or trimMat,
		visualFolder
	)
	weld(chassis, lip)

	-- Kirmizi Yaris Cekme Kayisi (Weissach Tow Strap)
	local towHook = makePart(
		"TowStrap",
		Vector3.new(0.36, 0.14, 0.55),
		chassis.CFrame * CFrame.new(bodySize.X * 0.24, bodyY - bodySize.Y * 0.25, -bodySize.Z * 0.55),
		Color3.fromRGB(242, 34, 52),
		Enum.Material.SmoothPlastic,
		visualFolder
	)
	weld(chassis, towHook)

	-- Arka Motor Kapagi (911 FastbackEgimi + Hava Sogutma Panjurlari veya Carrera GT / 918 Cift Motor Kamburu!)
	if isOpenTop and (carDef.bodyStyle == "carrera_gt" or carDef.bodyStyle == "spyder_718") then
		for _, side in ipairs({ -1, 1 }) do
			local hump = makePart(
				"SpeedsterEngineHump",
				Vector3.new(1.48, 0.68, bodySize.Z * 0.28),
				chassis.CFrame * CFrame.new(side * (bodySize.X * 0.21), bodyY + bodySize.Y * 0.34, bodySize.Z * 0.24) * CFrame.Angles(math.rad(-8), 0, 0),
				paintColor,
				paintMat,
				visualFolder,
				"WedgePart"
			)
			weld(chassis, hump)
			if carDef.bodyStyle == "carrera_gt" then
				local mesh = makePart(
					"V10EngineMesh",
					Vector3.new(1.18, 0.12, bodySize.Z * 0.20),
					chassis.CFrame * CFrame.new(side * (bodySize.X * 0.21), bodyY + bodySize.Y * 0.38, bodySize.Z * 0.25) * CFrame.Angles(math.rad(-8), 0, 0),
					Color3.fromRGB(168, 176, 192),
					Enum.Material.DiamondPlate,
					visualFolder
				)
				weld(chassis, mesh)
			end
		end
	end

	local rearDeck = makePart(
		"EngineDeck",
		Vector3.new(bodySize.X * 0.78, bodySize.Y * 0.22, bodySize.Z * 0.24),
		chassis.CFrame * CFrame.new(0, bodyY + bodySize.Y * 0.19, bodySize.Z * 0.38) * CFrame.Angles(math.rad(-6), 0, 0),
		paintColor,
		paintMat,
		visualFolder
	)
	rearDeck.Reflectance = paintRef
	weld(chassis, rearDeck)

	-- Hava sogutmali 911 Motor Izgarasi (Rear Decklid Cooling Slats)
	local deckGrille = makePart(
		"PorscheEngineGrille",
		Vector3.new(bodySize.X * 0.46, 0.10, 1.25),
		chassis.CFrame * CFrame.new(0, bodyY + bodySize.Y * 0.29, bodySize.Z * 0.35) * CFrame.Angles(math.rad(-8), 0, 0),
		Color3.fromRGB(18, 20, 26),
		Enum.Material.DiamondPlate,
		visualFolder
	)
	weld(chassis, deckGrille)

	-- Arka Tampon + Karbon GT3 Difuzor
	local rearBumper = makePart(
		"RearBumper",
		Vector3.new(bodySize.X + extraFlare * 0.65, bodySize.Y * 0.36, 1.20),
		chassis.CFrame * CFrame.new(0, bodyY - bodySize.Y * 0.18, bodySize.Z * 0.48),
		paintColor,
		paintMat,
		visualFolder
	)
	rearBumper.Reflectance = paintRef
	weld(chassis, rearBumper)

	local diffuser = makePart(
		"RearDiffuser",
		Vector3.new(bodySize.X * 0.86 + extraFlare * 0.55, 0.48, 0.95),
		chassis.CFrame * CFrame.new(0, bodyY - bodySize.Y * 0.26, bodySize.Z * 0.50),
		isSafari and Color3.fromRGB(190, 198, 212) or trimColor,
		isSafari and Enum.Material.Metal or trimMat,
		visualFolder
	)
	weld(chassis, diffuser)
	for i = -1.5, 1.5, 1 do
		local fin = makePart(
			"DiffuserFin",
			Vector3.new(0.12, 0.50, 1.05),
			chassis.CFrame * CFrame.new(i * 1.15, bodyY - bodySize.Y * 0.26, bodySize.Z * 0.52),
			Color3.fromRGB(22, 24, 30),
			Enum.Material.Metal,
			visualFolder
		)
		weld(chassis, fin)
	end

	-- Yan Marspiyeller, Yuvarlak Camurluk Kemerleri, Kapi Kollari, Aerodinamik Yan Aynalar
	for _, side in ipairs({ -1, 1 }) do
		local skirt = makePart(
			"SideSkirt",
			Vector3.new(0.50 + (kitDef.skirt or 0.2) * 0.50, 0.28, bodySize.Z * 0.60),
			chassis.CFrame * CFrame.new(side * (bodySize.X * 0.48 + extraFlare * 0.22), bodyY - bodySize.Y * 0.28, 0),
			trimColor,
			trimMat,
			visualFolder
		)
		weld(chassis, skirt)

		-- Dakar Beyaz Yanal Yaris Seridi
		if isSafari then
			local rallyStripe = makePart(
				"SafariSideStripe",
				Vector3.new(0.08, 0.52, bodySize.Z * 0.56),
				chassis.CFrame * CFrame.new(side * (bodySize.X * 0.49 + extraFlare * 0.22), bodyY + 0.04, 0),
				Color3.fromRGB(242, 245, 252),
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, rallyStripe)
		end

		local handle = makePart(
			"DoorHandle",
			Vector3.new(0.12, 0.12, 0.68),
			chassis.CFrame * CFrame.new(side * (bodySize.X * 0.49 + extraFlare * 0.15), bodyY + 0.24, cabinZ + 0.42),
			Color3.fromRGB(22, 24, 30),
			Enum.Material.Metal,
			visualFolder
		)
		weld(chassis, handle)

		local mirrorX = side * (bodySize.X * 0.47)
		local mirrorZ = cabinZ - cabinLen * 0.34
		local mirrorY = bodyY + bodySize.Y * 0.32
		local mStem = makePart("MirrorArm", Vector3.new(0.48, 0.14, 0.22), chassis.CFrame * CFrame.new(mirrorX + side * 0.20, mirrorY, mirrorZ), accentColor, Enum.Material.SmoothPlastic, visualFolder)
		weld(chassis, mStem)
		local mBody = makePart("MirrorCap", Vector3.new(0.64, 0.38, 0.42), chassis.CFrame * CFrame.new(mirrorX + side * 0.45, mirrorY + 0.10, mirrorZ), paintColor, paintMat, visualFolder)
		local _smBody = mBody :: Part
		_smBody.Shape = Enum.PartType.Ball
		weld(chassis, mBody)

		-- On/Arka Widebody Camurluk Kemerleri (Arka kemer Porsche karakteri icin daha kasli!)
		for idx, fz in ipairs({ -bodySize.Z * 0.31, bodySize.Z * 0.31 }) do
			local isRear = (idx == 2)
			local flareW = 0.32 + extraFlare * (isRear and 0.96 or 0.68)
			local flare = makePart(
				"WideFender",
				Vector3.new(flareW, 1.08, isRear and 4.35 or 3.95),
				chassis.CFrame * CFrame.new(side * (bodySize.X * 0.47 + flareW * 0.36), bodyY - 0.12, fz),
				isSafari and Color3.fromRGB(26, 28, 34) or paintColor,
				paintMat,
				visualFolder
			)
			flare.Reflectance = paintRef
			weld(chassis, flare)
		end
	end

	-- =========================================================
	-- 2. IMZA PORSCHE DAMLA (TEARDROP) FASTBACK KABIN & CAMLAR
	-- =========================================================
	local glassTopY = bodyY + bodySize.Y * 0.26 + cabinH
	local glassTrans = isOpenTop and 0.68 or math.max(0.45, tintDef.transparency)

	-- Egimli On Cam
	local windshield = makePart(
		"Windshield",
		Vector3.new(bodySize.X * 0.74, cabinH * 1.14, 0.15),
		chassis.CFrame * CFrame.new(0, bodyY + bodySize.Y * 0.26 + cabinH * 0.46, cabinZ - cabinLen * 0.46) * CFrame.Angles(math.rad(carDef.bodyStyle == "speedster_356" and -44 or -34), 0, 0),
		tintDef.color,
		Enum.Material.Glass,
		visualFolder
	)
	windshield.Transparency = glassTrans
	weld(chassis, windshield)

	for _, side in ipairs({ -1, 1 }) do
		local px = side * (bodySize.X * 0.37)
		local aPillar = makePart("PillarA", Vector3.new(0.20, cabinH * 1.16, 0.22), chassis.CFrame * CFrame.new(px, bodyY + bodySize.Y * 0.26 + cabinH * 0.46, cabinZ - cabinLen * 0.46) * CFrame.Angles(math.rad(carDef.bodyStyle == "speedster_356" and -44 or -34), 0, 0), accentColor, Enum.Material.SmoothPlastic, visualFolder)
		weld(chassis, aPillar)

		if not isOpenTop then
			-- 911 Teardrop arkaya dogru daralan uzun yatay C-sutunu!
			local cPillar = makePart(
				"PillarC_Fastback",
				Vector3.new(0.32, cabinH * 1.38, 0.42),
				chassis.CFrame * CFrame.new(px * 0.94, bodyY + bodySize.Y * 0.26 + cabinH * 0.44, cabinZ + cabinLen * 0.62) * CFrame.Angles(math.rad(52), 0, -side * math.rad(7)),
				paintColor,
				paintMat,
				visualFolder
			)
			cPillar.Reflectance = paintRef
			weld(chassis, cPillar)

			local sideWin = makePart("SideWindow", Vector3.new(0.10, cabinH * 0.80, cabinLen * 0.82), chassis.CFrame * CFrame.new(px, bodyY + bodySize.Y * 0.26 + cabinH * 0.44, cabinZ + 0.12), tintDef.color, Enum.Material.Glass, visualFolder)
			sideWin.Transparency = math.max(0.54, tintDef.transparency)
			weld(chassis, sideWin)
		end
	end

	if not isOpenTop then
		-- Uzun Egimli 911 Fastback Arka Cam
		local rearGlass = makePart(
			"FastbackRearGlass",
			Vector3.new(bodySize.X * 0.68, cabinH * 1.44, 0.15),
			chassis.CFrame * CFrame.new(0, bodyY + bodySize.Y * 0.26 + cabinH * 0.44, cabinZ + cabinLen * 0.64) * CFrame.Angles(math.rad(52), 0, 0),
			tintDef.color,
			Enum.Material.Glass,
			visualFolder
		)
		rearGlass.Transparency = glassTrans
		weld(chassis, rearGlass)

		local roof = makePart(
			"Roof",
			Vector3.new(bodySize.X * 0.72, 0.22, cabinLen * 0.66),
			chassis.CFrame * CFrame.new(0, glassTopY - 0.06, cabinZ + 0.06),
			(kitDef.carbonTrim or isGT3RS) and Color3.fromRGB(24, 26, 32) or paintColor,
			(kitDef.carbonTrim or isGT3RS) and Enum.Material.DiamondPlate or paintMat,
			visualFolder
		)
		roof.Reflectance = paintRef
		weld(chassis, roof)
	end

	-- 911 Dakar Safari Tavan Sepeti + 4'lu LED Ralli Spotlari!
	if isSafari then
		local rack = makePart("DakarRoofRack", Vector3.new(bodySize.X * 0.66, 0.26, cabinLen * 0.58), chassis.CFrame * CFrame.new(0, glassTopY + 0.22, cabinZ + 0.06), Color3.fromRGB(24, 26, 32), Enum.Material.Metal, visualFolder)
		weld(chassis, rack)
		for _, lx in ipairs({ -1.35, -0.45, 0.45, 1.35 }) do
			local pod = makePart("DakarRallyPod", Vector3.new(0.56, 0.42, 0.26), chassis.CFrame * CFrame.new(lx, glassTopY + 0.34, cabinZ - cabinLen * 0.24), Color3.fromRGB(255, 244, 208), Enum.Material.Neon, visualFolder)
			pod:SetAttribute("IsHeadlight", true)
			weld(chassis, pod)
		end
	end

	-- Detayli 3D Porsche Kokpiti
	buildPorscheInterior(visualFolder, chassis, bodySize, bodyY, cabinZ, accentColor, isOpenTop, (isGT3RS or isRWB or carDef.tier == "Pro" or carDef.tier == "CarbonMaster"), isPreview)

	-- =========================================================
	-- 3. IKONIK PORSCHE ON FAR STİLLERI (Frog-Eye / 4-Point Matrix / Taycan Drop / 944 Pop-Up)
	-- =========================================================
	for _, side in ipairs({ -1, 1 }) do
		local hx = side * (bodySize.X * 0.36 + extraFlare * 0.08)
		local hy = bodyY + bodySize.Y * 0.23
		local hz = -bodySize.Z * 0.455

		if hasPopup then
			-- 944 Turbo Pop-Up Farlar (L tusu ile acilip kapanir!)
			local lidC0 = CFrame.new(hx, hy + 0.04, hz + 0.28)
			local lid = makePart(side == -1 and "PopupLid_L" or "PopupLid_R", Vector3.new(1.48, 0.20, 1.10), chassis.CFrame * lidC0, paintColor, paintMat, visualFolder)
			local pj = Instance.new("Motor6D")
			pj.Name = side == -1 and "PopupJoint_L" or "PopupJoint_R"
			pj.Part0 = chassis
			pj.Part1 = lid
			pj.C0 = lidC0
			pj.C1 = CFrame.new(0, 0, -0.45)
			pj.Parent = lid

			local pod = makePart("PopupLight", Vector3.new(1.22, 0.42, 0.18), lid.CFrame * CFrame.new(0, -0.22, -0.50), Color3.fromRGB(238, 248, 255), Enum.Material.Neon, visualFolder)
			pod:SetAttribute("IsHeadlight", true)
			weld(lid, pod)
		elseif carDef.headlightStyle == "frog_round" then
			-- Klasik 911 (930 / 964 / 993 / 356 / RWB / 959) Dik Yuvarlak Kurbaga-Goz Krom Cerceveli Farlar!
			local bezel = makePart(
				"PorscheFrogBezel",
				Vector3.new(0.42, 1.12, 1.12),
				chassis.CFrame * CFrame.new(hx, hy + 0.08, hz) * CFrame.Angles(math.rad(-18), math.pi * 0.5, 0),
				Color3.fromRGB(215, 222, 235),
				Enum.Material.Metal,
				visualFolder
			)
			local _sbezel = bezel :: Part
			_sbezel.Shape = Enum.PartType.Cylinder
			bezel.Reflectance = 0.55
			weld(chassis, bezel)

			local lens = makePart(
				"PorscheFrogLamp",
				Vector3.new(0.46, 0.90, 0.90),
				chassis.CFrame * CFrame.new(hx, hy + 0.08, hz - 0.03) * CFrame.Angles(math.rad(-18), 0, 0),
				Color3.fromRGB(246, 248, 235),
				Enum.Material.Neon,
				visualFolder
			)
			local _slens = lens :: Part
			_slens.Shape = Enum.PartType.Ball
			lens:SetAttribute("IsHeadlight", true)
			weld(chassis, lens)
		elseif carDef.headlightStyle == "taycan_drop" then
			-- Taycan / 918 Gomulu Gozyasi Siber LED + Dikey Hava Perdesi
			local housing = makePart(
				"TaycanHousing",
				Vector3.new(1.38, 0.42, 0.95),
				chassis.CFrame * CFrame.new(hx, hy - 0.02, hz - 0.04) * CFrame.Angles(math.rad(14), 0, 0),
				Color3.fromRGB(14, 16, 24),
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, housing)

			local barLed = makePart(
				"TaycanMatrixLED",
				Vector3.new(1.22, 0.22, 0.24),
				chassis.CFrame * CFrame.new(hx, hy, hz - 0.28),
				Color3.fromRGB(220, 248, 255),
				Enum.Material.Neon,
				visualFolder
			)
			barLed:SetAttribute("IsHeadlight", true)
			weld(chassis, barLed)

			local tearSlit = makePart(
				"TaycanTearSlit",
				Vector3.new(0.18, 0.72, 0.20),
				chassis.CFrame * CFrame.new(hx + side * 0.48, hy - 0.34, hz - 0.36),
				Color3.fromRGB(14, 16, 22),
				Enum.Material.SmoothPlastic,
				visualFolder
			)
			weld(chassis, tearSlit)
		else
			-- Modern Porsche (992 / 718 / Carrera GT / Dakar) Egimli Oval Yuva + 4-Nokta Matrix LED!
			local podGlass = makePart(
				"PorscheMatrixHousing",
				Vector3.new(1.28, 0.56, 1.32),
				chassis.CFrame * CFrame.new(hx, hy + 0.04, hz + 0.06) * CFrame.Angles(math.rad(22), 0, 0),
				Color3.fromRGB(24, 28, 38),
				Enum.Material.Glass,
				visualFolder
			)
			local _spod = podGlass :: Part
			_spod.Shape = Enum.PartType.Ball
			podGlass.Transparency = 0.28
			weld(chassis, podGlass)

			-- 4-Nokta Matrix LED Noktalari
			local mainDot: BasePart? = nil
			for idx, offset in ipairs({
				Vector3.new(-0.26, 0.10, -0.32),
				Vector3.new(0.26, 0.10, -0.32),
				Vector3.new(-0.26, -0.06, -0.44),
				Vector3.new(0.26, -0.06, -0.44),
			}) do
				local dot = makePart(
					"MatrixDot_" .. tostring(idx),
					Vector3.new(0.24, 0.20, 0.24),
					chassis.CFrame * CFrame.new(hx + offset.X, hy + offset.Y, hz + offset.Z),
					Color3.fromRGB(238, 248, 255),
					Enum.Material.Neon,
					visualFolder
				)
				dot:SetAttribute("IsHeadlight", true)
				weld(chassis, dot)
				if idx == 1 then
					mainDot = dot
				end
			end
		end

		-- On & Arka Turuncu Sinyaller
		local blinkSide = side == -1 and "Left" or "Right"
		local fBlink = makePart("BlinkerFront_" .. blinkSide, Vector3.new(0.56, 0.16, 0.22), chassis.CFrame * CFrame.new(side * bodySize.X * 0.40, bodyY - 0.12, -bodySize.Z * 0.515), Color3.fromRGB(95, 58, 12), Enum.Material.Neon, visualFolder)
		fBlink:SetAttribute("BlinkerSide", blinkSide)
		weld(chassis, fBlink)

		local rBlink = makePart("BlinkerRear_" .. blinkSide, Vector3.new(0.52, 0.18, 0.22), chassis.CFrame * CFrame.new(side * (bodySize.X * 0.43 + extraFlare * 0.18), bodyY + 0.16, bodySize.Z * 0.505), Color3.fromRGB(95, 58, 12), Enum.Material.Neon, visualFolder)
		rBlink:SetAttribute("BlinkerSide", blinkSide)
		weld(chassis, rBlink)
	end

	-- =========================================================
	-- 4. IMZA PORSCHE BOYBOY ARKA KIRMIZI LED STOP SERIDI
	-- =========================================================
	local tailColor = Color3.fromRGB(224, 22, 38)
	local rearCove = makePart(
		"RearLightCove",
		Vector3.new(bodySize.X * 0.90 + extraFlare * 0.35, 0.38, 0.22),
		chassis.CFrame * CFrame.new(0, bodyY + 0.16, bodySize.Z * 0.495),
		Color3.fromRGB(14, 16, 22),
		Enum.Material.SmoothPlastic,
		visualFolder
	)
	weld(chassis, rearCove)

	if carDef.taillightStyle == "dual" then
		for _, side in ipairs({ -1, 1 }) do
			local lamp = makePart("TaillightDual", Vector3.new(1.72, 0.34, 0.22), chassis.CFrame * CFrame.new(side * bodySize.X * 0.31, bodyY + 0.16, bodySize.Z * 0.505), tailColor, Enum.Material.Neon, visualFolder)
			lamp:SetAttribute("IsBrakeLight", true)
			weld(chassis, lamp)
		end
	else
		local barH = (carDef.taillightStyle == "classic_strip") and 0.30 or 0.18
		local bar = makePart("PorscheRearLightbar", Vector3.new(bodySize.X * 0.88 + extraFlare * 0.30, barH, 0.22), chassis.CFrame * CFrame.new(0, bodyY + 0.16, bodySize.Z * 0.505), tailColor, Enum.Material.Neon, visualFolder)
		bar:SetAttribute("IsBrakeLight", true)
		weld(chassis, bar)
	end

	local revL = makePart("ReverseLight", Vector3.new(1.05, 0.14, 0.22), chassis.CFrame * CFrame.new(0, bodyY - 0.04, bodySize.Z * 0.508), Color3.fromRGB(90, 96, 108), Enum.Material.Neon, visualFolder)
	revL:SetAttribute("IsReverseLight", true)
	weld(chassis, revL)

	-- 4 Tarafli Alt Neon Kiti (Tum araclarda aktif!)
	local activeNeonCol = neonDef.enabled and neonDef.color or (carDef.accentColor or Color3.fromRGB(0, 238, 255))
	if cfg.neon ~= "neon_off" then
		addCarNeonKit(chassis, visualFolder, bodySize, bodyY - bodySize.Y * 0.36, activeNeonCol, isPreview)
	end

	-- On & Arka Ozel Plaka
	local plateText = tostring(cfg.plate or "STUTTGRT"):sub(1, 8)
	for _, spec in ipairs({ { name = "LicensePlateRear", z = bodySize.Z * 0.515, face = Enum.NormalId.Back, y = bodyY - 0.28 }, { name = "LicensePlateFront", z = -bodySize.Z * 0.535, face = Enum.NormalId.Front, y = bodyY - 0.30 } }) do
		local platePart = makePart(spec.name, Vector3.new(2.2, 0.56, 0.10), chassis.CFrame * CFrame.new(0, spec.y, spec.z), Color3.fromRGB(242, 245, 250), Enum.Material.SmoothPlastic, visualFolder)
		weld(chassis, platePart)
		if not isPreview or spec.name == "LicensePlateRear" then
			local sgui = Instance.new("SurfaceGui")
			sgui.Face = spec.face
			sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sgui.PixelsPerStud = 60
			sgui.Parent = platePart
			local plbl = Instance.new("TextLabel")
			plbl.Name = "PlateText"
			plbl.Size = UDim2.fromScale(1, 1)
			plbl.BackgroundTransparency = 1
			plbl.Text = plateText
			plbl.TextColor3 = Color3.fromRGB(16, 18, 28)
			plbl.Font = Enum.Font.GothamBlack
			plbl.TextScaled = true
			plbl.Parent = sgui
		end
	end

	-- Otantik Fabrika Porsche Kanadi veya Secili Ozel Spoyler
	buildPorscheWing(visualFolder, chassis, spoilerDef, carDef.stockWing, bodySize, paintColor, trimColor, bodyY + bodySize.Y * 0.28)

	-- =========================================================
	-- 5. EGZOZ KONUMLANDIRMA (918 Ustten Alev Egzozu / GT3 Merkez Cift / Turbo Yan Cift!)
	-- =========================================================
	local isTopPipes = (carDef.bodyStyle == "hyper_918")
	local isCenterExhaust = (isGT3RS or carDef.bodyStyle == "mid_718" or carDef.bodyStyle == "spyder_718" or carDef.bodyStyle == "carrera_gt" or carDef.bodyStyle == "speedster_356")

	for _, side in ipairs({ -1, 1 }) do
		local tipCF: CFrame
		if isTopPipes then
			-- 918 Spyder ikonik motor kapagi ustunden yukari alev kusan egzozlar!
			tipCF = chassis.CFrame * CFrame.new(side * 0.72, bodyY + bodySize.Y * 0.42, bodySize.Z * 0.18) * CFrame.Angles(math.rad(-35), 0, math.pi * 0.5)
		elseif isCenterExhaust then
			-- Porsche GT3 / GT4 / Carrera GT merkez ikiz titanyum egzoz!
			local exY = (carDef.bodyStyle == "carrera_gt") and (bodyY + 0.04) or (bodyY - bodySize.Y * 0.27)
			tipCF = chassis.CFrame * CFrame.new(side * 0.46, exY, bodySize.Z * 0.52) * CFrame.Angles(0, math.pi * 0.5, 0)
		else
			tipCF = chassis.CFrame * CFrame.new(side * (bodySize.X * 0.30), bodyY - bodySize.Y * 0.27, bodySize.Z * 0.52) * CFrame.Angles(0, math.pi * 0.5, 0)
		end

		local tip = makePart(
			"ExhaustTip",
			Vector3.new(0.95, 0.54, 0.54),
			tipCF,
			Color3.fromRGB(148, 174, 228),
			Enum.Material.Metal,
			visualFolder
		)
		local _stip = tip :: Part
		_stip.Shape = Enum.PartType.Cylinder
		weld(chassis, tip)

		if not isPreview and carDef.bodyStyle ~= "taycan" then
			local att = Instance.new("Attachment")
			att.Name = "FlameAtt"
			att.Position = Vector3.new(-0.54, 0, 0)
			att.Parent = tip

			local flame = Instance.new("ParticleEmitter")
			flame.Name = "ExhaustFlame"
			flame.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, flameDef.color1),
				ColorSequenceKeypoint.new(0.5, flameDef.color2),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 10, 10)),
			})
			flame.LightEmission = 1
			flame.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.48),
				NumberSequenceKeypoint.new(1, 0.04),
			})
			flame.Lifetime = NumberRange.new(0.08, 0.15)
			flame.Speed = NumberRange.new(10, 18)
			flame.EmissionDirection = Enum.NormalId.Left
			flame.Rate = 0
			flame.Enabled = true
			flame.Parent = att
		end
	end

	-- 4 Kose Suspansiyon & Porsche Fuchs / Center-Lock Tekerlek Grubu (Arka iz genisligi onden genis!)
	local wheelRadius = 1.52
	local wxFront = bodySize.X * 0.46 + wheelOffset
	local wxRear = bodySize.X * 0.49 + wheelOffset + extraFlare * 0.28
	local wzFront = -bodySize.Z * 0.31
	local wzRear = bodySize.Z * 0.31
	local wy = -0.34

	local wheelSpecs = {
		{ name = "FL", pos = Vector3.new(-wxFront, wy, wzFront), front = true, left = true },
		{ name = "FR", pos = Vector3.new(wxFront, wy, wzFront), front = true, left = false },
		{ name = "RL", pos = Vector3.new(-wxRear, wy, wzRear), front = false, left = true },
		{ name = "RR", pos = Vector3.new(wxRear, wy, wzRear), front = false, left = false },
	}

	for _, spec in ipairs(wheelSpecs) do
		if not isPreview then
			local att = Instance.new("Attachment")
			att.Name = "SuspAtt_" .. spec.name
			att.Position = Vector3.new(spec.pos.X, 0.25, spec.pos.Z)
			att.Parent = chassis
		end
		addWheelAssembly(chassis, wheelFolder, spec.name, spec.pos, wheelRadius, rimDef, camber, spec.front, spec.left, smokeDef, caliperColor, extraFlare * 0.25, isPreview)
	end
	end -- end if not usePremadeMesh

	-- Odakli LED Fener Far + Arka Kirmizi LED Stop Isigi (Hem hazir MeshPart hem yedek govdelerde aktif!)
	addLongRangeHeadlightRig(chassis, visualFolder, bodySize.Z, isPreview)
	addRearBrakeLightRig(chassis, visualFolder, bodySize.Z, bodyY + 0.18, isPreview)

	-- Surucu Koltugu + ProximityPrompt + 3D Yuzey-Uyumlu NFS Drift Constraint'leri + Sesler
	if not isPreview then
		local seat = Instance.new("VehicleSeat")
		seat.Name = "DriveSeat"
		seat.Size = Vector3.new(2.2, 0.6, 2.2)
		seat.Transparency = 1
		seat.CanCollide = false
		seat.HeadsUpDisplay = false
		seat.MaxSpeed = carDef.stats.topSpeed
		seat.Torque = 0
		seat.TurnSpeed = 0
		seat.CFrame = chassis.CFrame * CFrame.new(-bodySize.X * 0.21, -0.42 + rideHeight * 0.5, -0.15)
		seat.Parent = model
		weld(chassis, seat)

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "EnterCarPrompt"
		prompt.ActionText = "Araca Bin"
		prompt.ObjectText = carDef.name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0
		prompt.Parent = seat

		-- A-Chassis 1.7 Cok-Katmanli Gercek Porsche Ses Motoru (6 farkli motor karakteri!)
		local familyKey = (soundDef and soundDef.familyOverride) or (carDef.engine and carDef.engine.soundFamily) or "gt3_flat6"
		local bank = ModCatalog.PORSCHE_SOUND_BANKS[familyKey] or ModCatalog.PORSCHE_SOUND_BANKS.gt3_flat6
		model:SetAttribute("SoundFamily", familyKey)
		model:SetAttribute("CarPitchOffset", 0.92 + ((tonumber(carDef.stats.topSpeed) or 120) - 104) / 64 * 0.20)

		local bLow = bank.lowEq or 2
		local bMid = bank.midEq or 1
		local bHigh = bank.highEq or 0

		local function makeLoopSound(sName: string, sId: string, rollOff: number, lowG: number, midG: number, highG: number): Sound
			local s = Instance.new("Sound")
			s.Name = sName
			s.SoundId = sId
			s.Looped = true
			s.Volume = 0
			s.PlaybackSpeed = 1.0
			s.RollOffMaxDistance = rollOff
			s.Parent = chassis
			local eq = Instance.new("EqualizerSoundEffect")
			eq.Name = "ToneEQ"
			eq.LowGain = lowG
			eq.MidGain = midG
			eq.HighGain = highG
			eq.Parent = s
			return s
		end

		-- 1) Gercek Porsche Mars / Calistirma Sesi
		local ign = Instance.new("Sound")
		ign.Name = "IGN_Startup"
		ign.SoundId = bank.startupId
		ign.Looped = false
		ign.Volume = 0.34
		ign.PlaybackSpeed = 1.0
		ign.RollOffMaxDistance = 95
		ign.Parent = chassis

		-- 2) 5 Capraz-Gecisli Gercek Porsche RPM & Kompresyon Bandi (Idle -> LowMid -> High -> Redline + Offload Decel)
		makeLoopSound("ENG_Idle", bank.idleId, 95, bLow + 2, bMid, bHigh - 4)
		makeLoopSound("ENG_LowMid", bank.lowMidId, 115, bLow + 1, bMid, bHigh - 2)
		makeLoopSound("ENG_High", bank.highId, 130, bLow, bMid + 1, bHigh + 1)
		makeLoopSound("ENG_Redline", bank.redlineId, 140, bLow - 1, bMid + 2, bHigh + 3)
		makeLoopSound("ENG_Offload", bank.offloadId, 110, bLow + 2, bMid - 1, bHigh - 5)

		-- 3) Gercek Turbo Spool Isligi + Blow-Off Valve + Mekanik PDK/Manuel Vites Gecis Sesi
		makeLoopSound("TUR_Spool", "rbxassetid://123158775634633", 90, -4, 1, 2)

		local bov = Instance.new("Sound")
		bov.Name = "BOV_Sound"
		bov.SoundId = "rbxassetid://84204591480604"
		bov.Volume = 0.16
		bov.PlaybackSpeed = 1.05
		bov.RollOffMaxDistance = 75
		bov.Parent = chassis

		local shiftSnd = Instance.new("Sound")
		shiftSnd.Name = "GearShiftSound"
		shiftSnd.SoundId = "rbxassetid://115081054169943"
		shiftSnd.Volume = 0.24
		shiftSnd.PlaybackSpeed = 1.05
		shiftSnd.RollOffMaxDistance = 65
		shiftSnd.Parent = chassis

		-- 4) Asfalt Lastik Kayma, Cok Nadir Egzoz Homurtusu ve Korna
		makeLoopSound("TireScreechSound", "rbxassetid://9113661499", 85, 1, -2, -9)

		local pop = Instance.new("Sound")
		pop.Name = "PopBangSound"
		pop.SoundId = "rbxassetid://9113418457"
		pop.Volume = soundDef.popVolume or 0.04
		pop.PlaybackSpeed = 0.80
		pop.RollOffMaxDistance = 65
		pop.Parent = chassis

		local popEq = Instance.new("EqualizerSoundEffect")
		popEq.LowGain = 6
		popEq.MidGain = -4
		popEq.HighGain = -16
		popEq.Parent = pop

		local horn = Instance.new("Sound")
		horn.Name = "HornSound"
		horn.SoundId = "rbxassetid://9120303340"
		horn.Volume = 0.38
		horn.PlaybackSpeed = 1.0
		horn.RollOffMaxDistance = 105
		horn.Parent = chassis

		-- 3D Yuzey-Uyumlu NFS Drift & Yol Miknatisi Constraint'leri (Yokuslara takilmaz, takla atmaz!)
		local driveAtt = Instance.new("Attachment")
		driveAtt.Name = "DriveAtt"
		driveAtt.Parent = chassis

		local linVel = Instance.new("LinearVelocity")
		linVel.Name = "DriftVelocity"
		linVel.Attachment0 = driveAtt
		linVel.RelativeTo = Enum.ActuatorRelativeTo.World
		linVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		linVel.VectorVelocity = Vector3.zero
		linVel.MaxForce = 0
		linVel.Enabled = true
		linVel.Parent = chassis

		local bodyAlign = Instance.new("AlignOrientation")
		bodyAlign.Name = "BodyAlign"
		bodyAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
		bodyAlign.Attachment0 = driveAtt
		bodyAlign.CFrame = spawnCF - spawnCF.Position
		bodyAlign.Responsiveness = 42
		bodyAlign.MaxTorque = 0
		bodyAlign.Enabled = true
		bodyAlign.Parent = chassis
	else
		chassis.Anchored = true
	end

	-- Arac ustu cok kucuk, sade isim etiketi (Sadece yakindaki diger oyuncularda gorunur, ekrani kaplamaz)
	if ownerName and not isPreview then
		local bb = Instance.new("BillboardGui")
		bb.Name = "OwnerTag"
		bb.Size = UDim2.fromOffset(82, 16)
		bb.StudsOffset = Vector3.new(0, bodyY + bodySize.Y + 0.9, 0)
		bb.MaxDistance = 52
		bb.AlwaysOnTop = false
		bb.Parent = chassis

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = ownerName
		lbl.TextColor3 = Color3.fromRGB(228, 234, 246)
		lbl.TextStrokeTransparency = 0.55
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 10
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Parent = bb
	end

	return model
end

return CarBuilder
