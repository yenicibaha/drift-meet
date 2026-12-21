--!strict
-- WorldBuilder.luau: Gercek Hazir Roblox 3D Pist Yukleyici (.rbxm / PremadeMaps) + BLUR Arcade Racing Neon Power-Up & Sektor Sistemi!
-- 1) Istanbul Park GP, Interlagos, The Thermal Club, Red Bull Ring, Nurburgring GP ve Utah Motorsports hazir 3D haritalarini yukler.
-- 2) Harita asfaltina otomatik Raycast ile BLUR 3'lu Neon Guc Ikonlarini (⚡ SURGE, 💥 SHUNT, 🟠 BARGE, 🛡️ SHIELD) ve Duvarsiz Sektor Cizgilerini yerlestirir.
-- 3) Yuksek rakimda (Y=3800) izole 3D BLUR Holografik Porsche Lobi Garajini kurar.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

local WorldBuilder = {}

WorldBuilder.LOBBY_ORIGIN = Vector3.new(0, 3800, 12000)
WorldBuilder.LOBBY_PODIUM_CF = CFrame.new(0, 3801.65, 12000) * CFrame.Angles(0, math.rad(28), 0)

WorldBuilder.ApexZones = {} :: { { id: number, part: BasePart, name: string, reward: number } }
WorldBuilder.Checkpoints = {} :: { { index: number, isFinish: boolean, pos: Vector3, tangent: Vector3, halfWidth: number, strip: BasePart } }
WorldBuilder.SpeedTraps = {} :: { { id: number, part: BasePart, name: string } }
WorldBuilder.LeaderboardLabels = {} :: { [string]: TextLabel }
WorldBuilder.ShowroomModels = {} :: { Model }

local BLUR_KINDS = {
	{ kind = "SURGE", icon = "⚡", label = "SURGE", color = Color3.fromRGB(0, 238, 255) },
	{ kind = "SHUNT", icon = "💥", label = "SHUNT", color = Color3.fromRGB(255, 42, 118) },
	{ kind = "BARGE", icon = "🟠", label = "BARGE", color = Color3.fromRGB(255, 164, 24) },
	{ kind = "SHIELD", icon = "🛡️", label = "SHIELD", color = Color3.fromRGB(56, 255, 168) },
}

