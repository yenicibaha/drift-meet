--!strict
-- UIController.luau: Karmasadan tamamen arindirilmis 2 asamali arayuz:
-- 1) 3D PORSCHE LOBI GARAJI: Donen podyumda secili aracin canli 3D onizlemesi, Hiz & Drift Orani cubuklari,
--    Arac Secimi, Canli Modifiye, Gunun Haritasi sayaci ve "▶ HARITAYA KATIL" butonu.
-- 2) ACIK HARITA SURUS HUD: Ultra-sade cuzdan, duvarsiz sirali Checkpoint sayaci (CP 1/10),
--    minimal Porsche kadrani, Multiplayer Yaris ve tek tikla "🏠 Lobi" donus butonu.

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarBuilder = require(Shared:WaitForChild("CarBuilder"))
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local PresetChatCatalog = require(Shared:WaitForChild("PresetChatCatalog"))
local QuestCatalog = require(Shared:WaitForChild("QuestCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

local DriftController = require(script.Parent:WaitForChild("DriftController"))
local PhotoModeController = require(script.Parent:WaitForChild("PhotoModeController"))
local WeatherFXController = require(script.Parent:WaitForChild("WeatherFXController"))

local UIController = {}

local LOBBY_PODIUM_POS = Vector3.new(0, 3801.65, 12000)
local LOBBY_DISK_TOP_Y = 3800.80 -- TurntableDisk ust yuzeyi (3800 + 0.25 + 1.1/2)
local lobbyPreviewOffsetY = 0.95
local chatOpen = false
local chatToggleBtn: TextButton? = nil
local showroomLightFolder: Folder? = nil

local function setChatVisible(visible: boolean)
	chatOpen = visible
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, visible)
	end)
	pcall(function()
		local cwc = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		if cwc then
			cwc.Enabled = visible
		end
		local cib = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if cib then
			cib.Enabled = visible
		end
	end)
	if chatToggleBtn then
		chatToggleBtn.BackgroundColor3 = visible and Color3.fromRGB(0, 148, 210) or Color3.fromRGB(26, 34, 52)
	end
end

local function ensureShowroomLights(active: boolean)
	if active then
		if not showroomLightFolder or not showroomLightFolder.Parent then
			local f = Instance.new("Folder")
			f.Name = "LocalShowroomLights"
			f.Parent = workspace
			for _, spec in ipairs({
				{ pos = Vector3.new(-10, 3812, 12010), col = Color3.fromRGB(224, 240, 255), br = 2.4, rng = 48 },
				{ pos = Vector3.new(10, 3812, 12008), col = Color3.fromRGB(255, 224, 242), br = 2.0, rng = 48 },
				{ pos = Vector3.new(0, 3814, 11988), col = Color3.fromRGB(205, 242, 255), br = 2.2, rng = 48 },
			}) do
				local lp = Instance.new("Part")
				lp.Size = Vector3.new(0.2, 0.2, 0.2)
				lp.Position = spec.pos
				lp.Anchored = true
				lp.CanCollide = false
				lp.CastShadow = false
				lp.Transparency = 1
				lp.Parent = f
				local pl = Instance.new("PointLight")
				pl.Color = spec.col
				pl.Brightness = spec.br
				pl.Range = spec.rng
				pl.Shadows = false
				pl.Parent = lp
			end
			showroomLightFolder = f
		end
	else
		if showroomLightFolder then
			showroomLightFolder:Destroy()
			showroomLightFolder = nil
		end
	end
end

-- Ana menu isigi ANINDA (kare 0'da!) acilir; piste cikinca dengeli gece neon yarisi isigi devreye girer!
local function applyClientLightingPreset(lobbyNow: boolean)
	ensureShowroomLights(lobbyNow)
	if lobbyNow then
		Lighting.ClockTime = 21.8
		Lighting.Brightness = 1.15
		Lighting.Ambient = Color3.fromRGB(92, 102, 132)
		Lighting.OutdoorAmbient = Color3.fromRGB(112, 124, 156)
		Lighting.ExposureCompensation = 0.05
		Lighting.FogColor = Color3.fromRGB(12, 16, 30)
		Lighting.FogStart = 600
		Lighting.FogEnd = 4000
		local bloom = Lighting:FindFirstChild("DriftBloom") :: BloomEffect?
		if bloom then
			bloom.Intensity = 0.34
			bloom.Size = 18
			bloom.Threshold = 1.15
		end
	else
		Lighting.ClockTime = 22.4
		Lighting.Brightness = 0.65
		Lighting.Ambient = Color3.fromRGB(28, 34, 62)
		Lighting.OutdoorAmbient = Color3.fromRGB(38, 46, 78)
		Lighting.ExposureCompensation = -0.08
		Lighting.FogColor = Color3.fromRGB(8, 11, 24)
		Lighting.FogStart = 420
		Lighting.FogEnd = 2400
		local bloom = Lighting:FindFirstChild("DriftBloom") :: BloomEffect?
		if bloom then
			bloom.Intensity = 0.48
			bloom.Size = 20
			bloom.Threshold = 1.08
		end
	end
end

local LocalPlayer = Players.LocalPlayer
local profile: any = nil
local inLobby = true
local dailyMapInfo: any = {
	id = "IstanbulPark",
	index = 1,
	totalMaps = 10,
	name = "İstanbul Park — Blur Night GP",
	subtitle = "Hazir 3D Roblox pisti! Meshur 8. Viraj, padok binalari ve Blur neon guclendirmeleri",
	checkpointCount = 10,
	secondsLeft = 43200,
}
local cpState: any = { nextCp = 1, totalCp = 10, nextPos = Vector3.new(0, 1, 220), laps = 0, bestLapSec = 0 }
local raceState: any = { phase = "idle", raceId = "StuttgartCircuit", title = "", timeLeft = 0, standings = {}, nextCheckpoints = {}, onlinePlayers = {} }
local economyState: any = { playtimeSec = 0, claimed = {}, dealershipIncome = 150, ownedCarCount = 1 }
local cashMult = 1.0
local clientBootClock = os.clock()
local initialPlaytimeSec = 0
local mapInfoSyncClock = os.clock()

local lobbyPreviewCar: Model? = nil
local lobbyPreviewKey = ""
local lobbyTurntableYaw = math.rad(28)
local lobbyOrbitYaw = math.rad(165)
local lobbyOrbitPitch = math.rad(15)
local lobbyOrbitDist = 24.5 -- Araba daha ferah & uzaktan tam gorunur!
local lobbyCamRightShift = 0
local isOrbitDragging = false
local lastOrbitPointer = Vector2.zero
local lastManualOrbitClock = -100
local pinchStartDist = 24.5
local loadingOverlay: Frame? = nil
local loadingSpinner: TextLabel? = nil
local loadingMsgLbl: TextLabel? = nil
local loadingBarFill: Frame? = nil
local isLoadingScreenActive = false

local function setLoadingOverlay(show: boolean, message: string?, progress: number?)
	if not loadingOverlay then
		return
	end
	isLoadingScreenActive = show
	loadingOverlay.Visible = show
	if message and loadingMsgLbl then
		loadingMsgLbl.Text = message
	end
	if progress and loadingBarFill then
		loadingBarFill.Size = UDim2.fromScale(math.clamp(progress, 0.04, 1.0), 1)
	end
end

-- Harita isiklari ve tum dokular/mesler gercekten yuklenene kadar yukleme ekranini tut!
local function preloadMapAndReveal(statusText: string, maxTimeoutSec: number)
	setLoadingOverlay(true, statusText, 0.12)
	local dw = workspace:WaitForChild("DriftWorld", 4)
	local assets: { Instance } = {}
	if dw then
		local track = dw:FindFirstChild("PremadeTrackModel", true)
		local neons = dw:FindFirstChild("TrackNeonGuides", true)
		local lobby = dw:FindFirstChild("LobbyGarageStudio")
		for _, root in ipairs({ track, neons, lobby }) do
			if root then
				for _, d in ipairs(root:GetDescendants()) do
					if d:IsA("Texture") or d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("MeshPart") or d:IsA("Light") then
						table.insert(assets, d)
						if #assets >= 320 then
							break
						end
					end
				end
			end
			if #assets >= 320 then
				break
			end
		end
	end

	local done = false
	local total = math.max(1, #assets)
	local loaded = 0
	if #assets > 0 then
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(assets, function()
					loaded += 1
					if loadingBarFill and isLoadingScreenActive then
						loadingBarFill.Size = UDim2.fromScale(math.clamp(0.15 + (loaded / total) * 0.80, 0.15, 0.96), 1)
					end
				end)
			end)
			done = true
		end)
		local t0 = os.clock()
		while not done and (os.clock() - t0) < maxTimeoutSec do
			task.wait(0.08)
		end
	end
	if loadingBarFill then
		loadingBarFill.Size = UDim2.fromScale(1, 1)
	end
	task.wait(0.18)
	setLoadingOverlay(false)
end

local mainGui: ScreenGui? = nil
local lobbyRoot: Frame? = nil
local drivingRoot: Frame? = nil

local lobbyCarNameLbl: TextLabel? = nil
local lobbyCarStyleLbl: TextLabel? = nil
local lobbySpeedBar: Frame? = nil
local lobbySpeedVal: TextLabel? = nil
local lobbyDriftBar: Frame? = nil
local lobbyDriftVal: TextLabel? = nil
local lobbyDailyMapLbl: TextLabel? = nil
local lobbyDailyTimerLbl: TextLabel? = nil

local activeDrawer: string? = nil
local drawerFrame: Frame? = nil
local drawerTitle: TextLabel? = nil
local drawerContent: ScrollingFrame? = nil
local touchPad: Frame? = nil
local forceMobile = false

local cashLbl: TextLabel? = nil
local trophyLbl: TextLabel? = nil
local subEconomyLbl: TextLabel? = nil
local payoutFeedStack: Frame? = nil

local topStatusPill: Frame? = nil
local topStatusLbl: TextLabel? = nil
local raceJoinBtn: TextButton? = nil
local countdownOverlay: TextLabel? = nil
local driftPill: Frame? = nil
local driftScoreLbl: TextLabel? = nil

local checkpointPinGui: BillboardGui? = nil
local checkpointPinTxt: TextLabel? = nil
local checkpointPinPart: Part? = nil

local speedLbl: TextLabel? = nil
local gearLbl: TextLabel? = nil
local rpmTextLbl: TextLabel? = nil
local rpmFill: Frame? = nil
local nitroFill: Frame? = nil
local reenterCarBtn: TextButton? = nil
local notifyStack: Frame? = nil
local cashGainPopupLbl: TextLabel? = nil
local uiHoverSound: Sound? = nil
local uiClickSound: Sound? = nil
local drawerPopScale: UIScale? = nil
local blurSlotFrames: { { frame: Frame, stroke: UIStroke, icon: TextLabel, nameLbl: TextLabel, keyLbl: TextLabel } } = {}
local blurStatusLbl: TextLabel? = nil
local pendingRewardLbl: TextLabel? = nil
local farBtnUI: TextButton? = nil
local radioBtnUI: TextButton? = nil
local overlapAlertLbl: TextLabel? = nil

local BLUR_META: { [string]: { icon: string, label: string, color: Color3 } } = {
	SURGE = { icon = "⚡", label = "SURGE", color = Color3.fromRGB(0, 238, 255) },
	SHUNT = { icon = "💥", label = "SHUNT", color = Color3.fromRGB(255, 42, 118) },
	BARGE = { icon = "🟠", label = "BARGE", color = Color3.fromRGB(255, 164, 24) },
	SHIELD = { icon = "🛡️", label = "SHIELD", color = Color3.fromRGB(56, 255, 168) },
}

local function playUiHover()
	if uiHoverSound and not DriftController.SoundMuted then
		uiHoverSound.Volume = 0.22
		uiHoverSound:Play()
	end
end

local function playUiClick()
	if uiClickSound and not DriftController.SoundMuted then
		uiClickSound.Volume = 0.30
		uiClickSound:Play()
	end
end

local function formatCash(n: number): string
	local s = tostring(math.floor(n or 0))
	local out = ""
	local count = 0
	for i = #s, 1, -1 do
		out = string.sub(s, i, i) .. out
		count += 1
		if count % 3 == 0 and i > 1 then
			out = "." .. out
		end
	end
	return "$" .. out
end

local function formatHoursMinutes(sec: number): string
	local s = math.max(0, math.floor(sec))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	return string.format("%ds %02ddk", h, m)
end

local function computeLocalDealershipIncome(prof: any): (number, number)
	if not prof or type(prof.OwnedCars) ~= "table" then
		return 150, 1
	end
	local sum = 0
	local cnt = 0
	for cid, owned in pairs(prof.OwnedCars) do
		if owned then
			local def = CarCatalog.get(cid)
			if def then
				sum += (def.incomePerMin or 150)
				cnt += 1
			end
		end
	end
	return math.max(150, sum), math.max(1, cnt)
end

local function styleSleekCard(frame: GuiObject, borderColor: Color3?, radius: number?)
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, radius or 12)
	local st = Instance.new("UIStroke", frame)
	st.Color = borderColor or Color3.fromRGB(0, 215, 255)
	st.Thickness = 1.6
	st.Transparency = 0.22
	local grad = Instance.new("UIGradient")
	grad.Rotation = 25
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 28, 46)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 14, 24)),
	})
	grad.Parent = frame
end

-- Hazir Roblox Menu Template (MainMenuTemplate / HUDKitTemplate) yayli (UIScale) buton ureticisi
local function attachTemplateSpring(target: GuiObject, hitBtn: GuiButton, hoverScale: number?)
	local sc = target:FindFirstChildOfClass("UIScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Parent = target
	end
	local hs = hoverScale or 1.05
	hitBtn.MouseEnter:Connect(function()
		playUiHover()
		TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hs }):Play()
	end)
	hitBtn.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
	end)
	hitBtn.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.94 }):Play()
	end)
	hitBtn.MouseButton1Up:Connect(function()
		playUiClick()
		TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hs }):Play()
	end)
end

local function makeTemplateMenuButton(
	templateBtn: TextButton?,
	text: string,
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	accentCol: Color3,
	fontSize: number?
): TextButton
	if templateBtn then
		local clone = templateBtn:Clone()
		local ar = clone:FindFirstChildOfClass("UIAspectRatioConstraint")
		if ar then ar:Destroy() end
		clone.Name = "BlurTplBtn"
		clone.Size = size
		clone.Position = pos
		clone.AnchorPoint = Vector2.zero
		clone.Text = ""
		clone.BackgroundColor3 = accentCol:Lerp(Color3.fromRGB(12, 16, 28), 0.58)
		clone.Parent = parent

		local face = clone:FindFirstChild("Face") :: ImageLabel?
		if face then
			face.ImageColor3 = accentCol:Lerp(Color3.fromRGB(22, 28, 46), 0.42)
		end
		local st = clone:FindFirstChild("OuterStroke") :: UIStroke?
		if st then
			st.Color = accentCol
			st.Thickness = 2
		end
		local tl = clone:FindFirstChild("TextLabel") :: TextLabel?
		if tl then
			tl.Text = text
			tl.TextColor3 = Color3.fromRGB(245, 250, 255)
			tl.Font = Enum.Font.GothamBlack
			tl.TextScaled = false
			tl.TextSize = fontSize or 13
			tl.Size = UDim2.new(1, -10, 1, 0)
			tl.Position = UDim2.fromOffset(5, 0)
		else
			clone.Text = text
		end
		attachTemplateSpring(clone, clone, 1.06)
		return clone
	end

	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = accentCol
	b.Text = text
	b.TextColor3 = Color3.fromRGB(245, 248, 255)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = fontSize or 12
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	attachTemplateSpring(b, b, 1.05)
	return b
end

