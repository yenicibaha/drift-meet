--!strict
-- PhotoModeController.luau: Pro Fotograf / Drone Kamera Modu (UI gizle, zoom, roll, DOF, 5 filtre, yagmur)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local DriftController = require(script.Parent:WaitForChild("DriftController"))
local WeatherFXController = require(script.Parent:WaitForChild("WeatherFXController"))

local PhotoModeController = {}

local FILTERS = {
	{ name = "Midnight Neon", sat = 0.22, contrast = 0.14, tint = Color3.fromRGB(220, 228, 255) },
	{ name = "Tokyo Cyber", sat = 0.35, contrast = 0.20, tint = Color3.fromRGB(245, 208, 255) },
	{ name = "Golden Hour", sat = 0.20, contrast = 0.10, tint = Color3.fromRGB(255, 226, 185) },
	{ name = "Clean", sat = 0.0, contrast = 0.0, tint = Color3.fromRGB(255, 255, 255) },
	{ name = "Noir", sat = -1.0, contrast = 0.25, tint = Color3.fromRGB(235, 235, 235) },
}

local isActive = false
local uiHidden = false
local camPos = Vector3.zero
local camYaw = 0
local camPitch = -0.15
local camRoll = 0
local camFov = 58
local filterIdx = 1
local rainRate = 190
local dofEnabled: boolean = false
local hasProPass: boolean = false

local photoGui: ScreenGui? = nil
local panelFrame: Frame? = nil
local mainUiToggleCallback: ((boolean) -> ())? = nil
local dofEffect: DepthOfFieldEffect? = nil

function PhotoModeController.setHasProPass(owns: boolean)
	hasProPass = owns
end

function PhotoModeController.setMainUIToggle(cb: (boolean) -> ())
	mainUiToggleCallback = cb
end

function PhotoModeController.isOpen(): boolean
	return isActive
end

local function applyFilter(idx: number)
	local cc = Lighting:FindFirstChild("DriftColorCorrection") :: ColorCorrectionEffect?
	if not cc then
		return
	end
	local f = FILTERS[idx] or FILTERS[1]
	cc.Saturation = f.sat
	cc.Contrast = f.contrast
	cc.TintColor = f.tint
end

local function restoreLighting()
	local cc = Lighting:FindFirstChild("DriftColorCorrection") :: ColorCorrectionEffect?
	if cc then
		cc.Saturation = 0.16
		cc.Contrast = 0.08
		cc.TintColor = Color3.fromRGB(232, 238, 255)
	end
	if dofEffect then
		dofEffect.Enabled = false
	end
	WeatherFXController.setPhotoRainOverride(nil)
end

local function makeBtn(text: string, parent: Instance, pos: UDim2, size: UDim2, bg: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = Color3.fromRGB(245, 248, 255)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.25, 0)
	c.Parent = b
	return b
end