local function makeBlock(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeHoloBanner(text: string, subText: string, cf: CFrame, size: Vector3, bgColor: Color3, accentColor: Color3, parent: Instance): Part
	local board = makeBlock("BlurBanner", size, cf, bgColor, Enum.Material.Glass, parent)
	board.Transparency = 0.25
	board.CanCollide = false
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 0
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 32
		sg.Parent = board

		local top = Instance.new("TextLabel")
		top.Size = UDim2.fromScale(1, 0.62)
		top.BackgroundTransparency = 1
		top.Text = text
		top.TextColor3 = accentColor
		top.Font = Enum.Font.GothamBlack
		top.TextScaled = true
		top.Parent = sg

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.fromScale(1, 0.36)
		sub.Position = UDim2.fromScale(0, 0.62)
		sub.BackgroundTransparency = 1
		sub.Text = subText
		sub.TextColor3 = Color3.fromRGB(235, 245, 255)
		sub.Font = Enum.Font.GothamBold
		sub.TextScaled = true
		sub.Parent = sg
	end
	return board
end

-- Saf Neon Gece Yarisi Atmosferi (Beyaz projektor yok — pist dogrudan neonlarla aydinlanir!)
local function setupBlurLighting(clockTime: number, accentCol: Color3)
	Lighting.ClockTime = math.clamp(clockTime or 22.4, 21.4, 23.6)
	Lighting.Brightness = 0.65
	Lighting.Ambient = Color3.fromRGB(28, 34, 62)
	Lighting.OutdoorAmbient = Color3.fromRGB(38, 46, 78)
	Lighting.ExposureCompensation = -0.08
	Lighting.ColorShift_Top = Color3.fromRGB(30, 38, 82)
	Lighting.ColorShift_Bottom = accentCol:Lerp(Color3.fromRGB(18, 16, 38), 0.65)
	Lighting.FogColor = Color3.fromRGB(8, 11, 24)
	Lighting.FogStart = 420
	Lighting.FogEnd = 2400
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.42
	Lighting.EnvironmentSpecularScale = 0.80

	local bloom = Lighting:FindFirstChild("DriftBloom") :: BloomEffect?
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "DriftBloom"
		bloom.Parent = Lighting
	end
	if bloom then
		bloom.Intensity = 0.48
		bloom.Size = 20
		bloom.Threshold = 1.08
	end

	local cc = Lighting:FindFirstChild("DriftColorCorrection") :: ColorCorrectionEffect?
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DriftColorCorrection"
		cc.Parent = Lighting
	end
	if cc then
		cc.Saturation = 0.28
		cc.Contrast = 0.12
		cc.Brightness = -0.02
		cc.TintColor = Color3.fromRGB(236, 242, 255)
	end
end

-- Pist Ustunden Gecen Neon Aydinlatma Kemeri (Beyaz ampul yerine renkli neon + yumusak sabit neon isik!)
local function buildTrackNeonArch(pos: Vector3, fwdDir: Vector3, rightDir: Vector3, halfWidth: number, archColor: Color3, parent: Instance)
	local span = math.clamp(halfWidth * 1.92, 46, 68)
	local archHeight = 20
	local segCF = CFrame.fromMatrix(pos, rightDir, Vector3.new(0, 1, 0), -fwdDir)

	for _, side in ipairs({ -1, 1 }) do
		local x = side * (span * 0.5)
		local col = makeBlock("NeonArchPillar", Vector3.new(1.0, archHeight, 1.0), segCF * CFrame.new(x, archHeight * 0.5, 0), Color3.fromRGB(20, 24, 38), Enum.Material.Metal, parent)
		col.CanCollide = false
		col.CastShadow = false

		local tube = makeBlock("NeonArchTube", Vector3.new(0.45, archHeight - 1.5, 0.45), segCF * CFrame.new(x - side * 0.55, archHeight * 0.5, 0), archColor, Enum.Material.Neon, parent)
		tube.CanCollide = false
		tube.CastShadow = false
	end

	local crossBar = makeBlock("NeonArchBar", Vector3.new(span + 1.0, 0.9, 1.0), segCF * CFrame.new(0, archHeight, 0), Color3.fromRGB(20, 24, 38), Enum.Material.Metal, parent)
	crossBar.CanCollide = false
	crossBar.CastShadow = false

	local glowBar = makeBlock("NeonArchGlow", Vector3.new(span - 0.6, 0.48, 0.72), segCF * CFrame.new(0, archHeight - 0.58, 0), archColor, Enum.Material.Neon, parent)
	glowBar.CanCollide = false
	glowBar.CastShadow = false

	-- Tek merkezli yumusak NEON isik kaynagi (az isik -> arac farlarinda SIFIR titresim!)
	local pl = Instance.new("PointLight")
	pl.Color = archColor
	pl.Brightness = 0.90
	pl.Range = 72
	pl.Shadows = false
	pl.Parent = glowBar
end

-- Pist Boyunca KESINTISIZ Cift Renkli Neon Serit Raylari ve Isaret Direkleri (PointLight yok -> FPS dostu!)
local function buildTrackNeonGuides(nodes: { RoadNetwork.SplineNode }, clonedTrack: Instance, accentColor: Color3, parent: Instance)
	local secondaryColor = (accentColor.G > 0.6 and accentColor.B > 0.6)
		and Color3.fromRGB(255, 42, 128)
		or Color3.fromRGB(0, 238, 255)
	local total = #nodes
	if total < 4 then
		return
	end
	local step = math.max(1, math.floor(total / 72))
	local leftPts: { Vector3 } = {}
	local rightPts: { Vector3 } = {}
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { clonedTrack }

	for i = 1, total, step do
		local nd = nodes[i]
		local fwd = Vector3.new(nd.tangent.X, 0, nd.tangent.Z)
		if fwd.Magnitude < 0.05 then
			continue
		end
		fwd = fwd.Unit
		local right = fwd:Cross(Vector3.new(0, 1, 0)).Unit
		local edgeOff = math.clamp((nd.halfWidth or 32) * 0.85, 22, 34)
		for sideIdx, side in ipairs({ -1, 1 }) do
			local rawPt = nd.pos + right * (side * edgeOff)
			local hitPos: Vector3? = nil
			pcall(function()
				local hit = workspace:Raycast(rawPt + Vector3.new(0, 18, 0), Vector3.new(0, -56, 0), rp)
				if hit and hit.Normal.Y > 0.65 then
					hitPos = hit.Position
				end
			end)
			local finalPt = (hitPos or rawPt) + Vector3.new(0, 0.28, 0)
			if sideIdx == 1 then
				table.insert(leftPts, finalPt)
			else
				table.insert(rightPts, finalPt)
			end
		end
	end

	local function buildContinuousRibbon(pts: { Vector3 }, col: Color3, sideSign: number)
		local n = #pts
		if n < 2 then
			return
		end
		for i = 1, n do
			local p0 = pts[i]
			local p1 = pts[(i % n) + 1]
			local span = p1 - p0
			local len = span.Magnitude
			-- Asiri uzun sicramalari (kesik dosya vb.) atla ki havada serit olusmasin
			if len >= 2 and len <= 220 then
				local mid = (p0 + p1) * 0.5
				local segCF = CFrame.lookAt(mid, p1)
				local rail = makeBlock("TrackNeonStrip", Vector3.new(0.88, 0.34, len + 0.6), segCF, col, Enum.Material.Neon, parent)
				rail.CanCollide = false
				rail.CastShadow = false
				rail.Transparency = 0.04
				if i % 4 == 0 then
					local pylon = makeBlock("TrackNeonPylon", Vector3.new(0.46, 5.2, 0.46), CFrame.new(p0 + Vector3.new(sideSign * 0.9, 2.6, 0)), col, Enum.Material.Neon, parent)
					pylon.CanCollide = false
					pylon.CastShadow = false
				end
			end
		end
	end

	buildContinuousRibbon(leftPts, accentColor, -1)
	buildContinuousRibbon(rightPts, secondaryColor, 1)
end

-- 3D BLUR Holografik Porsche Lobi Studyosu (Izole Y=3800 Rakimda)
local function buildLobbyStudio(world: Instance)
	if world:FindFirstChild("LobbyGarageStudio") then
		return
	end
	local lobby = Instance.new("Folder")
	lobby.Name = "LobbyGarageStudio"
	lobby.Parent = world

	local o = WorldBuilder.LOBBY_ORIGIN
	local floor = makeBlock("StudioFloor", Vector3.new(110, 2, 110), CFrame.new(o + Vector3.new(0, -1, 0)), Color3.fromRGB(10, 13, 22), Enum.Material.SmoothPlastic, lobby)
	floor.Reflectance = 0.34

	makeBlock("StudioCeiling", Vector3.new(110, 2, 110), CFrame.new(o + Vector3.new(0, 24, 0)), Color3.fromRGB(8, 10, 18), Enum.Material.SmoothPlastic, lobby)
	makeBlock("StudioWallBack", Vector3.new(110, 26, 2), CFrame.new(o + Vector3.new(0, 12, -54)), Color3.fromRGB(11, 14, 24), Enum.Material.SmoothPlastic, lobby)
	makeBlock("StudioWallFront", Vector3.new(110, 26, 2), CFrame.new(o + Vector3.new(0, 12, 54)), Color3.fromRGB(11, 14, 24), Enum.Material.SmoothPlastic, lobby)
	makeBlock("StudioWallLeft", Vector3.new(2, 26, 110), CFrame.new(o + Vector3.new(-54, 12, 0)), Color3.fromRGB(11, 14, 24), Enum.Material.SmoothPlastic, lobby)
	makeBlock("StudioWallRight", Vector3.new(2, 26, 110), CFrame.new(o + Vector3.new(54, 12, 0)), Color3.fromRGB(11, 14, 24), Enum.Material.SmoothPlastic, lobby)

	-- BLUR Dairesel Podyum + Cift Renkli (Cyan & Magenta) Neon Halkalar
	local podium = makeBlock("TurntableDisk", Vector3.new(1.1, 24, 24), CFrame.new(o + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(16, 20, 32), Enum.Material.Metal, lobby)
	podium.Shape = Enum.PartType.Cylinder
	podium.Reflectance = 0.28

	local ringCyan = makeBlock("BlurCyanRing", Vector3.new(0.24, 25.4, 25.4), CFrame.new(o + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(0, 238, 255), Enum.Material.Neon, lobby)
	ringCyan.Shape = Enum.PartType.Cylinder
	ringCyan.CanCollide = false

	local ringPink = makeBlock("BlurPinkRing", Vector3.new(0.16, 30.0, 30.0), CFrame.new(o + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 42, 118), Enum.Material.Neon, lobby)
	ringPink.Shape = Enum.PartType.Cylinder
	ringPink.CanCollide = false

	-- BLUR Yan Duvar & Tavan Holografik Isik Kaburgalari (Hem ultra-sik Blur atmosferi hem zengin 3D detay!)
	for i = -44, 44, 4 do
		local col = (i % 8 == 0) and Color3.fromRGB(0, 238, 255) or Color3.fromRGB(255, 42, 118)
		local ribL = makeBlock("BlurWallRibL", Vector3.new(0.35, 18, 0.45), CFrame.new(o + Vector3.new(-52.6, 10, i)), col, Enum.Material.Neon, lobby)
		ribL.CanCollide = false
		local ribR = makeBlock("BlurWallRibR", Vector3.new(0.35, 18, 0.45), CFrame.new(o + Vector3.new(52.6, 10, i)), col, Enum.Material.Neon, lobby)
		ribR.CanCollide = false
		local ceilFin = makeBlock("StudioCeilingFin", Vector3.new(72, 0.45, 0.55), CFrame.new(o + Vector3.new(0, 22.4, i)), Color3.fromRGB(22, 28, 44), Enum.Material.Metal, lobby)
		ceilFin.CanCollide = false
	end

	for x = -36, 36, 6 do
		for z = -36, 36, 6 do
			if (x * x + z * z) > 235 then
				local tile = makeBlock("FloorGridTile", Vector3.new(5.4, 0.08, 5.4), CFrame.new(o + Vector3.new(x, 0.02, z)), Color3.fromRGB(14, 18, 30), Enum.Material.Glass, lobby)
				tile.Reflectance = 0.20
				tile.CanCollide = false
			end
		end
	end

	for _, xOff in ipairs({ -11, 0, 11 }) do
		local strip = makeBlock("StudioSoftbox", Vector3.new(2.0, 0.35, 38), CFrame.new(o + Vector3.new(xOff, 21.8, 0)), Color3.fromRGB(228, 240, 255), Enum.Material.Neon, lobby)
		strip.CanCollide = false
		strip.CastShadow = false
		local sl = Instance.new("PointLight")
		sl.Color = Color3.fromRGB(224, 238, 255)
		sl.Brightness = (xOff == 0) and 1.85 or 1.35
		sl.Range = 60
		sl.Shadows = (xOff == 0)
		sl.Parent = strip
	end

	makeHoloBanner(
		"BLUR × PORSCHE • GARAGE",
		"ISTANBUL PARK  •  INTERLAGOS  •  NURBURGRING  •  THERMAL CLUB",
		CFrame.new(o + Vector3.new(0, 12.5, -52.2)),
		Vector3.new(46, 6.0, 0.5),
		Color3.fromRGB(10, 14, 24),
		Color3.fromRGB(0, 238, 255),
		lobby
	)

	local sp = Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Size = Vector3.new(10, 1, 10)
	sp.CFrame = CFrame.new(o + Vector3.new(0, 0.5, 36))
	sp.Anchored = true
	sp.Neutral = true
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Parent = lobby
end

local function snapToPremadeRoad(trackRoot: Instance?, approxPos: Vector3): Vector3
	if not trackRoot or typeof(workspace.Raycast) ~= "function" then
		return approxPos
	end
	local ok, hitPos = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { trackRoot }
		-- Once dogrudan asfalt seviyesinin hemen ustunden tara (kopru/tabela ustune oturmasin!)
		local hit = workspace:Raycast(approxPos + Vector3.new(0, 18, 0), Vector3.new(0, -56, 0), rp)
		if hit and hit.Normal.Y > 0.65 then
			return hit.Position
		end
		hit = workspace:Raycast(approxPos + Vector3.new(0, 120, 0), Vector3.new(0, -320, 0), rp)
		if hit and hit.Normal.Y > 0.65 then
			return hit.Position
		end
		return nil
	end)
	if ok and typeof(hitPos) == "Vector3" then
		return hitPos
	end
	return approxPos
end

-- Hazir .rbxm Haritasindaki Tum Parcalari Sabitle, Mevcut Isiklari Dengeli Ac ve Yabanci Script/Spawnlari Devre Disi Birak
local function sanitizePremadeTrack(trackRoot: Instance)
	for _, d in ipairs(trackRoot:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Camera") or d:IsA("ClickDetector") then
			d:Destroy()
		elseif d:IsA("SpawnLocation") then
			d.Enabled = false
			d.Anchored = true
		elseif d:IsA("Light") then
			d.Enabled = true
			d.Shadows = false
			if d.Brightness > 1.5 then
				d.Brightness = 1.5
			end
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
end

-- BLUR Yol Ustu Parlayan Holografik Power-Up Ikonu (⚡ SURGE / 💥 SHUNT / 🟠 BARGE / 🛡️ SHIELD)
local function buildBlurPowerupPad(pos: Vector3, spec: any, parent: Instance)
	local pad = makeBlock(
		"BlurPad_" .. spec.kind,
		Vector3.new(5.2, 5.2, 1.0),
		CFrame.new(pos + Vector3.new(0, 3.4, 0)) * CFrame.Angles(0, math.rad(25), math.rad(45)),
		spec.color,
		Enum.Material.Neon,
		parent
	)
	pad.Transparency = 0.08
	pad.CanCollide = false
	pad:SetAttribute("BlurKind", spec.kind)

	local glowRing = makeBlock(
		"BlurGroundRing",
		Vector3.new(0.18, 7.5, 7.5),
		CFrame.new(pos + Vector3.new(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		spec.color,
		Enum.Material.Neon,
		pad
	)
	glowRing.Shape = Enum.PartType.Cylinder
	glowRing.Transparency = 0.25
	glowRing.CanCollide = false

	local bb = Instance.new("BillboardGui")
	bb.Name = "BlurIconTag"
	bb.Size = UDim2.fromOffset(74, 38)
	bb.StudsOffset = Vector3.new(0, 3.6, 0)
	bb.MaxDistance = 340
	bb.LightInfluence = 0
	bb.Parent = pad

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = spec.icon .. " " .. spec.label
	lbl.TextColor3 = spec.color
	lbl.TextStrokeTransparency = 0.25
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 14
	lbl.Parent = bb
end

local function buildBlurSectorCheckpoint(cp: RoadNetwork.CheckpointDef, snappedPos: Vector3, accentColor: Color3, roundLabel: string, trackName: string, parent: Instance)
	local fwd = Vector3.new(cp.tangent.X, 0, cp.tangent.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(-1, 0, 0)
	local right = fwd:Cross(Vector3.new(0, 1, 0)).Unit
	local segCF = CFrame.fromMatrix(snappedPos, right, Vector3.new(0, 1, 0), -fwd)
	local width = cp.halfWidth * 2
	local cpColor = cp.isFinish and Color3.fromRGB(255, 212, 46) or accentColor

	local strip = makeBlock(
		"CheckpointStrip_" .. tostring(cp.index),
		Vector3.new(width * 0.85, 0.14, cp.isFinish and 3.2 or 1.4),
		segCF * CFrame.new(0, 0.10, 0),
		cpColor,
		Enum.Material.Neon,
		parent
	)
	strip.Transparency = cp.isFinish and 0.05 or 0.30
	strip.CanCollide = false
	strip:SetAttribute("CheckpointIndex", cp.index)

	if cp.isFinish then
		for _, side in ipairs({ -1, 1 }) do
			local pylon = makeBlock("BlurFinishPylon", Vector3.new(2.0, 22, 2.0), segCF * CFrame.new(side * 26, 11, 0), cpColor, Enum.Material.Neon, parent)
			pylon.Transparency = 0.15
			pylon.CanCollide = false
		end
		makeHoloBanner(
			roundLabel .. "  •  START / FINISH",
			string.upper(trackName),
			segCF * CFrame.new(0, 22.5, 0),
			Vector3.new(54, 5.0, 1.0),
			Color3.fromRGB(10, 14, 24),
			accentColor,
			parent
		)
	end

	table.insert(WorldBuilder.Checkpoints, {
		index = cp.index,
		isFinish = cp.isFinish,
		pos = snappedPos,
		tangent = fwd,
		halfWidth = cp.halfWidth,
		strip = strip,
	})
end

function WorldBuilder.buildDailyMap(mapIdOverride: string?)
	local world = workspace:FindFirstChild("DriftWorld")
	if not world then
		return
	end

	local targetDef = (mapIdOverride and RoadNetwork.MAPS_BY_ID[mapIdOverride]) or RoadNetwork.getActiveMapDef()
	RoadNetwork.setActiveMapId(targetDef.id)
	pcall(function()
		workspace:SetAttribute("ActiveMapId", targetDef.id)
		workspace:SetAttribute("ActiveMapName", targetDef.name)
	end)
	setupBlurLighting(targetDef.clockTime, targetDef.accentColor)

	local expectedFolderName = "DailyMap_" .. targetDef.id
	for _, ch in ipairs(world:GetChildren()) do
		if string.sub(ch.Name, 1, 9) == "DailyMap_" and ch.Name ~= expectedFolderName then
			ch:Destroy()
		end
	end

	table.clear(WorldBuilder.Checkpoints)
	table.clear(WorldBuilder.ApexZones)
	table.clear(WorldBuilder.SpeedTraps)

	local existingMap = world:FindFirstChild(expectedFolderName)
	if existingMap then
		existingMap:Destroy()
	end

	local mapFolder = Instance.new("Folder")
	mapFolder.Name = expectedFolderName
	mapFolder.Parent = world

	-- 1) ReplicatedStorage.PremadeMaps Icinden Gercek Hazir 3D Roblox Haritasini Klonla!
	local premadeContainer = ReplicatedStorage:FindFirstChild("PremadeMaps")
	local premadeTemplate = premadeContainer and premadeContainer:FindFirstChild(targetDef.premadeModelName)
	local clonedTrack: Instance? = nil
	if premadeTemplate then
		local clone = premadeTemplate:Clone()
		clone.Name = "PremadeTrackModel"
		sanitizePremadeTrack(clone)
		clone.Parent = mapFolder
		clonedTrack = clone
	end

	-- Offline bake asamasinda PremadeMaps yoksa bos kalmamasi icin return et
	if not clonedTrack then
		return
	end

	local judgeFolder = Instance.new("Folder")
	judgeFolder.Name = "FD_JudgingZones"
	judgeFolder.Parent = mapFolder

	local powerupFolder = Instance.new("Folder")
	powerupFolder.Name = "BlurPowerupPickups"
	powerupFolder.Parent = mapFolder

	local nodes = RoadNetwork.Tracks[targetDef.id]
	local cpDefs = RoadNetwork.Checkpoints[targetDef.id]
	local jZones = RoadNetwork.JudgingZones[targetDef.id]

	-- 2) 10 Duvarsiz Sektor Checkpoint'ini Gercek Hazir Asfalt Yuksekligine Raycast ile Oturt + Gece Neon Kuleleri ve Kenar Raylari!
	local lightFolder = Instance.new("Folder")
	lightFolder.Name = "TrackLights"
	lightFolder.Parent = mapFolder

	local altNeonColor = (targetDef.accentColor.G > 0.6 and targetDef.accentColor.B > 0.6)
		and Color3.fromRGB(255, 42, 128)
		or Color3.fromRGB(0, 238, 255)
	for idx, cp in ipairs(cpDefs) do
		local snapped = snapToPremadeRoad(clonedTrack, cp.pos)
		cp.pos = snapped
		buildBlurSectorCheckpoint(cp, snapped, targetDef.accentColor, targetDef.roundLabel, targetDef.name, judgeFolder)
		local fFlat = Vector3.new(cp.tangent.X, 0, cp.tangent.Z)
		fFlat = (fFlat.Magnitude > 0.05) and fFlat.Unit or Vector3.new(-1, 0, 0)
		local rFlat = fFlat:Cross(Vector3.new(0, 1, 0)).Unit
		local archCol = (idx % 2 == 1) and targetDef.accentColor or altNeonColor
		buildTrackNeonArch(snapped, fFlat, rFlat, cp.halfWidth or 32, archCol, lightFolder)
	end

	-- Tum pist boyunca cift renkli performans dostu Neon kenar seritleri & isaret direkleri
	local neonFolder = Instance.new("Folder")
	neonFolder.Name = "TrackNeonGuides"
	neonFolder.Parent = mapFolder
	buildTrackNeonGuides(nodes, clonedTrack, targetDef.accentColor, neonFolder)

	-- 3) Pist Boyunca 14 Noktaya BLUR 3'lu Neon Holografik Power-Up Seritleri Yerlestir!
	local rowCount = 14
	for r = 1, rowCount do
		local nIdx = math.clamp(math.floor(((r - 0.5) / rowCount) * #nodes), 1, #nodes)
		local nd = nodes[nIdx]
		local rightFlat = Vector3.new(nd.right.X, 0, nd.right.Z)
		rightFlat = (rightFlat.Magnitude > 0.05) and rightFlat.Unit or Vector3.new(1, 0, 0)
		for laneIdx, laneOffset in ipairs({ -13, 0, 13 }) do
			local spec = BLUR_KINDS[((r + laneIdx - 1) % #BLUR_KINDS) + 1]
			local rawPt = nd.pos + rightFlat * laneOffset
			local roadPt = snapToPremadeRoad(clonedTrack, rawPt)
			buildBlurPowerupPad(roadPt, spec, powerupFolder)
		end
	end

	-- 4) 5 BLUR Fan / Drift Bolgesi
	for _, jz in ipairs(jZones) do
		local snapped = snapToPremadeRoad(clonedTrack, jz.centerPos)
		local sensor = makeBlock(
			"ApexZone_" .. tostring(jz.id),
			Vector3.new(36, 12, 36),
			CFrame.new(snapped + Vector3.new(0, 5, 0)),
			(jz.kind == "OZ") and Color3.fromRGB(0, 238, 255) or Color3.fromRGB(255, 42, 118),
			Enum.Material.Neon,
			judgeFolder
		)
		sensor.Transparency = 0.88
		sensor.CanCollide = false
		table.insert(WorldBuilder.ApexZones, {
			id = jz.id,
			part = sensor,
			name = jz.label,
			reward = jz.reward,
		})
	end
end

function WorldBuilder.build(bakeMapId: string?)
	local world = workspace:FindFirstChild("DriftWorld")
	if not world then
		world = Instance.new("Folder")
		world.Name = "DriftWorld"
		world.Parent = workspace
	end

	local bp = workspace:FindFirstChild("Baseplate")
	if bp then
		bp:Destroy()
	end

	buildLobbyStudio(world)
	WorldBuilder.buildDailyMap(bakeMapId)
end

return WorldBuilder