local function makeButton(text: string, parent: Instance, size: UDim2, pos: UDim2, bg: Color3, textColor: Color3?, fontSize: number?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = textColor or Color3.fromRGB(245, 248, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = fontSize or 12
	b.AutoButtonColor = true
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	return b
end

-- =========================================================================
-- CANLI 3D LOBI ARAC ONIZLEMESI (Arac / Boya / Kit / Jant / Kanat aninda guncellenir!)
-- =========================================================================
local function destroyLobbyPreview()
	if lobbyPreviewCar then
		lobbyPreviewCar:Destroy()
		lobbyPreviewCar = nil
	end
	lobbyPreviewKey = ""
end

local function serializeModsKey(carId: string, mods: any): string
	if type(mods) ~= "table" then
		return carId
	end
	return table.concat({
		carId,
		tostring(mods.paint or ""),
		tostring(mods.bodykit or ""),
		tostring(mods.spoiler or ""),
		tostring(mods.rim or ""),
		tostring(mods.neon or ""),
		tostring(mods.tint or ""),
		tostring(mods.plate or ""),
		string.format("%.2f", tonumber(mods.rideHeight) or 0),
		string.format("%.1f", tonumber(mods.camber) or 0),
		string.format("%.2f", tonumber(mods.wheelOffset) or 0),
	}, "|")
end

local function refreshLobbyCarPreview()
	if not inLobby or not profile then
		destroyLobbyPreview()
		return
	end
	local carId = CarCatalog.resolveId(profile.ActiveCar)
	local carDef = CarCatalog.get(carId) or CarCatalog.LIST[1]
	local curMods = (profile.CarMods and profile.CarMods[carId]) or ModCatalog.getDefaultMods()

	-- Lobi Arac Ozellik Karti (Araca Ozel Hiz, Motor Devri/Sanziman ve Drift Orani Cubuklari!)
	if lobbyCarNameLbl and lobbyCarStyleLbl and lobbySpeedBar and lobbySpeedVal and lobbyDriftBar and lobbyDriftVal then
		local kmh = math.floor(carDef.stats.topSpeed * 2.0 + 0.5)
		local driftPct = math.floor((carDef.stats.driftSlip or 0.56) * 100 + 0.5)
		local eng = carDef.engine
		local boxLabel = (eng and eng.shiftType == "PDK") and "PDK" or "Manuel"
		local redlineTxt = eng and string.format("%.1fk RPM", (eng.redline or 8000) / 1000) or "8.0k RPM"
		lobbyCarNameLbl.Text = carDef.name
		lobbyCarStyleLbl.Text = string.format("%s  •  %s %s  •  +%s/dk Galeri", carDef.handlingStyle or "Dengeli", redlineTxt, boxLabel, formatCash(carDef.incomePerMin or 150))
		lobbySpeedVal.Text = tostring(kmh) .. " KM/H"
		lobbySpeedBar.Size = UDim2.fromScale(math.clamp((carDef.stats.topSpeed - 85) / 90, 0.18, 1.0), 1)
		lobbyDriftVal.Text = "%" .. tostring(driftPct)
		lobbyDriftBar.Size = UDim2.fromScale(math.clamp(carDef.stats.driftSlip or 0.56, 0.15, 1.0), 1)
	end

	local key = serializeModsKey(carId, curMods)
	if key == lobbyPreviewKey and lobbyPreviewCar and lobbyPreviewCar.Parent then
		return
	end
	destroyLobbyPreview()
	lobbyPreviewKey = key

	local baseY = LOBBY_DISK_TOP_Y + 2.0
	local cf = CFrame.new(LOBBY_PODIUM_POS.X, baseY, LOBBY_PODIUM_POS.Z) * CFrame.Angles(0, lobbyTurntableYaw, 0)
	local m = CarBuilder.buildCar(carId, curMods, cf, nil, true)
	m.Name = "LocalLobbyPreviewPorsche"
	m.Parent = workspace

	-- Aracin gercek tekerlek alt noktasini olcup TurntableDisk ustune milimetrik oturt (asla yerin icine girmez!)
	local bbCF, bbSize = m:GetBoundingBox()
	local bottomY = bbCF.Position.Y - bbSize.Y * 0.5
	local pivotY = m:GetPivot().Position.Y
	lobbyPreviewOffsetY = (pivotY - bottomY) + 0.04
	m:PivotTo(CFrame.new(LOBBY_PODIUM_POS.X, LOBBY_DISK_TOP_Y + lobbyPreviewOffsetY, LOBBY_PODIUM_POS.Z) * CFrame.Angles(0, lobbyTurntableYaw, 0))
	lobbyPreviewCar = m
end

local function updateModeVisibility()
	applyClientLightingPreset(inLobby)
	setChatVisible(false) -- Mac/menu sirasinda Roblox otomatik translate sohbet penceresi HUD'u kapatmasin!
	if lobbyRoot then
		lobbyRoot.Visible = inLobby
	end
	if drivingRoot then
		drivingRoot.Visible = not inLobby
	end
	if touchPad then
		touchPad.Visible = (not inLobby) and (UserInputService.TouchEnabled or forceMobile)
	end
	if checkpointPinGui and inLobby then
		checkpointPinGui.Enabled = false
	end
	if inLobby then
		refreshLobbyCarPreview()
	else
		destroyLobbyPreview()
	end
end

local function updateDrawerPlacement()
	if not drawerFrame then
		return
	end
	if inLobby then
		-- Lobide cekmece SAG KENARA yaslanir; ekranin orta-sol kismindaki 3D Porsche %100 acikta kalir ve 360 cevrilebilir!
		drawerFrame.Size = UDim2.fromOffset(408, 366)
		drawerFrame.Position = UDim2.new(1, -422, 0.5, -206)
	else
		drawerFrame.Size = UDim2.fromOffset(494, 346)
		drawerFrame.Position = UDim2.new(0.5, -247, 0.5, -188)
	end
end

function UIController.setInLobby(state: boolean)
	inLobby = state
	if drawerFrame then
		drawerFrame.Visible = false
		activeDrawer = nil
	end
	updateDrawerPlacement()
	updateModeVisibility()
end

function UIController.setDailyMapInfo(info: any)
	if type(info) ~= "table" then
		return
	end
	dailyMapInfo = info
	mapInfoSyncClock = os.clock()
	if type(info.id) == "string" then
		RoadNetwork.setActiveMapId(info.id)
	end
	if lobbyDailyMapLbl then
		lobbyDailyMapLbl.Text = "🗺️ SECILI PIST: " .. tostring(info.name or "FD Irwindale")
	end
	if activeDrawer == "tracks" and drawerFrame and drawerFrame.Visible then
		-- acik pist menusu varsa guncelle
		task.defer(function()
			if activeDrawer == "tracks" and drawerFrame and drawerFrame.Visible then
				-- toggleDrawer uzerinden tekrar cizilir
			end
		end)
	end
end

function UIController.setCheckpointProgress(data: any)
	if type(data) ~= "table" then
		return
	end
	cpState = data
	-- Sadece siradaki aktif checkpoint'in asfalt cizgisini hafif daha parlak goster
	local world = workspace:FindFirstChild("DriftWorld")
	if world then
		for _, d in ipairs(world:GetDescendants()) do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 16) == "CheckpointStrip_" then
				local idx = tonumber(string.sub(d.Name, 17))
				if idx == data.nextCp then
					d.Transparency = 0.02
				else
					d.Transparency = (idx == data.totalCp) and 0.12 or 0.48
				end
			end
		end
	end
end

function UIController.pushToast(title: string, body: string, color: Color3?)
	if not notifyStack then
		return
	end
	local children = {}
	for _, ch in ipairs(notifyStack:GetChildren()) do
		if ch:IsA("Frame") then
			table.insert(children, ch)
		end
	end
	if #children >= 2 then
		children[1]:Destroy()
	end

	local accent = color or Color3.fromRGB(0, 238, 255)
	local premadeUI = ReplicatedStorage:FindFirstChild("PremadeUI")
	local hudTpl = premadeUI and premadeUI:FindFirstChild("HUDKitTemplate")
	local toastTpl = hudTpl and hudTpl:FindFirstChild("Toast") :: Frame?

	if toastTpl then
		local card = toastTpl:Clone()
		card.Visible = true
		card.AnchorPoint = Vector2.zero
		card.Position = UDim2.new(0, 0, 0, 0)
		card.Size = UDim2.new(1, 0, 0, 46)
		card.Parent = notifyStack
		local ic = card:FindFirstChild("Icon") :: ImageLabel?
		if ic then ic.Visible = false end
		local st = card:FindFirstChild("OuterStroke") :: UIStroke?
		if st then st.Color = accent end
		local bg = card:FindFirstChild("ButtonBackground") :: ImageLabel?
		if bg then bg.ImageColor3 = Color3.fromRGB(16, 22, 38) end
		local msg = card:FindFirstChild("Message") :: TextLabel?
		if msg then
			msg.Size = UDim2.new(1, -18, 1, -6)
			msg.Position = UDim2.fromOffset(9, 3)
			msg.Text = title .. " — " .. body
			msg.TextColor3 = Color3.fromRGB(245, 250, 255)
			msg.TextScaled = false
			msg.TextSize = 11
			msg.TextWrapped = true
		end
		local sc = card:FindFirstChild("ToastScale") :: UIScale?
		if sc then
			sc.Scale = 0.82
			TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
		end
		task.delay(2.8, function()
			if card.Parent then card:Destroy() end
		end)
		return
	end

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 42)
	card.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	card.BackgroundTransparency = 0.16
	card.Parent = notifyStack
	styleSleekCard(card, accent, 10)

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -16, 0, 17)
	t.Position = UDim2.fromOffset(10, 4)
	t.BackgroundTransparency = 1
	t.Text = title .. " — " .. body
	t.TextColor3 = accent
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Font = Enum.Font.GothamBlack
	t.TextSize = 11
	t.Parent = card

	task.delay(2.8, function()
		if card.Parent then
			card:Destroy()
		end
	end)
end