local function buildUI()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "PhotoModeGui"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = pg

	local flash = Instance.new("Frame")
	flash.Name = "ShutterFlash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 10
	flash.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(420, 152)
	panel.Position = UDim2.new(0.5, -210, 1, -172)
	panel.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
	panel.BackgroundTransparency = 0.18
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
	local st = Instance.new("UIStroke", panel)
	st.Color = Color3.fromRGB(0, 232, 255)
	st.Thickness = 1.5

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 26)
	title.Position = UDim2.fromOffset(10, 6)
	title.BackgroundTransparency = 1
	title.Text = "FOTOGRAF MODU  (WASD Ucur • Q/E Yukari/Asagi • H UI Gizle)"
	title.TextColor3 = Color3.fromRGB(0, 232, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.Parent = panel

	local filterBtn = makeBtn("Filtre: Midnight Neon", panel, UDim2.fromOffset(12, 38), UDim2.fromOffset(192, 32), Color3.fromRGB(38, 44, 72))
	filterBtn.MouseButton1Click:Connect(function()
		filterIdx = (filterIdx % #FILTERS) + 1
		filterBtn.Text = "Filtre: " .. FILTERS[filterIdx].name
		applyFilter(filterIdx)
	end)

	local rainBtn = makeBtn("Yagmur: Orta", panel, UDim2.fromOffset(216, 38), UDim2.fromOffset(92, 32), Color3.fromRGB(38, 44, 72))
	rainBtn.MouseButton1Click:Connect(function()
		if rainRate == 190 then
			rainRate = 420
			rainBtn.Text = "Yagmur: Yogun"
		elseif rainRate == 420 then
			rainRate = 0
			rainBtn.Text = "Yagmur: Yok"
		else
			rainRate = 190
			rainBtn.Text = "Yagmur: Orta"
		end
		WeatherFXController.setPhotoRainOverride(rainRate)
	end)

	local dofBtn = makeBtn("DOF: Kapali", panel, UDim2.fromOffset(316, 38), UDim2.fromOffset(92, 32), Color3.fromRGB(38, 44, 72))
	dofBtn.MouseButton1Click:Connect(function()
		if not hasProPass then
			dofBtn.Text = "Pro Pass!"
			return
		end
		dofEnabled = not dofEnabled
		dofBtn.Text = dofEnabled and "DOF: Acik" or "DOF: Kapali"
		if not dofEffect then
			dofEffect = Instance.new("DepthOfFieldEffect")
			dofEffect.FocusDistance = 24
			dofEffect.InFocusRadius = 18
			dofEffect.FarIntensity = 0.55
			dofEffect.Parent = Lighting
		end
		dofEffect.Enabled = dofEnabled
	end)

	makeBtn("Zoom -", panel, UDim2.fromOffset(12, 78), UDim2.fromOffset(72, 28), Color3.fromRGB(32, 36, 56)).MouseButton1Click:Connect(function()
		camFov = math.clamp(camFov + 6, 28, 95)
	end)
	makeBtn("Zoom +", panel, UDim2.fromOffset(90, 78), UDim2.fromOffset(72, 28), Color3.fromRGB(32, 36, 56)).MouseButton1Click:Connect(function()
		camFov = math.clamp(camFov - 6, 28, 95)
	end)
	makeBtn("Yatir <", panel, UDim2.fromOffset(168, 78), UDim2.fromOffset(72, 28), Color3.fromRGB(32, 36, 56)).MouseButton1Click:Connect(function()
		camRoll = math.clamp(camRoll - 6, -30, 30)
	end)
	makeBtn("Yatir >", panel, UDim2.fromOffset(246, 78), UDim2.fromOffset(72, 28), Color3.fromRGB(32, 36, 56)).MouseButton1Click:Connect(function()
		camRoll = math.clamp(camRoll + 6, -30, 30)
	end)
	makeBtn("Duz", panel, UDim2.fromOffset(324, 78), UDim2.fromOffset(84, 28), Color3.fromRGB(32, 36, 56)).MouseButton1Click:Connect(function()
		camRoll = 0
		camFov = 58
	end)

	local snapBtn = makeBtn("KARE YAKALA", panel, UDim2.fromOffset(12, 112), UDim2.fromOffset(145, 32), Color3.fromRGB(255, 58, 168))
	snapBtn.MouseButton1Click:Connect(function()
		flash.BackgroundTransparency = 0.05
		task.spawn(function()
			for i = 1, 10 do
				task.wait(0.03)
				flash.BackgroundTransparency = i * 0.1
			end
			flash.BackgroundTransparency = 1
		end)
		Remotes.getEvent("PhotoTaken"):FireServer()
	end)

	local hideBtn = makeBtn("UI Gizle (H)", panel, UDim2.fromOffset(168, 112), UDim2.fromOffset(118, 32), Color3.fromRGB(52, 62, 92))
	hideBtn.MouseButton1Click:Connect(function()
		uiHidden = not uiHidden
		panel.Visible = not uiHidden
	end)

	local exitBtn = makeBtn("Cikis (P)", panel, UDim2.fromOffset(296, 112), UDim2.fromOffset(112, 32), Color3.fromRGB(200, 48, 68))
	exitBtn.MouseButton1Click:Connect(function()
		PhotoModeController.close()
	end)

	photoGui = gui
	panelFrame = panel
end

function PhotoModeController.open()
	if isActive then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	isActive = true
	uiHidden = false
	camPos = cam.CFrame.Position
	local rx, ry = cam.CFrame:ToEulerAnglesYXZ()
	camPitch = rx
	camYaw = ry
	camRoll = 0
	camFov = 58
	cam.CameraType = Enum.CameraType.Scriptable

	DriftController.setPhotoModeLocked(true)
	if mainUiToggleCallback then
		mainUiToggleCallback(false)
	end
	if photoGui and panelFrame then
		photoGui.Enabled = true
		panelFrame.Visible = true
	end
	applyFilter(filterIdx)
end

function PhotoModeController.close()
	if not isActive then
		return
	end
	isActive = false
	uiHidden = false
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
	end
	DriftController.setPhotoModeLocked(false)
	if photoGui then
		photoGui.Enabled = false
	end
	if mainUiToggleCallback then
		mainUiToggleCallback(true)
	end
	restoreLighting()
end

function PhotoModeController.toggle()
	if isActive then
		PhotoModeController.close()
	else
		PhotoModeController.open()
	end
end

function PhotoModeController.init()
	buildUI()

	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.P then
			PhotoModeController.toggle()
		elseif input.KeyCode == Enum.KeyCode.H and isActive and panelFrame then
			uiHidden = not uiHidden
			panelFrame.Visible = not uiHidden
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not isActive then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			camYaw -= input.Delta.X * 0.004
			camPitch = math.clamp(camPitch - input.Delta.Y * 0.004, -1.2, 1.2)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if not isActive then
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local speed = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 58 or 24
		local rotCF = CFrame.fromEulerAnglesYXZ(camPitch, camYaw, math.rad(camRoll))
		local move = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rotCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rotCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rotCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rotCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
		if move.Magnitude > 0 then
			camPos += move.Unit * speed * dt
		end
		cam.CFrame = CFrame.new(camPos) * rotCF
		cam.FieldOfView = camFov
	end)
end

return PhotoModeController
