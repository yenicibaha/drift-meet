--!strict
-- FTUEController.luau: Karmasayi onlemek icin sadece ilk kez haritaya ciktiginda tek satirlik kibar ipucu gosterir,
-- Lobi ekraninda hicbir ekstra afis cikarmaz.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DriftController = require(script.Parent:WaitForChild("DriftController"))

local FTUEController = {}

local step = 1
local choiceModal: Frame? = nil

local function refreshUI()
	if not choiceModal then
		return
	end
	choiceModal.Visible = (step == 3 and DriftController.Telemetry.inCar)
end

function FTUEController.setStep(newStep: number)
	step = newStep
	refreshUI()
end

function FTUEController.init()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "FTUEGui"
	gui.ResetOnSpawn = false
	gui.Parent = pg

	local modal = Instance.new("Frame")
	modal.Size = UDim2.fromOffset(380, 92)
	modal.Position = UDim2.new(0.5, -190, 0, 96)
	modal.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	modal.BackgroundTransparency = 0.12
	modal.Visible = false
	modal.Parent = gui
	Instance.new("UICorner", modal).CornerRadius = UDim.new(0, 12)
	local mst = Instance.new("UIStroke", modal)
	mst.Color = Color3.fromRGB(0, 224, 255)
	mst.Thickness = 1.2

	local hdr = Instance.new("TextLabel")
	hdr.Size = UDim2.new(1, -16, 0, 22)
	hdr.Position = UDim2.fromOffset(8, 6)
	hdr.BackgroundTransparency = 1
	hdr.Text = "ILK DRIFT ODULU — UCRETSIZ PARCA SEC:"
	hdr.TextColor3 = Color3.fromRGB(235, 242, 255)
	hdr.Font = Enum.Font.GothamBlack
	hdr.TextSize = 12
	hdr.Parent = modal

	for idx, choice in ipairs(GameConfig.FTUE_FREE_MOD_CHOICES) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(174, 48)
		btn.Position = UDim2.fromOffset(12 + (idx - 1) * 184, 34)
		btn.BackgroundColor3 = (idx == 1) and Color3.fromRGB(215, 165, 38) or Color3.fromRGB(0, 175, 235)
		btn.Text = choice.label
		btn.TextColor3 = Color3.fromRGB(14, 16, 26)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Parent = modal
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		btn.MouseButton1Click:Connect(function()
			Remotes.getEvent("FTUECompleteStep"):FireServer(3, choice.id)
			step = 4
			refreshUI()
		end)
	end

	choiceModal = modal

	task.spawn(function()
		while step < 4 do
			task.wait(0.35)
			if step <= 2 and DriftController.Telemetry.inCar and DriftController.Telemetry.comboScore >= GameConfig.FTUE_FIRST_DRIFT_TARGET then
				step = 3
				Remotes.getEvent("FTUECompleteStep"):FireServer(2)
				refreshUI()
			end
		end
	end)
end

return FTUEController