function UIController.pushEconomyPopup(data: any)
	if not payoutFeedStack or type(data) ~= "table" then
		return
	end
	local existing = {}
	for _, ch in ipairs(payoutFeedStack:GetChildren()) do
		if ch:IsA("Frame") then
			table.insert(existing, ch)
		end
	end
	if #existing >= 2 then
		existing[1]:Destroy()
	end

	local col = Color3.fromRGB(82, 245, 168)
	if data.color == "gold" then
		col = Color3.fromRGB(255, 208, 58)
	elseif data.color == "cyan" then
		col = Color3.fromRGB(48, 228, 255)
	end

	local pill = Instance.new("Frame")
	pill.Size = UDim2.new(1, 0, 0, 22)
	pill.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	pill.BackgroundTransparency = 0.28
	pill.Parent = payoutFeedStack
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -14, 1, 0)
	lbl.Position = UDim2.fromOffset(7, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.format("+%s  %s", formatCash(data.amount or 0), tostring(data.tag or ""))
	lbl.TextColor3 = col
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = pill

	task.delay(2.5, function()
		if pill.Parent then
			pill:Destroy()
		end
	end)
end

local function clearDrawer()
	if not drawerContent then
		return
	end
	for _, c in ipairs(drawerContent:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end

local function makeRow(height: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, height)
	f.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	f.BackgroundTransparency = 0.14
	f.Parent = drawerContent
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	return f
end

-- 1. ARAC SECIMI (Her Aracin Hizi ve Drift Orani acikca gosterilir!)
local function renderCarsTab()
	if not profile or not drawerTitle then
		return
	end
	local inc, cnt = computeLocalDealershipIncome(profile)
	drawerTitle.Text = string.format("PORSCHE GARAJI (%d/16  •  +%s/dk)", cnt, formatCash(inc * cashMult))
	clearDrawer()

	for _, car in ipairs(CarCatalog.LIST) do
		local owned = profile.OwnedCars and profile.OwnedCars[car.id] == true
		local isActive = CarCatalog.resolveId(profile.ActiveCar) == car.id
		local row = makeRow(70)
		local tierCol = GameConfig.TIER_COLORS[car.tier] or Color3.new(1, 1, 1)
		local kmh = math.floor(car.stats.topSpeed * 2.0 + 0.5)
		local driftPct = math.floor((car.stats.driftSlip or 0.56) * 100 + 0.5)
		local eng = car.engine
		local boxTag = (eng and eng.shiftType == "PDK") and "PDK" or "Manuel"
		local rpmTag = eng and string.format("%.1fk", (eng.redline or 8000) / 1000) or "8.0k"

		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 4, 1, -14)
		stripe.Position = UDim2.fromOffset(6, 7)
		stripe.BackgroundColor3 = tierCol
		stripe.Parent = row
		Instance.new("UICorner", stripe).CornerRadius = UDim.new(1, 0)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(0.68, 0, 0, 20)
		title.Position = UDim2.fromOffset(16, 6)
		title.BackgroundTransparency = 1
		title.Text = string.format("%s   [%s]", car.name, car.handlingStyle or "Dengeli")
		title.TextColor3 = tierCol
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 13
		title.Parent = row

		local specs = Instance.new("TextLabel")
		specs.Size = UDim2.new(0.68, 0, 0, 18)
		specs.Position = UDim2.fromOffset(16, 26)
		specs.BackgroundTransparency = 1
		specs.Text = string.format("⚡ %d KM/H  •  ⚙️ %s (%s RPM)  •  💨 Drift: %%%d  •  🏢 +%s/dk", kmh, boxTag, rpmTag, driftPct, formatCash(car.incomePerMin or 150))
		specs.TextColor3 = Color3.fromRGB(115, 242, 182)
		specs.TextXAlignment = Enum.TextXAlignment.Left
		specs.Font = Enum.Font.GothamBold
		specs.TextSize = 11
		specs.Parent = row

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(0.68, 0, 0, 18)
		desc.Position = UDim2.fromOffset(16, 45)
		desc.BackgroundTransparency = 1
		desc.Text = car.description
		desc.TextColor3 = Color3.fromRGB(174, 184, 206)
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextTruncate = Enum.TextTruncate.AtEnd
		desc.Font = Enum.Font.Gotham
		desc.TextSize = 11
		desc.Parent = row

		local isOwner = (profile.IsOwner == true) or GameConfig.isOwner(LocalPlayer)
		local btnText = isActive and "SECILI"
			or (owned and "SEC")
			or (isOwner and "UCRETSIZ AL")
			or (car.unlockType == "Trophies" and (tostring(car.trophyPrice) .. " Kupa"))
			or (car.unlockType == "SeasonPass" and "Sezon Pass")
			or formatCash(car.price)
		local btnCol = isActive and Color3.fromRGB(36, 165, 112)
			or ((owned or isOwner) and Color3.fromRGB(0, 168, 224))
			or Color3.fromRGB(232, 58, 148)

		makeButton(btnText, row, UDim2.fromOffset(98, 34), UDim2.new(1, -108, 0.5, -17), btnCol, nil, 11).MouseButton1Click:Connect(function()
			local res = Remotes.getFunction("BuyCar"):InvokeServer(car.id)
			if res then
				if not res.ok then
					UIController.pushToast("GARAJ", res.message or "", Color3.fromRGB(255, 86, 86))
				end
				task.wait(0.08)
				refreshLobbyCarPreview()
				renderCarsTab()
			end
		end)
	end
end

-- 2. MODIFIYE ATOLYESI (Lobide podyumdaki araci aninda canli degistirir!)
local modSubTab = "paint"
local function renderModsTab()
	if not profile or not drawerTitle then
		return
	end
	drawerTitle.Text = "MODIFIYE ATOLYESI"
	clearDrawer()

	local bar = makeRow(38)
	local tabs = {
		{ id = "paint", lbl = "Boya" },
		{ id = "bodykit", lbl = "Kit" },
		{ id = "spoiler", lbl = "Kanat" },
		{ id = "rim", lbl = "Jant" },
		{ id = "neon", lbl = "Neon" },
		{ id = "smoke", lbl = "Duman" },
		{ id = "sound", lbl = "Motor" },
		{ id = "stance", lbl = "Stance" },
	}
	local panelW = inLobby and 378 or 468
	local w = math.floor(panelW / #tabs)
	for i, t in ipairs(tabs) do
		makeButton(t.lbl, bar, UDim2.fromOffset(w - 3, 26), UDim2.fromOffset(3 + (i - 1) * w, 6), (modSubTab == t.id) and Color3.fromRGB(0, 182, 235) or Color3.fromRGB(36, 42, 62), nil, 10).MouseButton1Click:Connect(function()
			modSubTab = t.id
			renderModsTab()
		end)
	end

	local carId = CarCatalog.resolveId(profile.ActiveCar)
	local curMods = (profile.CarMods and profile.CarMods[carId]) or ModCatalog.getDefaultMods()

	if modSubTab == "stance" then
		local rhRow = makeRow(52)
		local rhLbl = Instance.new("TextLabel")
		rhLbl.Size = UDim2.new(0.45, 0, 1, 0)
		rhLbl.Position = UDim2.fromOffset(12, 0)
		rhLbl.BackgroundTransparency = 1
		rhLbl.Text = string.format("Yukseklik: %.2f", curMods.rideHeight or 0)
		rhLbl.TextColor3 = Color3.new(1, 1, 1)
		rhLbl.Font = Enum.Font.GothamBold
		rhLbl.TextSize = 13
		rhLbl.TextXAlignment = Enum.TextXAlignment.Left
		rhLbl.Parent = rhRow
		makeButton("Alcalt -", rhRow, UDim2.fromOffset(90, 30), UDim2.new(1, -196, 0.5, -15), Color3.fromRGB(232, 58, 148)).MouseButton1Click:Connect(function()
			Remotes.getFunction("ApplyMods"):InvokeServer({ rideHeight = (curMods.rideHeight or 0) - 0.1 })
			task.wait(0.08)
			refreshLobbyCarPreview()
			renderModsTab()
		end)
		makeButton("Yukselt +", rhRow, UDim2.fromOffset(90, 30), UDim2.new(1, -98, 0.5, -15), Color3.fromRGB(0, 175, 228)).MouseButton1Click:Connect(function()
			Remotes.getFunction("ApplyMods"):InvokeServer({ rideHeight = (curMods.rideHeight or 0) + 0.1 })
			task.wait(0.08)
			refreshLobbyCarPreview()
			renderModsTab()
		end)

		local camRow = makeRow(52)
		local camLbl = Instance.new("TextLabel")
		camLbl.Size = UDim2.new(0.45, 0, 1, 0)
		camLbl.Position = UDim2.fromOffset(12, 0)
		camLbl.BackgroundTransparency = 1
		camLbl.Text = string.format("Kamber: %d°", curMods.camber or 0)
		camLbl.TextColor3 = Color3.new(1, 1, 1)
		camLbl.Font = Enum.Font.GothamBold
		camLbl.TextSize = 13
		camLbl.TextXAlignment = Enum.TextXAlignment.Left
		camLbl.Parent = camRow
		makeButton("-2°", camRow, UDim2.fromOffset(90, 30), UDim2.new(1, -196, 0.5, -15), Color3.fromRGB(232, 58, 148)).MouseButton1Click:Connect(function()
			local res = Remotes.getFunction("ApplyMods"):InvokeServer({ camber = (curMods.camber or 0) - 2 })
			if res and not res.ok then UIController.pushToast("STANCE", res.message or "", Color3.fromRGB(255, 198, 62)) end
			task.wait(0.08)
			refreshLobbyCarPreview()
			renderModsTab()
		end)
		makeButton("+2°", camRow, UDim2.fromOffset(90, 30), UDim2.new(1, -98, 0.5, -15), Color3.fromRGB(0, 175, 228)).MouseButton1Click:Connect(function()
			Remotes.getFunction("ApplyMods"):InvokeServer({ camber = (curMods.camber or 0) + 2 })
			task.wait(0.08)
			refreshLobbyCarPreview()
			renderModsTab()
		end)

		local plateRow = makeRow(54)
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(0.50, -12, 0, 32)
		box.Position = UDim2.fromOffset(12, 11)
		box.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
		box.Text = curMods.plate or "STUTTGRT"
		box.PlaceholderText = "PLAKA (MAX 8)"
		box.TextColor3 = Color3.new(1, 1, 1)
		box.Font = Enum.Font.GothamBlack
		box.TextSize = 13
		box.Parent = plateRow
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
		makeButton("PLAKA KAYDET", plateRow, UDim2.new(0.44, -8, 0, 32), UDim2.new(0.54, 0, 0, 11), Color3.fromRGB(245, 196, 46), Color3.fromRGB(18, 20, 30), 11).MouseButton1Click:Connect(function()
			local res = Remotes.getFunction("ApplyMods"):InvokeServer({ plate = box.Text })
			if res then UIController.pushToast("PLAKA", res.message or "", res.ok and Color3.fromRGB(82, 245, 168) or Color3.fromRGB(255, 86, 86)) end
			task.wait(0.08)
			refreshLobbyCarPreview()
		end)
		return
	end

	local list = ModCatalog.getListByKind(modSubTab)
	if not list then
		return
	end
	for _, item in ipairs(list) do
		local owned = profile.OwnedMods and profile.OwnedMods[item.id] == true
		local equipped = curMods[modSubTab] == item.id
		local row = makeRow(48)
		local sw = Instance.new("Frame")
		sw.Size = UDim2.fromOffset(22, 22)
		sw.Position = UDim2.fromOffset(12, 13)
		sw.BackgroundColor3 = item.color or item.color1 or GameConfig.TIER_COLORS[item.tier or "Street"] or Color3.fromRGB(120, 140, 180)
		sw.Parent = row
		Instance.new("UICorner", sw).CornerRadius = UDim.new(0, 6)

		local nm = Instance.new("TextLabel")
		nm.Size = UDim2.new(0.56, 0, 1, 0)
		nm.Position = UDim2.fromOffset(44, 0)
		nm.BackgroundTransparency = 1
		nm.Text = item.name .. (item.requiresPass and "  ★" or "")
		nm.TextColor3 = Color3.fromRGB(238, 242, 252)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.Font = Enum.Font.GothamBold
		nm.TextSize = 12
		nm.Parent = row

		local isOwner = (profile.IsOwner == true) or GameConfig.isOwner(LocalPlayer)
		local label = equipped and "TAKILI"
			or (owned and "TAK")
			or (isOwner and "UCRETSIZ")
			or (item.crateOrWrap and "KASA")
			or formatCash(item.price or 0)
		local bCol = equipped and Color3.fromRGB(36, 165, 112)
			or ((owned or isOwner) and Color3.fromRGB(0, 168, 224))
			or Color3.fromRGB(232, 58, 148)

		makeButton(label, row, UDim2.fromOffset(96, 30), UDim2.new(1, -106, 0.5, -15), bCol, nil, 11).MouseButton1Click:Connect(function()
			local res = Remotes.getFunction("BuyMod"):InvokeServer(modSubTab, item.id)
			if res then
				if not res.ok then
					UIController.pushToast("MODIFIYE", res.message or "", Color3.fromRGB(255, 86, 86))
				end
				task.wait(0.08)
				refreshLobbyCarPreview()
				renderModsTab()
			end
		end)
	end
end

-- 2.5 PIST SECME EKRANI (7 IkoniK Drift & Porsche Pisti Arasindan Istedigini Sec!)
local function renderTracksTab()
	if not drawerTitle then
		return
	end
	drawerTitle.Text = string.format("🗺️ PIST SECIMI (%d HARITA)", #RoadNetwork.MAPS)
	clearDrawer()

	local activeId = tostring(dailyMapInfo.id or RoadNetwork.getActiveMapDef().id)

	for _, m in ipairs(RoadNetwork.MAPS) do
		local isSelected = (m.id == activeId)
		local row = makeRow(76)

		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 4, 1, -14)
		stripe.Position = UDim2.fromOffset(6, 7)
		stripe.BackgroundColor3 = m.accentColor
		stripe.Parent = row
		Instance.new("UICorner", stripe).CornerRadius = UDim.new(1, 0)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(0.68, 0, 0, 20)
		title.Position = UDim2.fromOffset(16, 6)
		title.BackgroundTransparency = 1
		title.Text = m.name
		title.TextColor3 = isSelected and Color3.fromRGB(88, 248, 168) or m.accentColor
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 12
		title.Parent = row

		local roundLbl = Instance.new("TextLabel")
		roundLbl.Size = UDim2.new(0.68, 0, 0, 16)
		roundLbl.Position = UDim2.fromOffset(16, 25)
		roundLbl.BackgroundTransparency = 1
		roundLbl.Text = string.format("%s  •  %d CP  •  Genislik %dm", m.roundLabel, m.checkpointCount, m.width)
		roundLbl.TextColor3 = Color3.fromRGB(162, 184, 214)
		roundLbl.TextXAlignment = Enum.TextXAlignment.Left
		roundLbl.Font = Enum.Font.GothamBold
		roundLbl.TextSize = 10
		roundLbl.Parent = row

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(0.68, 0, 0, 28)
		sub.Position = UDim2.fromOffset(16, 42)
		sub.BackgroundTransparency = 1
		sub.Text = m.subtitle
		sub.TextColor3 = Color3.fromRGB(196, 206, 224)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextWrapped = true
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 10
		sub.Parent = row

		local bTxt = isSelected and (inLobby and "✓ SEÇİLDİ" or "AKTIF") or (inLobby and "SEÇ" or "PISTE GEC")
		local bCol = isSelected and Color3.fromRGB(36, 185, 118) or Color3.fromRGB(0, 162, 224)
		local btn = makeButton(bTxt, row, UDim2.fromOffset(96, 36), UDim2.new(1, -106, 0.5, -18), bCol, nil, 11)
		btn.MouseButton1Click:Connect(function()
			if inLobby then
				-- Lobide pist secince OYUNA ATMAZ; sadece secili pisti kaydeder, OYNA! deyince girer!
				dailyMapInfo = {
					id = m.id,
					index = m.index,
					totalMaps = #RoadNetwork.MAPS,
					name = m.name,
					subtitle = m.subtitle,
					checkpointCount = m.checkpointCount,
				}
				RoadNetwork.setActiveMapId(m.id)
				if lobbyDailyMapLbl then
					lobbyDailyMapLbl.Text = "🗺️ SEÇİLİ PİST: " .. m.name
				end
				UIController.pushToast("✅ PİST SEÇİLDİ", m.name .. " — Başlamak için OYNA!'ya bas!", m.accentColor)
				renderTracksTab()
				return
			end
			btn.Text = "YUKLENIYOR"
			setLoadingOverlay(true, m.name .. " Işıkları & Dokuları Yükleniyor...", 0.15)
			local ok, res = pcall(function()
				return Remotes.getFunction("SelectMap"):InvokeServer(m.id)
			end)
			if ok and type(res) == "table" and res.ok then
				if res.dailyMap then
					UIController.setDailyMapInfo(res.dailyMap)
				end
				if drawerFrame then
					drawerFrame.Visible = false
					activeDrawer = nil
				end
				task.spawn(function()
					preloadMapAndReveal(m.name .. " Işıkları & Dokuları Yükleniyor...", 6.0)
					DriftController.realignToCarCFrame()
					UIController.pushToast("🗺️ PİST DEĞİŞTİ", m.name, m.accentColor)
				end)
				return
			end
			setLoadingOverlay(false)
			renderTracksTab()
		end)
	end
end

-- 3. MULTIPLAYER YARIS & ACIK HARITADAKI OYUNCULAR
local function renderMultiplayerTab()
	if not drawerTitle then
		return
	end
	drawerTitle.Text = "🏁 MULTIPLAYER — " .. string.upper(tostring(dailyMapInfo.name or "GUNUN HARITASI"))
	clearDrawer()

	local raceCard = makeRow(82)
	local rInfo = Instance.new("TextLabel")
	rInfo.Size = UDim2.new(1, -20, 0, 34)
	rInfo.Position = UDim2.fromOffset(10, 6)
	rInfo.BackgroundTransparency = 1
	if raceState.phase == "idle" then
		rInfo.Text = "Gunun Haritasinda 1 Turluk Multiplayer Yaris Baslat!\nOduller:  1. $8.500 + 15 Kupa   •   2. $5.200   •   3. $3.400"
	else
		rInfo.Text = string.format("Yaris Durumu: %s (%d sn)  •  Katilan: %d Surucu", string.upper(tostring(raceState.phase)), tonumber(raceState.timeLeft) or 0, #(raceState.standings or {}))
	end
	rInfo.TextColor3 = Color3.fromRGB(82, 245, 168)
	rInfo.TextXAlignment = Enum.TextXAlignment.Left
	rInfo.TextWrapped = true
	rInfo.Font = Enum.Font.GothamBold
	rInfo.TextSize = 11
	rInfo.Parent = raceCard

	local actionLabel = (raceState.phase == "lobby") and "🏁 LOBIYE KATIL" or "🏁 YARISI BASLAT (HERKESE DAVET GIDER)"
	makeButton(actionLabel, raceCard, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(10, 44), Color3.fromRGB(38, 188, 118)).MouseButton1Click:Connect(function()
		Remotes.getEvent("RaceAction"):FireServer(raceState.phase == "lobby" and "join" or "start")
		if drawerFrame then drawerFrame.Visible = false; activeDrawer = nil end
	end)

	local hdr = makeRow(28)
	local hl = Instance.new("TextLabel")
	hl.Size = UDim2.new(1, -20, 1, 0)
	hl.Position = UDim2.fromOffset(10, 0)
	hl.BackgroundTransparency = 1
	hl.Text = "HARITADAKI SURUCULER (Tek tikla yanina git & birlikte sur)"
	hl.TextColor3 = Color3.fromRGB(0, 224, 255)
	hl.TextXAlignment = Enum.TextXAlignment.Left
	hl.Font = Enum.Font.GothamBlack
	hl.TextSize = 11
	hl.Parent = hdr

	for _, op in ipairs(raceState.onlinePlayers or {}) do
		local row = makeRow(44)
		local statusTag = op.inLobby and " [Lobide]" or ""
		local nl = Instance.new("TextLabel")
		nl.Size = UDim2.new(0.68, 0, 1, 0)
		nl.Position = UDim2.fromOffset(12, 0)
		nl.BackgroundTransparency = 1
		nl.Text = string.format("%s%s  —  %s", tostring(op.name), statusTag, tostring(op.carName))
		nl.TextColor3 = Color3.fromRGB(235, 240, 250)
		nl.TextXAlignment = Enum.TextXAlignment.Left
		nl.Font = Enum.Font.GothamBold
		nl.TextSize = 12
		nl.Parent = row

		if op.userId ~= LocalPlayer.UserId and not op.inLobby and not inLobby then
			makeButton("YANINA GIT", row, UDim2.fromOffset(104, 28), UDim2.new(1, -116, 0.5, -14), Color3.fromRGB(0, 168, 224)).MouseButton1Click:Connect(function()
				Remotes.getEvent("TeleportToPlayer"):FireServer(op.userId)
				task.delay(0.15, DriftController.realignToCarCFrame)
				if drawerFrame then drawerFrame.Visible = false; activeDrawer = nil end
			end)
		end
	end
end

-- 4. ODULLER & MAGAZA (Tek Temiz Panel)
local function renderRewardsAndShopTab()
	if not profile or not drawerTitle then
		return
	end
	drawerTitle.Text = "🎁 ODULLER • SURE SANDIKLARI • MAGAZA"
	clearDrawer()

	-- Gunluk Giris
	local dRow = makeRow(46)
	local dlbl = Instance.new("TextLabel")
	dlbl.Size = UDim2.new(0.65, 0, 1, 0)
	dlbl.Position = UDim2.fromOffset(12, 0)
	dlbl.BackgroundTransparency = 1
	dlbl.Text = "📅 Gunluk Giris Odulu (Seri: Gun " .. tostring((profile.DailyLogin and profile.DailyLogin.streak) or 0) .. ")"
	dlbl.TextColor3 = Color3.fromRGB(82, 245, 168)
	dlbl.TextXAlignment = Enum.TextXAlignment.Left
	dlbl.Font = Enum.Font.GothamBold
	dlbl.TextSize = 12
	dlbl.Parent = dRow
	makeButton("ODULU AL", dRow, UDim2.fromOffset(106, 28), UDim2.new(1, -118, 0.5, -14), Color3.fromRGB(42, 195, 122)).MouseButton1Click:Connect(function()
		Remotes.getEvent("ClaimDailyLogin"):FireServer()
	end)

	-- Oynama Suresi Maas Sandiklari
	local curPlayMin = (initialPlaytimeSec + (os.clock() - clientBootClock)) / 60
	for _, rw in ipairs(GameConfig.PLAYTIME_REWARDS) do
		local ready = curPlayMin >= rw.minutes
		local isClaimed = economyState.claimed and (economyState.claimed[rw.id] == true or economyState.claimed[tostring(rw.id)] == true)
		local row = makeRow(44)
		local rl = Instance.new("TextLabel")
		rl.Size = UDim2.new(0.66, 0, 1, 0)
		rl.Position = UDim2.fromOffset(12, 0)
		rl.BackgroundTransparency = 1
		rl.Text = "⏱️ " .. rw.label
		rl.TextColor3 = ready and Color3.fromRGB(255, 212, 68) or Color3.fromRGB(205, 214, 232)
		rl.TextXAlignment = Enum.TextXAlignment.Left
		rl.Font = Enum.Font.GothamBold
		rl.TextSize = 12
		rl.Parent = row

		local bTxt = isClaimed and "ALINDI" or (ready and "AC!" or string.format("%d dk", math.max(1, math.ceil(rw.minutes - curPlayMin))))
		local bCol = isClaimed and Color3.fromRGB(44, 50, 68) or (ready and Color3.fromRGB(42, 195, 122) or Color3.fromRGB(40, 46, 64))
		makeButton(bTxt, row, UDim2.fromOffset(106, 28), UDim2.new(1, -118, 0.5, -14), bCol).MouseButton1Click:Connect(function()
			if ready and not isClaimed then
				economyState.claimed = economyState.claimed or {}
				economyState.claimed[rw.id] = true
				Remotes.getEvent("ClaimPlaytimeReward"):FireServer(rw.id)
				renderRewardsAndShopTab()
			end
		end)
	end

	-- Boya Kasasi
	local crateRow = makeRow(78)
	local ct = Instance.new("TextLabel")
	ct.Size = UDim2.new(1, -20, 0, 28)
	ct.Position = UDim2.fromOffset(10, 6)
	ct.BackgroundTransparency = 1
	ct.Text = "BOYA & DUMAN KASASI (Street %50 • Tuner %28 • Pro %14 • Carbon %6.2 • Midnight %1.8)"
	ct.TextColor3 = Color3.fromRGB(0, 224, 255)
	ct.TextXAlignment = Enum.TextXAlignment.Left
	ct.Font = Enum.Font.GothamBold
	ct.TextSize = 11
	ct.Parent = crateRow
	makeButton("NAKIT AC ($5.000)", crateRow, UDim2.new(0.47, 0, 0, 30), UDim2.fromOffset(10, 38), Color3.fromRGB(0, 175, 228), nil, 11).MouseButton1Click:Connect(function()
		local res = Remotes.getFunction("OpenCrate"):InvokeServer()
		if res and not res.ok then UIController.pushToast("KASA", res.message or "", Color3.fromRGB(255, 86, 86)) end
	end)
	makeButton("ROBUX AC (79 R$)", crateRow, UDim2.new(0.47, 0, 0, 30), UDim2.new(0.51, 0, 0, 38), Color3.fromRGB(232, 58, 148), nil, 11).MouseButton1Click:Connect(function()
		local res = Remotes.getFunction("RequestPurchase"):InvokeServer("product", "PaintSmokeCrate")
		if res then UIController.pushToast("MAGAZA", res.message or "", Color3.fromRGB(255, 206, 62)) end
	end)

	-- Sezon Pass & Gamepassler
	local spRow = makeRow(50)
	local spLbl = Instance.new("TextLabel")
	spLbl.Size = UDim2.new(0.68, 0, 1, 0)
	spLbl.Position = UDim2.fromOffset(12, 0)
	spLbl.BackgroundTransparency = 1
	spLbl.Text = "★ Sezon 1 Midnight Pass (918 Weissach Hyper)"
	spLbl.TextColor3 = Color3.fromRGB(245, 118, 212)
	spLbl.TextXAlignment = Enum.TextXAlignment.Left
	spLbl.Font = Enum.Font.GothamBold
	spLbl.TextSize = 12
	spLbl.Parent = spRow
	makeButton(profile.HasSeasonPass and "AKTIF" or "399 R$", spRow, UDim2.fromOffset(106, 30), UDim2.new(1, -118, 0.5, -15), profile.HasSeasonPass and Color3.fromRGB(36, 165, 112) or Color3.fromRGB(158, 58, 240)).MouseButton1Click:Connect(function()
		local res = Remotes.getFunction("RequestPurchase"):InvokeServer("seasonpass", MonetizationConfig.SEASON_PASS.key)
		if res then UIController.pushToast("SEZON PASS", res.message or "", Color3.fromRGB(255, 65, 175)) end
		task.wait(0.08)
		renderRewardsAndShopTab()
	end)

	for _, gp in ipairs(MonetizationConfig.GAMEPASSES) do
		local owned = profile.OwnedPasses and profile.OwnedPasses[gp.key] == true
		local row = makeRow(48)
		local nm = Instance.new("TextLabel")
		nm.Size = UDim2.new(0.68, 0, 1, 0)
		nm.Position = UDim2.fromOffset(12, 0)
		nm.BackgroundTransparency = 1
		nm.Text = gp.name .. " — " .. gp.description
		nm.TextColor3 = Color3.fromRGB(232, 238, 250)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		nm.Font = Enum.Font.GothamMedium
		nm.TextSize = 11
		nm.Parent = row
		makeButton(owned and "SAHIPSIN" or (tostring(gp.price) .. " R$"), row, UDim2.fromOffset(106, 28), UDim2.new(1, -118, 0.5, -14), owned and Color3.fromRGB(36, 165, 112) or Color3.fromRGB(224, 168, 32), owned and Color3.new(1, 1, 1) or Color3.fromRGB(16, 18, 28)).MouseButton1Click:Connect(function()
			local res = Remotes.getFunction("RequestPurchase"):InvokeServer("gamepass", gp.key)
			if res then UIController.pushToast("GAMEPASS", res.message or "", Color3.fromRGB(255, 206, 62)) end
			task.wait(0.08)
			renderRewardsAndShopTab()
		end)
	end
end

-- 5. AYARLAR & SURUS INCE AYARI
local function renderSettingsTab()
	if not drawerTitle then
		return
	end
	drawerTitle.Text = "⚙️ SURUS & OYUN AYARLARI"
	clearDrawer()

	local ecu = DriftController.ECU
	local function addStepper(label: string, valText: string, onMinus: () -> (), onPlus: () -> ())
		local row = makeRow(46)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(0.56, 0, 1, 0)
		l.Position = UDim2.fromOffset(12, 0)
		l.BackgroundTransparency = 1
		l.Text = label .. ": " .. valText
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Font = Enum.Font.GothamBold
		l.TextSize = 12
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = row
		makeButton("-", row, UDim2.fromOffset(64, 28), UDim2.new(1, -144, 0.5, -14), Color3.fromRGB(232, 58, 148)).MouseButton1Click:Connect(onMinus)
		makeButton("+", row, UDim2.fromOffset(64, 28), UDim2.new(1, -74, 0.5, -14), Color3.fromRGB(0, 178, 232)).MouseButton1Click:Connect(onPlus)
	end

	addStepper("Yol Miknatisi", string.format("%d%%", math.floor((ecu.roadMagnet or 0.70) * 100)), function()
		ecu.roadMagnet = math.clamp((ecu.roadMagnet or 0.70) - 0.10, 0, 1.0)
		renderSettingsTab()
	end, function()
		ecu.roadMagnet = math.clamp((ecu.roadMagnet or 0.70) + 0.10, 0, 1.0)
		renderSettingsTab()
	end)

	addStepper("Drift Carpani (Araca Ek)", string.format("%.2fx", (ecu.driftSlip / 0.60)), function()
		ecu.driftSlip = math.clamp(ecu.driftSlip - 0.06, 0.36, 0.84)
		renderSettingsTab()
	end, function()
		ecu.driftSlip = math.clamp(ecu.driftSlip + 0.06, 0.36, 0.84)
		renderSettingsTab()
	end)

	local gearboxRow = makeRow(46)
	local gbModeTxt = ecu.manualTransmission and "MANUEL (E/Q Vites • C Debriyaj)" or "OTOMATIK + KULAKCIK (E/Q Vites • C Kick)"
	makeButton(
		"⚙️ Sanziman (M): " .. gbModeTxt,
		gearboxRow,
		UDim2.new(1, -16, 0, 30),
		UDim2.fromOffset(8, 8),
		ecu.manualTransmission and Color3.fromRGB(218, 92, 42) or Color3.fromRGB(28, 122, 168)
	).MouseButton1Click:Connect(function()
		ecu.manualTransmission = not ecu.manualTransmission
		DriftController.Telemetry.manualMode = ecu.manualTransmission
		renderSettingsTab()
	end)

	local utilRow = makeRow(46)
	makeButton("Kamera (V)", utilRow, UDim2.fromOffset(96, 30), UDim2.fromOffset(8, 8), Color3.fromRGB(44, 52, 76), nil, 11).MouseButton1Click:Connect(function()
		DriftController.cycleCamera()
	end)
	makeButton("Foto (P)", utilRow, UDim2.fromOffset(82, 30), UDim2.fromOffset(110, 8), Color3.fromRGB(44, 52, 76), nil, 11).MouseButton1Click:Connect(function()
		if drawerFrame then drawerFrame.Visible = false; activeDrawer = nil end
		PhotoModeController.toggle()
	end)
	makeButton("Ses: " .. (DriftController.SoundMuted and "KAPALI" or "ACIK"), utilRow, UDim2.fromOffset(96, 30), UDim2.fromOffset(198, 8), Color3.fromRGB(44, 52, 76), nil, 11).MouseButton1Click:Connect(function()
		DriftController.setMuted(not DriftController.SoundMuted)
		renderSettingsTab()
	end)
	makeButton("Duzelt (H)", utilRow, UDim2.fromOffset(84, 30), UDim2.fromOffset(300, 8), Color3.fromRGB(0, 162, 218), nil, 11).MouseButton1Click:Connect(function()
		Remotes.getEvent("FlipCar"):FireServer()
		task.delay(0.12, DriftController.realignToCarCFrame)
	end)
	makeButton("In (R)", utilRow, UDim2.fromOffset(78, 30), UDim2.fromOffset(390, 8), Color3.fromRGB(208, 62, 76), nil, 11).MouseButton1Click:Connect(function()
		if drawerFrame then drawerFrame.Visible = false; activeDrawer = nil end
		Remotes.getEvent("ExitCar"):FireServer()
	end)

	local mapRow = makeRow(46)
	makeButton("🗺️ PIST SEC (" .. tostring(#RoadNetwork.MAPS) .. " HARITA)  •  AKTIF: " .. tostring(dailyMapInfo.name or "Irwindale"), mapRow, UDim2.new(1, -16, 0, 30), UDim2.fromOffset(8, 8), Color3.fromRGB(0, 148, 212)).MouseButton1Click:Connect(function()
		activeDrawer = "tracks"
		renderTracksTab()
	end)

	for _, msg in ipairs(PresetChatCatalog.MESSAGES) do
		local row = makeRow(38)
		local b = makeButton("💬 " .. msg.text, row, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 6), Color3.fromRGB(28, 34, 52), msg.color)
		b.MouseButton1Click:Connect(function()
			Remotes.getEvent("SendPresetChat"):FireServer(msg.id)
		end)
	end
end

local function toggleDrawer(name: string)
	if not drawerFrame then
		return
	end
	if activeDrawer == name and drawerFrame.Visible then
		drawerFrame.Visible = false
		activeDrawer = nil
		return
	end
	updateDrawerPlacement()
	activeDrawer = name
	drawerFrame.Visible = true
	if drawerPopScale then
		drawerPopScale.Scale = 0.88
		TweenService:Create(drawerPopScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
	end
	if name == "cars" then renderCarsTab()
	elseif name == "mods" then renderModsTab()
	elseif name == "tracks" then renderTracksTab()
	elseif name == "race" then renderMultiplayerTab()
	elseif name == "rewards" then renderRewardsAndShopTab()
	elseif name == "settings" then renderSettingsTab()
	end
end

function UIController.refreshFromProfile(newProfile: any)
	profile = newProfile
	local isOwner = (profile and profile.IsOwner == true) or GameConfig.isOwner(LocalPlayer)
	if cashLbl then
		if isOwner then
			cashLbl.Text = "👑 SINIRSIZ"
			cashLbl.TextColor3 = Color3.fromRGB(255, 214, 62)
		else
			cashLbl.Text = formatCash(profile.Cash or 0)
			cashLbl.TextColor3 = Color3.fromRGB(88, 248, 168)
		end
	end
	if trophyLbl then
		trophyLbl.Text = isOwner and "🏆 ∞" or ("🏆 " .. tostring(profile.Trophies or 0))
	end
	local hasPhotoPass = isOwner or (profile.OwnedPasses and profile.OwnedPasses["ProPhotoMode"] == true)
	PhotoModeController.setHasProPass(hasPhotoPass)

	if inLobby then
		refreshLobbyCarPreview()
	end

	if activeDrawer and drawerFrame and drawerFrame.Visible then
		if activeDrawer == "cars" then renderCarsTab()
		elseif activeDrawer == "mods" then renderModsTab()
		elseif activeDrawer == "rewards" then renderRewardsAndShopTab()
		end
	end
end

function UIController.setEconomyState(st: any)
	if type(st) ~= "table" then
		return
	end
	economyState = st
	initialPlaytimeSec = tonumber(st.playtimeSec) or 0
	clientBootClock = os.clock()
end

function UIController.setMeetState(_state: any) end

function UIController.setRaceState(state: any)
	if type(state) ~= "table" then
		return
	end
	raceState = state

	local amInRace = false
	for _, s in ipairs(state.standings or {}) do
		if s.userId == LocalPlayer.UserId then
			amInRace = true
			break
		end
	end

	DriftController.setRaceFrozen((not inLobby) and amInRace and state.phase == "countdown")
	if (not inLobby) and amInRace and state.phase == "countdown" then
		DriftController.realignToCarCFrame()
	end

	if countdownOverlay then
		if (not inLobby) and amInRace and state.phase == "countdown" then
			countdownOverlay.Visible = true
			countdownOverlay.Text = tostring(math.max(1, state.timeLeft or 3))
			countdownOverlay.TextColor3 = Color3.fromRGB(255, 208, 46)
		elseif (not inLobby) and amInRace and state.phase == "active" and (state.timeLeft or 0) >= (GameConfig.RACE_MAX_TIME_SEC - 1) then
			countdownOverlay.Visible = true
			countdownOverlay.Text = "BASLA!"
			countdownOverlay.TextColor3 = Color3.fromRGB(82, 255, 168)
			task.delay(0.85, function()
				if countdownOverlay and raceState.phase ~= "countdown" then
					countdownOverlay.Visible = false
				end
			end)
		else
			countdownOverlay.Visible = false
		end
	end

	if activeDrawer == "race" and drawerFrame and drawerFrame.Visible then
		renderMultiplayerTab()
	end
end

function UIController.setWeatherState(_state: any) end

function UIController.setCashMultiplier(m: number)
	cashMult = m
end

local function buildTouchControls(parent: ScreenGui)
	local pad = Instance.new("Frame")
	pad.Name = "MobileTouchControls"
	pad.Size = UDim2.fromScale(1, 1)
	pad.BackgroundTransparency = 1
	pad.Visible = false
	pad.Parent = parent

	local function bindHold(btn: TextButton, onChange: (boolean) -> ())
		btn.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
				onChange(true)
			end
		end)
		btn.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
				onChange(false)
			end
		end)
	end

	local leftB = makeButton("◀", pad, UDim2.fromOffset(66, 66), UDim2.new(0, 18, 1, -138), Color3.fromRGB(20, 24, 38))
	leftB.BackgroundTransparency = 0.28
	bindHold(leftB, function(d) DriftController.TouchInput.steer = d and 1 or 0 end)

	local rightB = makeButton("▶", pad, UDim2.fromOffset(66, 66), UDim2.new(0, 94, 1, -138), Color3.fromRGB(20, 24, 38))
	rightB.BackgroundTransparency = 0.28
	bindHold(rightB, function(d) DriftController.TouchInput.steer = d and -1 or 0 end)

	local gasB = makeButton("GAZ", pad, UDim2.fromOffset(76, 72), UDim2.new(1, -96, 1, -162), Color3.fromRGB(36, 175, 118))
	gasB.BackgroundTransparency = 0.22
	bindHold(gasB, function(d) DriftController.TouchInput.throttle = d and 1 or 0 end)

	local brakeB = makeButton("FREN", pad, UDim2.fromOffset(66, 56), UDim2.new(1, -172, 1, -146), Color3.fromRGB(205, 54, 68))
	brakeB.BackgroundTransparency = 0.28
	bindHold(brakeB, function(d) DriftController.TouchInput.throttle = d and -1 or 0 end)

	local driftB = makeButton("DRIFT", pad, UDim2.fromOffset(88, 56), UDim2.new(1, -108, 1, -228), Color3.fromRGB(232, 58, 148))
	driftB.BackgroundTransparency = 0.2
	bindHold(driftB, function(d) DriftController.TouchInput.handbrake = d end)

	local nitroB = makeButton("NITRO", pad, UDim2.fromOffset(72, 48), UDim2.new(1, -188, 1, -220), Color3.fromRGB(0, 185, 242))
	nitroB.BackgroundTransparency = 0.24
	bindHold(nitroB, function(d) DriftController.TouchInput.nitro = d end)

	local blurTouchB = makeButton("⚡ BLUR", pad, UDim2.fromOffset(88, 48), UDim2.new(1, -108, 1, -284), Color3.fromRGB(255, 42, 118))
	blurTouchB.BackgroundTransparency = 0.16
	blurTouchB.MouseButton1Click:Connect(function()
		DriftController.useBlurPowerup(1)
	end)

	local gearDownB = makeButton("VITES -", pad, UDim2.fromOffset(66, 42), UDim2.new(0, 18, 1, -190), Color3.fromRGB(36, 46, 70), nil, 11)
	gearDownB.BackgroundTransparency = 0.25
	gearDownB.MouseButton1Click:Connect(function()
		DriftController.shiftDown()
	end)

	local gearUpB = makeButton("VITES +", pad, UDim2.fromOffset(66, 42), UDim2.new(0, 94, 1, -190), Color3.fromRGB(36, 46, 70), nil, 11)
	gearUpB.BackgroundTransparency = 0.25
	gearUpB.MouseButton1Click:Connect(function()
		DriftController.shiftUp()
	end)

	touchPad = pad
end

function UIController.init()
	local pg = LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "DriftMeetUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = pg
	mainGui = gui

	-- HAZIR ROBLOX MENU & HUD SABLONLARINI YUKLE (ReplicatedStorage.PremadeUI: MainMenuTemplate & HUDKitTemplate!)
	local premadeUI = ReplicatedStorage:FindFirstChild("PremadeUI")
	local mainMenuTpl = premadeUI and premadeUI:FindFirstChild("MainMenuTemplate")
	local hudKitTpl = premadeUI and premadeUI:FindFirstChild("HUDKitTemplate")
	local menuBtnFrame = mainMenuTpl and mainMenuTpl:FindFirstChild("Frame")
	local tplPlayBtn = (menuBtnFrame and menuBtnFrame:FindFirstChild("PlayButton")) :: TextButton?
	local tplWindow = (hudKitTpl and hudKitTpl:FindFirstChild("Windows") and (hudKitTpl :: any).Windows:FindFirstChild("RewardsWindow")) :: Frame?
	local tplCashCounter = (hudKitTpl and hudKitTpl:FindFirstChild("CashCounter")) :: Frame?
	local tplCloseBtn = (mainMenuTpl and mainMenuTpl:FindFirstChild("SettingsPanel") and (mainMenuTpl :: any).SettingsPanel:FindFirstChild("Close")) :: TextButton?

	if menuBtnFrame then
		local hs = menuBtnFrame:FindFirstChild("hover Sound") :: Sound?
		local cs = menuBtnFrame:FindFirstChild("Release Sound") :: Sound?
		if hs then
			uiHoverSound = hs:Clone()
			uiHoverSound.Parent = gui
		end
		if cs then
			uiClickSound = cs:Clone()
			uiClickSound.Parent = gui
		end
	end

	-- Siradaki Duvarsiz Checkpoint Icin Cok Kibar ve Kucuk Zemin Isareti
	local cpPart = Instance.new("Part")
	cpPart.Name = "LocalNextCPPin"
	cpPart.Size = Vector3.new(0.5, 0.5, 0.5)
	cpPart.Transparency = 1
	cpPart.Anchored = true
	cpPart.CanCollide = false
	cpPart.Parent = workspace
	checkpointPinPart = cpPart

	local cpGui = Instance.new("BillboardGui")
	cpGui.Name = "NextCPMarker"
	cpGui.Size = UDim2.fromOffset(82, 24)
	cpGui.MaxDistance = 520
	cpGui.AlwaysOnTop = true
	cpGui.Enabled = false
	cpGui.Adornee = cpPart
	cpGui.Parent = gui
	local cpTxt = Instance.new("TextLabel")
	cpTxt.Size = UDim2.fromScale(1, 1)
	cpTxt.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	cpTxt.BackgroundTransparency = 0.20
	cpTxt.Text = "▼ CP 1"
	cpTxt.TextColor3 = Color3.fromRGB(0, 238, 255)
	cpTxt.Font = Enum.Font.GothamBlack
	cpTxt.TextSize = 11
	cpTxt.Parent = cpGui
	Instance.new("UICorner", cpTxt).CornerRadius = UDim.new(1, 0)
	checkpointPinGui = cpGui
	checkpointPinTxt = cpTxt

	-- ORTAK SOL-UST CUZDAN (Hazir HUDKitTemplate CashCounter + BLUR Neon Kart!)
	local wallet = Instance.new("Frame")
	wallet.Size = UDim2.fromOffset(238, 58)
	wallet.Position = UDim2.fromOffset(14, 12)
	wallet.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	wallet.BackgroundTransparency = 0.14
	wallet.Parent = gui
	styleSleekCard(wallet, Color3.fromRGB(0, 238, 255), 12)

	if tplCashCounter then
		local ccClone = tplCashCounter:Clone()
		ccClone.Size = UDim2.fromOffset(156, 30)
		ccClone.Position = UDim2.fromOffset(8, 3)
		ccClone.AnchorPoint = Vector2.zero
		ccClone.BackgroundTransparency = 1
		ccClone.Parent = wallet
		local amt = ccClone:FindFirstChild("Amount") :: TextLabel?
		local gp = ccClone:FindFirstChild("GainPopup") :: TextLabel?
		if amt then
			amt.TextScaled = false
			amt.TextSize = 17
			amt.TextXAlignment = Enum.TextXAlignment.Left
			cashLbl = amt
		end
		if gp then
			gp.Visible = false
			cashGainPopupLbl = gp
		end
	end
	if not cashLbl then
		cashLbl = Instance.new("TextLabel")
		cashLbl.Size = UDim2.fromOffset(148, 26)
		cashLbl.Position = UDim2.fromOffset(12, 5)
		cashLbl.BackgroundTransparency = 1
		cashLbl.Text = "👑 SINIRSIZ"
		cashLbl.TextColor3 = Color3.fromRGB(255, 214, 62)
		cashLbl.TextXAlignment = Enum.TextXAlignment.Left
		cashLbl.Font = Enum.Font.GothamBlack
		cashLbl.TextSize = 18
		cashLbl.Parent = wallet
	end

	trophyLbl = Instance.new("TextLabel")
	trophyLbl.Size = UDim2.fromOffset(66, 26)
	trophyLbl.Position = UDim2.new(1, -76, 0, 5)
	trophyLbl.BackgroundTransparency = 1
	trophyLbl.Text = "🏆 ∞"
	trophyLbl.TextColor3 = Color3.fromRGB(255, 210, 68)
	trophyLbl.TextXAlignment = Enum.TextXAlignment.Right
	trophyLbl.Font = Enum.Font.GothamBlack
	trophyLbl.TextSize = 13
	trophyLbl.Parent = wallet

	subEconomyLbl = Instance.new("TextLabel")
	subEconomyLbl.Size = UDim2.new(1, -24, 0, 16)
	subEconomyLbl.Position = UDim2.fromOffset(12, 36)
	subEconomyLbl.BackgroundTransparency = 1
	subEconomyLbl.Text = "BLUR × PORSCHE  •  KURUCU VIP"
	subEconomyLbl.TextColor3 = Color3.fromRGB(0, 232, 255)
	subEconomyLbl.TextXAlignment = Enum.TextXAlignment.Left
	subEconomyLbl.Font = Enum.Font.GothamBold
	subEconomyLbl.TextSize = 10
	subEconomyLbl.Parent = wallet

	local pFeed = Instance.new("Frame")
	pFeed.Size = UDim2.fromOffset(220, 52)
	pFeed.Position = UDim2.fromOffset(14, 70)
	pFeed.BackgroundTransparency = 1
	pFeed.Parent = gui
	local pLayout = Instance.new("UIListLayout", pFeed)
	pLayout.Padding = UDim.new(0, 4)
	payoutFeedStack = pFeed

	local nStack = Instance.new("Frame")
	nStack.Size = UDim2.fromOffset(248, 96)
	nStack.Position = UDim2.new(1, -262, 0, 74)
	nStack.BackgroundTransparency = 1
	nStack.Parent = gui
	local nLayout = Instance.new("UIListLayout", nStack)
	nLayout.Padding = UDim.new(0, 6)
	notifyStack = nStack

	-- =========================================================================
	-- EKRAN 1: 3D PORSCHE LOBI GARAJ ARAYUZU (Sade, şık, Forza/GT tarzı)
	-- =========================================================================
	local lRoot = Instance.new("Frame")
	lRoot.Name = "LobbyUI"
	lRoot.Size = UDim2.fromScale(1, 1)
	lRoot.BackgroundTransparency = 1
	lRoot.Parent = gui
	lobbyRoot = lRoot

	-- Tam Ekran 360° Arac Cevirme & Yakinlastirma Dokunmatik/Fare Alani (Butonlarin arkasinda ZIndex=0)
	local orbitCatcher = Instance.new("TextButton")
	orbitCatcher.Name = "Orbit360Catcher"
	orbitCatcher.Size = UDim2.fromScale(1, 1)
	orbitCatcher.BackgroundTransparency = 1
	orbitCatcher.Text = ""
	orbitCatcher.AutoButtonColor = false
	orbitCatcher.ZIndex = 0
	orbitCatcher.Parent = lRoot

	orbitCatcher.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1
			or inp.UserInputType == Enum.UserInputType.MouseButton2
			or inp.UserInputType == Enum.UserInputType.Touch
		then
			isOrbitDragging = true
			lastOrbitPointer = Vector2.new(inp.Position.X, inp.Position.Y)
			lastManualOrbitClock = os.clock()
		end
	end)

	-- Ust-Orta 360° Kamera Kontrol Cubugu (Surukle, tekerlek / ➖➕ ile yakinlastir/uzaklastir!)
	local camBar = Instance.new("Frame")
	camBar.Size = UDim2.fromOffset(458, 34)
	camBar.Position = UDim2.new(0.5, -229, 0, 12)
	camBar.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	camBar.BackgroundTransparency = 0.20
	camBar.Parent = lRoot
	styleSleekCard(camBar, Color3.fromRGB(58, 78, 112), 17)

	local camHint = Instance.new("TextLabel")
	camHint.Size = UDim2.fromOffset(172, 34)
	camHint.Position = UDim2.fromOffset(12, 0)
	camHint.BackgroundTransparency = 1
	camHint.Text = "🔄 360° • Tekerlek Zoom"
	camHint.TextColor3 = Color3.fromRGB(190, 208, 236)
	camHint.TextXAlignment = Enum.TextXAlignment.Left
	camHint.Font = Enum.Font.GothamBold
	camHint.TextSize = 11
	camHint.Parent = camBar

	local function snapOrbitAngle(relYaw: number, pitchDeg: number, dist: number)
		lobbyOrbitYaw = lobbyTurntableYaw + relYaw
		lobbyOrbitPitch = math.rad(pitchDeg)
		lobbyOrbitDist = dist
	end

	makeButton("On", camBar, UDim2.fromOffset(42, 22), UDim2.fromOffset(186, 6), Color3.fromRGB(32, 42, 64), nil, 11).MouseButton1Click:Connect(function()
		snapOrbitAngle(math.pi, 13, 23.0)
	end)
	makeButton("Yan", camBar, UDim2.fromOffset(42, 22), UDim2.fromOffset(232, 6), Color3.fromRGB(32, 42, 64), nil, 11).MouseButton1Click:Connect(function()
		snapOrbitAngle(math.pi * 0.5, 12, 24.5)
	end)
	makeButton("Arka", camBar, UDim2.fromOffset(44, 22), UDim2.fromOffset(278, 6), Color3.fromRGB(32, 42, 64), nil, 11).MouseButton1Click:Connect(function()
		snapOrbitAngle(0, 15, 23.0)
	end)
	makeButton("Ust", camBar, UDim2.fromOffset(40, 22), UDim2.fromOffset(326, 6), Color3.fromRGB(32, 42, 64), nil, 11).MouseButton1Click:Connect(function()
		snapOrbitAngle(math.rad(145), 34, 27.5)
	end)
	makeButton("➕", camBar, UDim2.fromOffset(36, 22), UDim2.fromOffset(372, 6), Color3.fromRGB(0, 136, 198), nil, 12).MouseButton1Click:Connect(function()
		lobbyOrbitDist = math.clamp(lobbyOrbitDist - 3.2, 11.0, 40.0)
	end)
	makeButton("➖", camBar, UDim2.fromOffset(36, 22), UDim2.fromOffset(412, 6), Color3.fromRGB(0, 136, 198), nil, 12).MouseButton1Click:Connect(function()
		lobbyOrbitDist = math.clamp(lobbyOrbitDist + 3.2, 11.0, 40.0)
	end)

	-- Sag-Ust Secili Pist Rozeti (Tiklayinca 7 Haritalik Pist Secme Ekranini Acar!)
	local mapBadge = Instance.new("TextButton")
	mapBadge.Size = UDim2.fromOffset(294, 54)
	mapBadge.Position = UDim2.new(1, -308, 0, 12)
	mapBadge.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	mapBadge.BackgroundTransparency = 0.16
	mapBadge.Text = ""
	mapBadge.AutoButtonColor = true
	mapBadge.Parent = lRoot
	styleSleekCard(mapBadge, Color3.fromRGB(0, 215, 255), 12)
	mapBadge.MouseButton1Click:Connect(function()
		toggleDrawer("tracks")
	end)

	lobbyDailyMapLbl = Instance.new("TextLabel")
	lobbyDailyMapLbl.Size = UDim2.new(1, -20, 0, 22)
	lobbyDailyMapLbl.Position = UDim2.fromOffset(10, 6)
	lobbyDailyMapLbl.BackgroundTransparency = 1
	lobbyDailyMapLbl.Text = "🗺️ SECILI PIST: FD Irwindale — House of Drift"
	lobbyDailyMapLbl.TextColor3 = Color3.fromRGB(0, 228, 255)
	lobbyDailyMapLbl.TextXAlignment = Enum.TextXAlignment.Right
	lobbyDailyMapLbl.Font = Enum.Font.GothamBlack
	lobbyDailyMapLbl.TextSize = 12
	lobbyDailyMapLbl.Parent = mapBadge

	lobbyDailyTimerLbl = Instance.new("TextLabel")
	lobbyDailyTimerLbl.Size = UDim2.new(1, -20, 0, 16)
	lobbyDailyTimerLbl.Position = UDim2.fromOffset(10, 28)
	lobbyDailyTimerLbl.BackgroundTransparency = 1
	lobbyDailyTimerLbl.Text = "Herkese Acik Tek Harita  •  Degisime: 12s 00dk"
	lobbyDailyTimerLbl.TextColor3 = Color3.fromRGB(174, 188, 214)
	lobbyDailyTimerLbl.TextXAlignment = Enum.TextXAlignment.Right
	lobbyDailyTimerLbl.Font = Enum.Font.GothamMedium
	lobbyDailyTimerLbl.TextSize = 10
	lobbyDailyTimerLbl.Parent = mapBadge

	-- Alt-Orta Secili Porsche Hiz / Drift Orani Karti + Lobi Kontrol Cubugu (Pist Secme Dahil!)
	local lobbyDock = Instance.new("Frame")
	lobbyDock.Size = UDim2.fromOffset(656, 128)
	lobbyDock.Position = UDim2.new(0.5, -328, 1, -142)
	lobbyDock.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	lobbyDock.BackgroundTransparency = 0.14
	lobbyDock.Parent = lRoot
	styleSleekCard(lobbyDock, Color3.fromRGB(64, 88, 124), 14)

	lobbyCarNameLbl = Instance.new("TextLabel")
	lobbyCarNameLbl.Size = UDim2.fromOffset(250, 24)
	lobbyCarNameLbl.Position = UDim2.fromOffset(16, 10)
	lobbyCarNameLbl.BackgroundTransparency = 1
	lobbyCarNameLbl.Text = "Weissach 944 Turbo"
	lobbyCarNameLbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lobbyCarNameLbl.TextXAlignment = Enum.TextXAlignment.Left
	lobbyCarNameLbl.Font = Enum.Font.GothamBlack
	lobbyCarNameLbl.TextSize = 17
	lobbyCarNameLbl.Parent = lobbyDock

	lobbyCarStyleLbl = Instance.new("TextLabel")
	lobbyCarStyleLbl.Size = UDim2.fromOffset(265, 16)
	lobbyCarStyleLbl.Position = UDim2.fromOffset(16, 34)
	lobbyCarStyleLbl.BackgroundTransparency = 1
	lobbyCarStyleLbl.Text = "Dengeli  •  +$150/dk Galeri"
	lobbyCarStyleLbl.TextColor3 = Color3.fromRGB(115, 242, 182)
	lobbyCarStyleLbl.TextXAlignment = Enum.TextXAlignment.Left
	lobbyCarStyleLbl.Font = Enum.Font.GothamBold
	lobbyCarStyleLbl.TextSize = 11
	lobbyCarStyleLbl.Parent = lobbyDock

	-- Hiz Cubugu
	local spdTitle = Instance.new("TextLabel")
	spdTitle.Size = UDim2.fromOffset(42, 16)
	spdTitle.Position = UDim2.fromOffset(336, 12)
	spdTitle.BackgroundTransparency = 1
	spdTitle.Text = "HIZ"
	spdTitle.TextColor3 = Color3.fromRGB(168, 182, 210)
	spdTitle.TextXAlignment = Enum.TextXAlignment.Left
	spdTitle.Font = Enum.Font.GothamBold
	spdTitle.TextSize = 10
	spdTitle.Parent = lobbyDock

	local spdTrack = Instance.new("Frame")
	spdTrack.Size = UDim2.fromOffset(180, 7)
	spdTrack.Position = UDim2.fromOffset(382, 16)
	spdTrack.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
	spdTrack.BorderSizePixel = 0
	spdTrack.Parent = lobbyDock
	Instance.new("UICorner", spdTrack).CornerRadius = UDim.new(1, 0)

	lobbySpeedBar = Instance.new("Frame")
	lobbySpeedBar.Size = UDim2.fromScale(0.4, 1)
	lobbySpeedBar.BackgroundColor3 = Color3.fromRGB(0, 224, 255)
	lobbySpeedBar.BorderSizePixel = 0
	lobbySpeedBar.Parent = spdTrack
	Instance.new("UICorner", lobbySpeedBar).CornerRadius = UDim.new(1, 0)

	lobbySpeedVal = Instance.new("TextLabel")
	lobbySpeedVal.Size = UDim2.fromOffset(72, 16)
	lobbySpeedVal.Position = UDim2.fromOffset(568, 12)
	lobbySpeedVal.BackgroundTransparency = 1
	lobbySpeedVal.Text = "216 KM/H"
	lobbySpeedVal.TextColor3 = Color3.fromRGB(240, 246, 255)
	lobbySpeedVal.TextXAlignment = Enum.TextXAlignment.Right
	lobbySpeedVal.Font = Enum.Font.GothamBold
	lobbySpeedVal.TextSize = 11
	lobbySpeedVal.Parent = lobbyDock

	-- Drift Orani Cubugu
	local drfTitle = Instance.new("TextLabel")
	drfTitle.Size = UDim2.fromOffset(42, 16)
	drfTitle.Position = UDim2.fromOffset(336, 34)
	drfTitle.BackgroundTransparency = 1
	drfTitle.Text = "DRIFT"
	drfTitle.TextColor3 = Color3.fromRGB(168, 182, 210)
	drfTitle.TextXAlignment = Enum.TextXAlignment.Left
	drfTitle.Font = Enum.Font.GothamBold
	drfTitle.TextSize = 10
	drfTitle.Parent = lobbyDock

	local drfTrack = Instance.new("Frame")
	drfTrack.Size = UDim2.fromOffset(180, 7)
	drfTrack.Position = UDim2.fromOffset(382, 38)
	drfTrack.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
	drfTrack.BorderSizePixel = 0
	drfTrack.Parent = lobbyDock
	Instance.new("UICorner", drfTrack).CornerRadius = UDim.new(1, 0)

	lobbyDriftBar = Instance.new("Frame")
	lobbyDriftBar.Size = UDim2.fromScale(0.56, 1)
	lobbyDriftBar.BackgroundColor3 = Color3.fromRGB(242, 72, 168)
	lobbyDriftBar.BorderSizePixel = 0
	lobbyDriftBar.Parent = drfTrack
	Instance.new("UICorner", lobbyDriftBar).CornerRadius = UDim.new(1, 0)

	lobbyDriftVal = Instance.new("TextLabel")
	lobbyDriftVal.Size = UDim2.fromOffset(72, 16)
	lobbyDriftVal.Position = UDim2.fromOffset(568, 34)
	lobbyDriftVal.BackgroundTransparency = 1
	lobbyDriftVal.Text = "%56"
	lobbyDriftVal.TextColor3 = Color3.fromRGB(240, 246, 255)
	lobbyDriftVal.TextXAlignment = Enum.TextXAlignment.Right
	lobbyDriftVal.Font = Enum.Font.GothamBold
	lobbyDriftVal.TextSize = 11
	lobbyDriftVal.Parent = lobbyDock

	-- Lobi Alt Aksiyon Butonlari (Cocuk dostu net isimler!)
	makeTemplateMenuButton(tplPlayBtn, "🚗 ARABA SEÇ", lobbyDock, UDim2.fromOffset(112, 44), UDim2.fromOffset(12, 70), Color3.fromRGB(0, 188, 255), 12).MouseButton1Click:Connect(function()
		toggleDrawer("cars")
	end)
	makeTemplateMenuButton(tplPlayBtn, "🎨 SÜSLE", lobbyDock, UDim2.fromOffset(116, 44), UDim2.fromOffset(130, 70), Color3.fromRGB(255, 42, 128), 12).MouseButton1Click:Connect(function()
		toggleDrawer("mods")
	end)
	makeTemplateMenuButton(tplPlayBtn, "🗺️ PİST SEÇ", lobbyDock, UDim2.fromOffset(114, 44), UDim2.fromOffset(252, 70), Color3.fromRGB(255, 164, 24), 12).MouseButton1Click:Connect(function()
		toggleDrawer("tracks")
	end)
	makeTemplateMenuButton(tplPlayBtn, "🎁 ÖDÜL", lobbyDock, UDim2.fromOffset(96, 44), UDim2.fromOffset(372, 70), Color3.fromRGB(168, 78, 255), 12).MouseButton1Click:Connect(function()
		toggleDrawer("rewards")
	end)
	local joinMapBtn = makeTemplateMenuButton(tplPlayBtn, "▶ OYNA!", lobbyDock, UDim2.fromOffset(170, 44), UDim2.fromOffset(474, 70), Color3.fromRGB(36, 224, 138), 15)
	joinMapBtn.MouseButton1Click:Connect(function()
		local targetMapId = dailyMapInfo and dailyMapInfo.id or nil
		local targetMapName = tostring((dailyMapInfo and dailyMapInfo.name) or "Pist")
		setLoadingOverlay(true, targetMapName .. " Işıkları & Dokuları Yükleniyor...", 0.10)
		local jl = joinMapBtn:FindFirstChild("TextLabel") :: TextLabel?
		if jl then jl.Text = "AÇILIYOR..." else joinMapBtn.Text = "AÇILIYOR..." end
		local ok, res = pcall(function()
			return Remotes.getFunction("JoinOpenMap"):InvokeServer(targetMapId)
		end)
		if jl then jl.Text = "▶ OYNA!" else joinMapBtn.Text = "▶ OYNA!" end
		if ok and type(res) == "table" and res.ok then
			if res.dailyMap then
				UIController.setDailyMapInfo(res.dailyMap)
			end
			UIController.setInLobby(false)
			task.spawn(function()
				preloadMapAndReveal(targetMapName .. " Işıkları & Dokuları Yükleniyor...", 7.0)
				DriftController.realignToCarCFrame()
			end)
		else
			setLoadingOverlay(false)
		end
	end)

	-- Tam Ekran Neon Yukleme Ekrani (Harita isiklari & dokulari hazir olmadan acilmaz!)
	local loadBg = Instance.new("Frame")
	loadBg.Name = "LoadingOverlay"
	loadBg.Size = UDim2.fromScale(1, 1)
	loadBg.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	loadBg.BackgroundTransparency = 0
	loadBg.ZIndex = 90
	loadBg.Visible = true
	loadBg.Parent = gui
	loadingOverlay = loadBg

	local spinLbl = Instance.new("TextLabel")
	spinLbl.Size = UDim2.fromOffset(72, 72)
	spinLbl.Position = UDim2.new(0.5, -36, 0.5, -78)
	spinLbl.BackgroundTransparency = 1
	spinLbl.Text = "⟳"
	spinLbl.TextColor3 = Color3.fromRGB(0, 238, 255)
	spinLbl.Font = Enum.Font.GothamBlack
	spinLbl.TextScaled = true
	spinLbl.ZIndex = 91
	spinLbl.Parent = loadBg
	loadingSpinner = spinLbl

	local msgLbl = Instance.new("TextLabel")
	msgLbl.Size = UDim2.fromOffset(420, 28)
	msgLbl.Position = UDim2.new(0.5, -210, 0.5, 4)
	msgLbl.BackgroundTransparency = 1
	msgLbl.Text = "Işıklar & Dokular Yükleniyor..."
	msgLbl.TextColor3 = Color3.fromRGB(238, 246, 255)
	msgLbl.Font = Enum.Font.GothamBlack
	msgLbl.TextSize = 15
	msgLbl.ZIndex = 91
	msgLbl.Parent = loadBg
	loadingMsgLbl = msgLbl

	local barTrack = Instance.new("Frame")
	barTrack.Size = UDim2.fromOffset(280, 8)
	barTrack.Position = UDim2.new(0.5, -140, 0.5, 40)
	barTrack.BackgroundColor3 = Color3.fromRGB(24, 30, 48)
	barTrack.ZIndex = 91
	barTrack.Parent = loadBg
	Instance.new("UICorner", barTrack).CornerRadius = UDim.new(1, 0)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0.10, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(0, 238, 255)
	barFill.ZIndex = 92
	barFill.Parent = barTrack
	Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
	loadingBarFill = barFill

	task.spawn(function()
		preloadMapAndReveal("Garaj Işıkları & Araç Dokuları Yükleniyor...", 5.0)
	end)

	-- =========================================================================
	-- EKRAN 2: ACIK HARITA SURUS HUD (Ultra-Sade & Ferah)
	-- =========================================================================
	local dRoot = Instance.new("Frame")
	dRoot.Name = "DrivingHUD"
	dRoot.Size = UDim2.fromScale(1, 1)
	dRoot.BackgroundTransparency = 1
	dRoot.Visible = false
	dRoot.Parent = gui
	drivingRoot = dRoot

	-- Ust-Orta Tek Satirlik Checkpoint / Tur / Yaris Durum Hapi
	local topPill = Instance.new("Frame")
	topPill.Size = UDim2.fromOffset(330, 34)
	topPill.Position = UDim2.new(0.5, -165, 0, 12)
	topPill.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	topPill.BackgroundTransparency = 0.20
	topPill.Parent = dRoot
	styleSleekCard(topPill, Color3.fromRGB(64, 88, 124), 17)
	topStatusPill = topPill

	topStatusLbl = Instance.new("TextLabel")
	topStatusLbl.Size = UDim2.new(1, -24, 1, 0)
	topStatusLbl.Position = UDim2.fromOffset(12, 0)
	topStatusLbl.BackgroundTransparency = 1
	topStatusLbl.Text = "CP 1/10  •  Tur 0"
	topStatusLbl.TextColor3 = Color3.fromRGB(235, 242, 255)
	topStatusLbl.Font = Enum.Font.GothamBold
	topStatusLbl.TextSize = 12
	topStatusLbl.Parent = topPill

	raceJoinBtn = makeButton("KATIL", topPill, UDim2.fromOffset(68, 24), UDim2.new(1, -74, 0.5, -12), Color3.fromRGB(38, 192, 118), nil, 11)
	raceJoinBtn.Visible = false
	raceJoinBtn.MouseButton1Click:Connect(function()
		Remotes.getEvent("RaceAction"):FireServer("join")
	end)

	-- Yaris 3-2-1 Geri Sayim
	local cdLbl = Instance.new("TextLabel")
	cdLbl.Size = UDim2.fromOffset(240, 82)
	cdLbl.Position = UDim2.new(0.5, -120, 0.28, 0)
	cdLbl.BackgroundTransparency = 1
	cdLbl.Text = "3"
	cdLbl.TextColor3 = Color3.fromRGB(255, 208, 46)
	cdLbl.TextStrokeTransparency = 0.25
	cdLbl.Font = Enum.Font.GothamBlack
	cdLbl.TextScaled = true
	cdLbl.Visible = false
	cdLbl.Parent = dRoot
	countdownOverlay = cdLbl

	-- Aktif Drift Hapi (Sadece yanlarken belirir)
	local dp = Instance.new("Frame")
	dp.Size = UDim2.fromOffset(190, 30)
	dp.Position = UDim2.new(0.5, -95, 0, 76)
	dp.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	dp.BackgroundTransparency = 0.24
	dp.Visible = false
	dp.Parent = dRoot
	styleSleekCard(dp, Color3.fromRGB(0, 215, 255), 15)
	driftPill = dp

	driftScoreLbl = Instance.new("TextLabel")
	driftScoreLbl.Size = UDim2.new(1, -12, 1, 0)
	driftScoreLbl.Position = UDim2.fromOffset(6, 0)
	driftScoreLbl.BackgroundTransparency = 1
	driftScoreLbl.Text = "0 ×1"
	driftScoreLbl.TextColor3 = Color3.fromRGB(255, 224, 92)
	driftScoreLbl.Font = Enum.Font.GothamBlack
	driftScoreLbl.TextSize = 13
	driftScoreLbl.Parent = dp

	-- R Tusuyla Arabadan Indiginde Hemen Ustte Beliren "ARACA BIN [E / R]" Hapi
	local reBtn = makeButton("🚗 ARACA BIN (E / R)", dRoot, UDim2.fromOffset(172, 34), UDim2.new(0, 14, 1, -96), Color3.fromRGB(36, 188, 120), Color3.new(1, 1, 1), 12)
	reBtn.Visible = false
	reBtn.MouseButton1Click:Connect(function()
		Remotes.getEvent("SpawnCar"):FireServer()
	end)
	reenterCarBtn = reBtn

	-- Cocuklar Icin Tek Satirlik Super Kolay Tus Rehberi + Biriken Drift Odulu Karti
	local pendCard = Instance.new("Frame")
	pendCard.Size = UDim2.fromOffset(248, 30)
	pendCard.Position = UDim2.new(1, -262, 0, 14)
	pendCard.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
	pendCard.BackgroundTransparency = 0.14
	pendCard.Parent = dRoot
	styleSleekCard(pendCard, Color3.fromRGB(255, 208, 56), 15)

	pendingRewardLbl = Instance.new("TextLabel")
	pendingRewardLbl.Size = UDim2.new(1, -16, 1, 0)
	pendingRewardLbl.Position = UDim2.fromOffset(8, 0)
	pendingRewardLbl.BackgroundTransparency = 1
	pendingRewardLbl.Text = "🎁 Drift Ödülü: $0 (Menüde Al!)"
	pendingRewardLbl.TextColor3 = Color3.fromRGB(255, 218, 78)
	pendingRewardLbl.Font = Enum.Font.GothamBlack
	pendingRewardLbl.TextSize = 11
	pendingRewardLbl.Parent = pendCard

	local helpStrip = Instance.new("TextLabel")
	helpStrip.Size = UDim2.fromOffset(420, 20)
	helpStrip.Position = UDim2.new(0.5, -210, 0, 50)
	helpStrip.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	helpStrip.BackgroundTransparency = 0.32
	helpStrip.Text = "W Gaz  •  S Fren  •  A/D Yavaş Dön  •  SPACE Kaydır  •  F Güç  •  R İn/Bin"
	helpStrip.TextColor3 = Color3.fromRGB(238, 246, 255)
	helpStrip.Font = Enum.Font.GothamBold
	helpStrip.TextSize = 11
	helpStrip.Parent = dRoot
	Instance.new("UICorner", helpStrip).CornerRadius = UDim.new(1, 0)

	-- Sol-Alt Surus Cubugu (Cocuk dostu + 💬 sohbet/translate ac-kapa butonu!)
	local driveDock = Instance.new("Frame")
	driveDock.Size = UDim2.fromOffset(386, 40)
	driveDock.Position = UDim2.new(0, 14, 1, -54)
	driveDock.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	driveDock.BackgroundTransparency = 0.20
	driveDock.Parent = dRoot
	styleSleekCard(driveDock, Color3.fromRGB(58, 78, 112), 12)

	makeButton("🏠 Menü", driveDock, UDim2.fromOffset(66, 28), UDim2.fromOffset(6, 6), Color3.fromRGB(36, 152, 92), nil, 11).MouseButton1Click:Connect(function()
		Remotes.getEvent("ReturnToLobby"):FireServer()
		UIController.setInLobby(true)
	end)
	makeButton("🗺️ Pist", driveDock, UDim2.fromOffset(64, 28), UDim2.fromOffset(74, 6), Color3.fromRGB(0, 124, 182), nil, 11).MouseButton1Click:Connect(function()
		toggleDrawer("tracks")
	end)
	makeButton("🏁 Yaris", driveDock, UDim2.fromOffset(70, 28), UDim2.fromOffset(142, 6), Color3.fromRGB(28, 128, 86), nil, 11).MouseButton1Click:Connect(function()
		toggleDrawer("race")
	end)
	makeButton("🎁 Odul", driveDock, UDim2.fromOffset(66, 28), UDim2.fromOffset(216, 6), Color3.fromRGB(26, 34, 52), nil, 11).MouseButton1Click:Connect(function()
		toggleDrawer("rewards")
	end)
	local cBtn = makeButton("💬", driveDock, UDim2.fromOffset(44, 28), UDim2.fromOffset(286, 6), Color3.fromRGB(26, 34, 52), nil, 12)
	cBtn.MouseButton1Click:Connect(function()
		setChatVisible(not chatOpen)
	end)
	chatToggleBtn = cBtn
	makeButton("⚙️", driveDock, UDim2.fromOffset(44, 28), UDim2.fromOffset(334, 6), Color3.fromRGB(26, 34, 52), nil, 12).MouseButton1Click:Connect(function()
		toggleDrawer("settings")
	end)

	-- Alt-Orta BLUR 3'lu Holografik Power-Up Yuvasi ([F / 1] SURGE • [2] SHUNT • [3] BARGE / SHIELD)
	local blurRack = Instance.new("Frame")
	blurRack.Name = "BlurPowerupRack"
	blurRack.Size = UDim2.fromOffset(258, 72)
	blurRack.Position = UDim2.new(0.5, -129, 1, -86)
	blurRack.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	blurRack.BackgroundTransparency = 0.22
	blurRack.Parent = dRoot
	styleSleekCard(blurRack, Color3.fromRGB(0, 238, 255), 14)

	local bStatus = Instance.new("TextLabel")
	bStatus.Size = UDim2.new(1, -16, 0, 14)
	bStatus.Position = UDim2.fromOffset(8, 3)
	bStatus.BackgroundTransparency = 1
	bStatus.Text = "BLUR POWER-UPS  •  [F / 1-2-3] KULLAN"
	bStatus.TextColor3 = Color3.fromRGB(0, 238, 255)
	bStatus.Font = Enum.Font.GothamBlack
	bStatus.TextSize = 9
	bStatus.Parent = blurRack
	blurStatusLbl = bStatus

	table.clear(blurSlotFrames)
	for sIdx = 1, 3 do
		local sf = Instance.new("Frame")
		sf.Size = UDim2.fromOffset(76, 46)
		sf.Position = UDim2.fromOffset(10 + (sIdx - 1) * 81, 20)
		sf.BackgroundColor3 = Color3.fromRGB(14, 20, 34)
		sf.BackgroundTransparency = 0.16
		sf.Parent = blurRack
		Instance.new("UICorner", sf).CornerRadius = UDim.new(0, 10)
		local st = Instance.new("UIStroke", sf)
		st.Thickness = 2
		st.Color = Color3.fromRGB(52, 72, 106)

		local kl = Instance.new("TextLabel")
		kl.Size = UDim2.fromOffset(26, 14)
		kl.Position = UDim2.fromOffset(5, 2)
		kl.BackgroundTransparency = 1
		kl.Text = (sIdx == 1) and "F/1" or tostring(sIdx)
		kl.TextColor3 = Color3.fromRGB(150, 174, 210)
		kl.TextXAlignment = Enum.TextXAlignment.Left
		kl.Font = Enum.Font.GothamBlack
		kl.TextSize = 9
		kl.Parent = sf

		local ic = Instance.new("TextLabel")
		ic.Size = UDim2.fromOffset(30, 28)
		ic.Position = UDim2.fromOffset(6, 14)
		ic.BackgroundTransparency = 1
		ic.Text = "•"
		ic.TextColor3 = Color3.new(1, 1, 1)
		ic.Font = Enum.Font.GothamBlack
		ic.TextSize = 18
		ic.Parent = sf

		local nl = Instance.new("TextLabel")
		nl.Size = UDim2.fromOffset(40, 28)
		nl.Position = UDim2.fromOffset(33, 14)
		nl.BackgroundTransparency = 1
		nl.Text = "BOS"
		nl.TextColor3 = Color3.fromRGB(130, 148, 180)
		nl.TextXAlignment = Enum.TextXAlignment.Left
		nl.Font = Enum.Font.GothamBlack
		nl.TextSize = 9
		nl.Parent = sf

		local hit = Instance.new("TextButton")
		hit.Size = UDim2.fromScale(1, 1)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.Parent = sf
		attachTemplateSpring(sf, hit, 1.07)
		hit.MouseButton1Click:Connect(function()
			DriftController.useBlurPowerup(sIdx)
		end)

		table.insert(blurSlotFrames, { frame = sf, stroke = st, icon = ic, nameLbl = nl, keyLbl = kl })
	end

	-- Sag-Alt Hizli Butonlar: 💡 Far • 📯 Korna • 🎵 Radyo (Cocuklar icin tek tikla!)
	local quickBar = Instance.new("Frame")
	quickBar.Name = "QuickActionBar"
	quickBar.Size = UDim2.fromOffset(224, 34)
	quickBar.Position = UDim2.new(1, -238, 1, -130)
	quickBar.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	quickBar.BackgroundTransparency = 0.16
	quickBar.Parent = dRoot
	styleSleekCard(quickBar, Color3.fromRGB(58, 78, 112), 12)

	local fb = makeButton("💡 Far", quickBar, UDim2.fromOffset(66, 24), UDim2.fromOffset(6, 5), Color3.fromRGB(232, 168, 32), Color3.fromRGB(18, 20, 28), 11)
	fb.MouseButton1Click:Connect(function()
		local on = DriftController.toggleLights()
		fb.BackgroundColor3 = on and Color3.fromRGB(232, 168, 32) or Color3.fromRGB(40, 48, 66)
		fb.TextColor3 = on and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(220, 228, 242)
	end)
	farBtnUI = fb

	local hb = makeButton("📯 Korna", quickBar, UDim2.fromOffset(70, 24), UDim2.fromOffset(76, 5), Color3.fromRGB(42, 54, 80), Color3.new(1, 1, 1), 11)
	hb.MouseButton1Click:Connect(function()
		DriftController.honk()
	end)

	local rb = makeButton("🎵 Radyo", quickBar, UDim2.fromOffset(68, 24), UDim2.fromOffset(150, 5), Color3.fromRGB(42, 54, 80), Color3.new(1, 1, 1), 11)
	rb.MouseButton1Click:Connect(function()
		local stationName = DriftController.cycleRadio()
		if stationName == "Kapalı" then
			rb.BackgroundColor3 = Color3.fromRGB(42, 54, 80)
			rb.Text = "🎵 Radyo"
		else
			rb.BackgroundColor3 = Color3.fromRGB(224, 48, 138)
			rb.Text = "🎵 Açık"
			UIController.pushToast("🎵 RADYO", stationName, Color3.fromRGB(255, 78, 172))
		end
	end)
	radioBtnUI = rb

	-- Ic Ice Gecme / Devir Kesici Uyari Hapi
	local ovLbl = Instance.new("TextLabel")
	ovLbl.Size = UDim2.fromOffset(230, 26)
	ovLbl.Position = UDim2.new(0.5, -115, 1, -120)
	ovLbl.BackgroundColor3 = Color3.fromRGB(218, 42, 62)
	ovLbl.BackgroundTransparency = 0.10
	ovLbl.Text = "⚡ ÇAKIŞMA! DEVİR KESİCİ!"
	ovLbl.TextColor3 = Color3.fromRGB(255, 248, 228)
	ovLbl.Font = Enum.Font.GothamBlack
	ovLbl.TextSize = 11
	ovLbl.Visible = false
	ovLbl.Parent = dRoot
	Instance.new("UICorner", ovLbl).CornerRadius = UDim.new(1, 0)
	overlapAlertLbl = ovLbl

	-- Sag-Alt Minimal Porsche Dijital Kadran (Hiz, Sinirsiz Vites & %5 Max Devir Gostergesi)
	local spBox = Instance.new("Frame")
	spBox.Size = UDim2.fromOffset(224, 76)
	spBox.Position = UDim2.new(1, -238, 1, -90)
	spBox.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	spBox.BackgroundTransparency = 0.18
	spBox.Parent = dRoot
	styleSleekCard(spBox, Color3.fromRGB(58, 78, 112), 12)

	speedLbl = Instance.new("TextLabel")
	speedLbl.Size = UDim2.fromOffset(146, 30)
	speedLbl.Position = UDim2.fromOffset(12, 4)
	speedLbl.BackgroundTransparency = 1
	speedLbl.Text = "0 KM/H"
	speedLbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	speedLbl.Font = Enum.Font.GothamBlack
	speedLbl.TextSize = 20
	speedLbl.TextXAlignment = Enum.TextXAlignment.Left
	speedLbl.Parent = spBox

	rpmTextLbl = Instance.new("TextLabel")
	rpmTextLbl.Size = UDim2.fromOffset(154, 16)
	rpmTextLbl.Position = UDim2.fromOffset(12, 32)
	rpmTextLbl.BackgroundTransparency = 1
	rpmTextLbl.Text = "Otomatik Vites • Max 9000"
	rpmTextLbl.TextColor3 = Color3.fromRGB(156, 178, 208)
	rpmTextLbl.Font = Enum.Font.GothamBold
	rpmTextLbl.TextSize = 10
	rpmTextLbl.TextXAlignment = Enum.TextXAlignment.Left
	rpmTextLbl.Parent = spBox

	gearLbl = Instance.new("TextLabel")
	gearLbl.Size = UDim2.fromOffset(48, 38)
	gearLbl.Position = UDim2.new(1, -58, 0, 7)
	gearLbl.BackgroundColor3 = Color3.fromRGB(24, 30, 46)
	gearLbl.Text = "1"
	gearLbl.TextColor3 = Color3.fromRGB(0, 228, 255)
	gearLbl.Font = Enum.Font.GothamBlack
	gearLbl.TextScaled = true
	gearLbl.Parent = spBox
	local gCon = Instance.new("UITextSizeConstraint", gearLbl)
	gCon.MaxTextSize = 18
	Instance.new("UICorner", gearLbl).CornerRadius = UDim.new(0, 8)

	local rpmBg = Instance.new("Frame")
	rpmBg.Size = UDim2.new(1, -24, 0, 6)
	rpmBg.Position = UDim2.fromOffset(12, 54)
	rpmBg.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
	rpmBg.BorderSizePixel = 0
	rpmBg.Parent = spBox
	Instance.new("UICorner", rpmBg).CornerRadius = UDim.new(1, 0)

	rpmFill = Instance.new("Frame")
	rpmFill.Size = UDim2.fromScale(0.15, 1)
	rpmFill.BackgroundColor3 = Color3.fromRGB(0, 228, 255)
	rpmFill.BorderSizePixel = 0
	rpmFill.Parent = rpmBg
	Instance.new("UICorner", rpmFill).CornerRadius = UDim.new(1, 0)

	local nitroBg = Instance.new("Frame")
	nitroBg.Size = UDim2.new(1, -24, 0, 4)
	nitroBg.Position = UDim2.fromOffset(12, 64)
	nitroBg.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
	nitroBg.BorderSizePixel = 0
	nitroBg.Parent = spBox
	Instance.new("UICorner", nitroBg).CornerRadius = UDim.new(1, 0)

	nitroFill = Instance.new("Frame")
	nitroFill.Size = UDim2.fromScale(1, 1)
	nitroFill.BackgroundColor3 = Color3.fromRGB(238, 68, 162)
	nitroFill.BorderSizePixel = 0
	nitroFill.Parent = nitroBg
	Instance.new("UICorner", nitroFill).CornerRadius = UDim.new(1, 0)

	-- Ortak Cekmece Paneli (Hazir Roblox HUDKitTemplate RewardsWindow BodyStuds + PopScale Sablonu!)
	local df: Frame
	if tplWindow then
		df = tplWindow:Clone()
		for _, ch in ipairs(df:GetChildren()) do
			if ch.Name == "Header" or ch.Name == "Body" then
				ch:Destroy()
			end
		end
		df.AnchorPoint = Vector2.zero
		df.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
		df.BackgroundTransparency = 0.06
		local bs = df:FindFirstChild("BodyStuds") :: ImageLabel?
		if bs then
			bs.ImageColor3 = Color3.fromRGB(0, 185, 255)
			bs.ImageTransparency = 0.88
		end
		local es = df:FindFirstChild("EdgeStroke") :: UIStroke?
		if es then
			es.Color = Color3.fromRGB(0, 238, 255)
			es.Thickness = 2
		end
		drawerPopScale = df:FindFirstChild("PopScale") :: UIScale?
	else
		df = Instance.new("Frame")
		df.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
		df.BackgroundTransparency = 0.06
		styleSleekCard(df, Color3.fromRGB(0, 238, 255), 14)
	end
	df.Name = "BlurTemplateDrawer"
	df.Size = UDim2.fromOffset(494, 340)
	df.Position = UDim2.new(0.5, -247, 0.5, -210)
	df.Visible = false
	df.Parent = gui
	if not drawerPopScale then
		local ps = Instance.new("UIScale")
		ps.Parent = df
		drawerPopScale = ps
	end
	drawerFrame = df

	drawerTitle = Instance.new("TextLabel")
	drawerTitle.Size = UDim2.new(1, -54, 0, 34)
	drawerTitle.Position = UDim2.fromOffset(14, 6)
	drawerTitle.BackgroundTransparency = 1
	drawerTitle.Text = "MENU"
	drawerTitle.TextColor3 = Color3.fromRGB(0, 238, 255)
	drawerTitle.TextXAlignment = Enum.TextXAlignment.Left
	drawerTitle.Font = Enum.Font.GothamBlack
	drawerTitle.TextSize = 13
	drawerTitle.Parent = df

	local closeBtn = makeTemplateMenuButton(tplCloseBtn, "✕", df, UDim2.fromOffset(30, 30), UDim2.new(1, -38, 0, 7), Color3.fromRGB(255, 42, 118), 13)
	closeBtn.MouseButton1Click:Connect(function()
		df.Visible = false
		activeDrawer = nil
	end)

	drawerContent = Instance.new("ScrollingFrame")
	drawerContent.Size = UDim2.new(1, -20, 1, -50)
	drawerContent.Position = UDim2.fromOffset(10, 42)
	drawerContent.BackgroundTransparency = 1
	drawerContent.ScrollBarThickness = 5
	drawerContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
	drawerContent.CanvasSize = UDim2.new(0, 0, 0, 0)
	drawerContent.Parent = df
	local listLayout = Instance.new("UIListLayout", drawerContent)
	listLayout.Padding = UDim.new(0, 7)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder

	buildTouchControls(gui)

	PhotoModeController.setMainUIToggle(function(visible)
		if mainGui then
			mainGui.Enabled = visible
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if inLobby and input.UserInputType == Enum.UserInputType.MouseButton2 then
			isOrbitDragging = true
			lastOrbitPointer = Vector2.new(input.Position.X, input.Position.Y)
			lastManualOrbitClock = os.clock()
		end
		if gp or PhotoModeController.isOpen() then
			return
		end
		if input.KeyCode == Enum.KeyCode.T and not inLobby then
			toggleDrawer("settings")
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.MouseButton2
			or input.UserInputType == Enum.UserInputType.Touch
		then
			isOrbitDragging = false
		end
	end)

	UserInputService.TouchPinch:Connect(function(_positions, scale, _velocity, state)
		if not inLobby or PhotoModeController.isOpen() then
			return
		end
		if state == Enum.UserInputState.Begin then
			pinchStartDist = lobbyOrbitDist
		elseif state == Enum.UserInputState.Change and scale > 0.05 then
			lobbyOrbitDist = math.clamp(pinchStartDist / scale, 11.0, 40.0)
		end
	end)

	UserInputService.InputChanged:Connect(function(input, _gp)
		if not inLobby or PhotoModeController.isOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			-- Cekmece acikken imlec cekmece ustundeyse liste kaysin; bos alandaysa zoom yapsin!
			local overDrawer = false
			if drawerFrame and drawerFrame.Visible then
				local mp = input.Position
				local dp = drawerFrame.AbsolutePosition
				local ds = drawerFrame.AbsoluteSize
				overDrawer = (mp.X >= dp.X and mp.X <= dp.X + ds.X and mp.Y >= dp.Y and mp.Y <= dp.Y + ds.Y)
			end
			if not overDrawer then
				lobbyOrbitDist = math.clamp(lobbyOrbitDist - input.Position.Z * 2.2, 11.0, 40.0)
			end
		elseif isOrbitDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local cur = Vector2.new(input.Position.X, input.Position.Y)
			local delta = cur - lastOrbitPointer
			lastOrbitPointer = cur
			lobbyOrbitYaw -= delta.X * 0.0085
			lobbyOrbitPitch = math.clamp(lobbyOrbitPitch + delta.Y * 0.0065, math.rad(5), math.rad(54))
			lastManualOrbitClock = os.clock()
		end
	end)

	updateDrawerPlacement()
	updateModeVisibility()

	-- Sunucu hava durumu guncellemesi lobiyi karartmasin!
	Remotes.getEvent("WeatherUpdated").OnClientEvent:Connect(function()
		if inLobby then
			applyClientLightingPreset(true)
		end
	end)

	-- Canli Lobi 360° Interaktif Orbit Kamerasi + Surus Telemetri Dongusu
	RunService.RenderStepped:Connect(function(dt)
		local tel = DriftController.Telemetry

		if subEconomyLbl then
			local isOwner = (profile and profile.IsOwner == true) or GameConfig.isOwner(LocalPlayer)
			local totalKm = (profile and (profile.TotalKmDriven or 0) or 0)
			if isOwner then
				subEconomyLbl.Text = string.format("KURUCU VIP  •  %.1f KM", math.max(totalKm, tel.totalKm or 0))
			else
				local inc = computeLocalDealershipIncome(profile)
				subEconomyLbl.Text = string.format("+%s/dk Galeri  •  %.1f KM", formatCash(inc * cashMult), math.max(totalKm, tel.totalKm or 0))
			end
		end

		if loadingSpinner and isLoadingScreenActive then
			loadingSpinner.Rotation = (loadingSpinner.Rotation + dt * 280) % 360
		end

		if inLobby then
			-- Dokunulsa / Modifiye acik olsa bile arac surekli tatli tatli donmeye devam eder!
			if not isOrbitDragging then
				lobbyOrbitYaw += dt * 0.22
			end
			if lobbyPreviewCar and lobbyPreviewCar.Parent then
				lobbyPreviewCar:PivotTo(CFrame.new(LOBBY_PODIUM_POS.X, LOBBY_DISK_TOP_Y + lobbyPreviewOffsetY, LOBBY_PODIUM_POS.Z) * CFrame.Angles(0, lobbyTurntableYaw, 0))
			end
			local cam = workspace.CurrentCamera
			if cam and not PhotoModeController.isOpen() then
				cam.CameraType = Enum.CameraType.Scriptable
				local pivot = Vector3.new(LOBBY_PODIUM_POS.X, LOBBY_DISK_TOP_Y + lobbyPreviewOffsetY + 0.9, LOBBY_PODIUM_POS.Z)
				local cosP = math.cos(lobbyOrbitPitch)
				local offset = Vector3.new(
					math.sin(lobbyOrbitYaw) * cosP * lobbyOrbitDist,
					math.sin(lobbyOrbitPitch) * lobbyOrbitDist,
					math.cos(lobbyOrbitYaw) * cosP * lobbyOrbitDist
				)
				local baseCF = CFrame.lookAt(pivot + offset, pivot)
				-- Sagda Modifiye / Arac menusu acikken kamerayi hafif saga kaydir ki 3D Porsche soldaki genis alanda %100 acik gorunsun!
				local targetShift = (drawerFrame and drawerFrame.Visible) and 3.15 or 0
				lobbyCamRightShift += (targetShift - lobbyCamRightShift) * math.min(1, dt * 10)
				cam.CFrame = baseCF + baseCF.RightVector * lobbyCamRightShift
				cam.FieldOfView = 50
			end
			if lobbyDailyTimerLbl then
				local mapDrivers = 0
				for _, op in ipairs(raceState.onlinePlayers or {}) do
					if not op.inLobby then
						mapDrivers += 1
					end
				end
				lobbyDailyTimerLbl.Text = string.format("Tikla & Pist Degistir (%d Harita)  •  %d Surucu", #RoadNetwork.MAPS, mapDrivers)
			end
			return
		end

		if reenterCarBtn then
			reenterCarBtn.Visible = not tel.inCar
		end

		if pendingRewardLbl then
			local pc = math.floor(tel.pendingCash or 0)
			pendingRewardLbl.Text = (pc > 0)
				and string.format("🎁 Biriken: +%s (Menüde Al!)", formatCash(pc))
				or "🎁 Drift Ödülü: Menüye dönünce al!"
		end

		-- BLUR 3'lu Power-Up Slotu Canli Guncelleme
		local bState = DriftController.BlurState
		if blurStatusLbl then
			if bState.surgeTimer > 0 then
				blurStatusLbl.Text = string.format("⚡ HIZLANMA AKTİF! (%.1fs)", bState.surgeTimer)
				blurStatusLbl.TextColor3 = Color3.fromRGB(0, 245, 255)
			elseif bState.shieldTimer > 0 then
				blurStatusLbl.Text = string.format("🛡️ KALKAN AKTİF! (%.1fs)", bState.shieldTimer)
				blurStatusLbl.TextColor3 = Color3.fromRGB(56, 255, 168)
			else
				blurStatusLbl.Text = "GÜÇ KULLAN:  [F] veya [1-2-3]"
				blurStatusLbl.TextColor3 = Color3.fromRGB(0, 228, 255)
			end
		end
		for sIdx, slotUi in ipairs(blurSlotFrames) do
			local kind = bState.slots[sIdx]
			local meta = kind and BLUR_META[kind] or nil
			if meta then
				slotUi.stroke.Color = meta.color
				slotUi.icon.Text = meta.icon
				slotUi.icon.TextColor3 = meta.color
				slotUi.nameLbl.Text = meta.label
				slotUi.nameLbl.TextColor3 = Color3.fromRGB(242, 248, 255)
				slotUi.frame.BackgroundColor3 = meta.color:Lerp(Color3.fromRGB(10, 14, 26), 0.76)
			else
				slotUi.stroke.Color = Color3.fromRGB(44, 58, 86)
				slotUi.icon.Text = "•"
				slotUi.icon.TextColor3 = Color3.fromRGB(86, 104, 138)
				slotUi.nameLbl.Text = "BOS"
				slotUi.nameLbl.TextColor3 = Color3.fromRGB(108, 124, 156)
				slotUi.frame.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
			end
		end

		-- SURUS EKRANI GUNCELLEMELERI (Sinirsiz Vites + %5 Devir Dususu + Cakisma Devir Kesici!)
		if farBtnUI then
			local lOn = (tel.lightsOn ~= false)
			farBtnUI.BackgroundColor3 = lOn and Color3.fromRGB(232, 168, 32) or Color3.fromRGB(40, 48, 66)
			farBtnUI.TextColor3 = lOn and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(220, 228, 242)
		end
		if overlapAlertLbl then
			if tel.overlapCutActive then
				overlapAlertLbl.Visible = true
				overlapAlertLbl.Text = tel.overlapHeavySlow and "⚡ ÇAKIŞMA! YAVAŞLATILIYOR" or "⚡ ÇAKIŞMA! DEVİR KESİCİ"
			else
				overlapAlertLbl.Visible = false
			end
		end
		if speedLbl then
			speedLbl.Text = tostring(tel.speedKmh) .. " KM/H"
		end
		if rpmTextLbl then
			if tel.overlapCutActive then
				rpmTextLbl.Text = "DEVİR KESİCİ AKTİF!"
				rpmTextLbl.TextColor3 = Color3.fromRGB(255, 86, 86)
			elseif tel.isDrifting then
				rpmTextLbl.Text = string.format("Kayma: %d°  •  Max %d", tel.angleDeg, tonumber(tel.redline) or 8000)
				rpmTextLbl.TextColor3 = Color3.fromRGB(255, 214, 72)
			else
				rpmTextLbl.Text = string.format("Max Devir: %d  •  %s", tonumber(tel.redline) or 8000, tel.manualMode and "Manuel" or "Oto")
				rpmTextLbl.TextColor3 = Color3.fromRGB(168, 192, 220)
			end
		end
		if gearLbl then
			gearLbl.Text = (tel.gear == -1 and "R") or (tel.gear == 0 and "N") or tostring(tel.gear)
			if tel.isShifting then
				gearLbl.BackgroundColor3 = Color3.fromRGB(255, 198, 56)
				gearLbl.TextColor3 = Color3.fromRGB(16, 20, 30)
			elseif tel.shiftLight then
				gearLbl.BackgroundColor3 = Color3.fromRGB(196, 36, 56)
				gearLbl.TextColor3 = Color3.fromRGB(255, 245, 245)
			else
				gearLbl.BackgroundColor3 = Color3.fromRGB(24, 30, 46)
				gearLbl.TextColor3 = Color3.fromRGB(0, 228, 255)
			end
		end
		if rpmFill then
			rpmFill.Size = UDim2.fromScale(math.clamp(tel.rpm or 0, 0.04, 1), 1)
			rpmFill.BackgroundColor3 = tel.shiftLight and Color3.fromRGB(255, 64, 76)
				or ((tel.rpm or 0) > 0.74 and Color3.fromRGB(255, 196, 58) or Color3.fromRGB(0, 228, 255))
		end
		if nitroFill then
			nitroFill.Size = UDim2.fromScale(math.clamp(tel.nitro / 100, 0, 1), 1)
		end
		if driftPill and driftScoreLbl then
			if tel.comboScore > 45 then
				driftPill.Visible = true
				local tTag = tel.tandemActive and ("  •  TANDEM ×" .. tostring(tel.tandemMult)) or ""
				driftScoreLbl.Text = string.format("%d ×%d  (%d°)%s", tel.comboScore, tel.comboMult, tel.angleDeg, tTag)
			else
				driftPill.Visible = false
			end
		end

		-- Ust Durum Hapi & Siradaki Duvarsiz Checkpoint Zemin Isareti
		local amInRace = false
		local myRank = 1
		local myRaceCp = 0
		local totalRaceCp = 10
		for _, s in ipairs(raceState.standings or {}) do
			if s.userId == LocalPlayer.UserId then
				amInRace = true
				myRank = s.rank or 1
				myRaceCp = s.cp or 0
				totalRaceCp = s.totalCp or 10
				break
			end
		end

		if topStatusLbl and raceJoinBtn and topStatusPill then
			if raceState.phase == "lobby" then
				topStatusLbl.Size = UDim2.new(1, amInRace and -24 or -88, 1, 0)
				topStatusLbl.Text = string.format("🏁 Yaris Basliyor (%d sn) • %d Surucu", tonumber(raceState.timeLeft) or 0, #(raceState.standings or {}))
				raceJoinBtn.Visible = not amInRace
			elseif amInRace and raceState.phase == "active" then
				topStatusLbl.Size = UDim2.new(1, -24, 1, 0)
				topStatusLbl.Text = string.format("🏁 SIRA #%d/%d   •   CP %d/%d", myRank, math.max(1, #(raceState.standings or {})), myRaceCp, totalRaceCp)
				raceJoinBtn.Visible = false
			else
				topStatusLbl.Size = UDim2.new(1, -24, 1, 0)
				local bestTxt = (cpState.bestLapSec and cpState.bestLapSec > 0) and string.format("  •  En Iyi: %.1fs", cpState.bestLapSec) or ""
				topStatusLbl.Text = string.format("%s  •  CP %d/%d%s", tostring(dailyMapInfo.name or "Pist"), tonumber(cpState.nextCp) or 1, tonumber(cpState.totalCp) or 10, bestTxt)
				raceJoinBtn.Visible = false
			end
		end

		-- Siradaki asfalt checkpoint icin alcak, kucuk isaretci (Duvar degil, sadece 78x22 ufak hedef!)
		local targetCpPos: Vector3? = nil
		local targetCpIdx = tonumber(cpState.nextCp) or 1
		local targetCpTotal = tonumber(cpState.totalCp) or 10
		if amInRace and raceState.phase == "active" then
			local rNext = raceState.nextCheckpoints and raceState.nextCheckpoints[tostring(LocalPlayer.UserId)]
			if typeof(rNext) == "Vector3" then
				targetCpPos = rNext
				targetCpIdx = myRaceCp + 1
				targetCpTotal = totalRaceCp
			end
		elseif typeof(cpState.nextPos) == "Vector3" and cpState.nextPos.Magnitude > 1 then
			targetCpPos = cpState.nextPos
		end

		if checkpointPinPart and checkpointPinGui and checkpointPinTxt then
			if targetCpPos then
				checkpointPinPart.Position = targetCpPos + Vector3.new(0, 3.4, 0)
				checkpointPinTxt.Text = (targetCpIdx >= targetCpTotal) and "▼ BITIS" or ("▼ CP " .. tostring(targetCpIdx))
				checkpointPinTxt.TextColor3 = (targetCpIdx >= targetCpTotal) and Color3.fromRGB(255, 208, 52) or Color3.fromRGB(0, 228, 255)
				checkpointPinGui.Enabled = true
			else
				checkpointPinGui.Enabled = false
			end
		end
	end)
end

return UIController
