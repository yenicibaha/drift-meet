--!strict
-- PresetChatService.luau: Yas dogrulama uyumlu hizli mesaj yayini + arac ustu neon balon

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local PresetChatCatalog = require(Shared:WaitForChild("PresetChatCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local AntiExploitService = require(script.Parent:WaitForChild("AntiExploitService"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

local PresetChatService = {}

local function showWorldBubble(player: Player, text: string, color: Color3)
	local target: BasePart? = nil
	local car = VehicleService.getPlayerCar(player)
	if car and car.PrimaryPart then
		target = car.PrimaryPart
	elseif player.Character and player.Character.PrimaryPart then
		target = player.Character.PrimaryPart
	end
	if not target then
		return
	end

	local old = target:FindFirstChild("PresetBubble")
	if old then
		old:Destroy()
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "PresetBubble"
	bb.Size = UDim2.fromOffset(220, 44)
	bb.StudsOffset = Vector3.new(0, 8.2, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 150
	bb.Parent = target

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(16, 18, 30)
	frame.BackgroundTransparency = 0.15
	frame.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.4, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 2
	stroke.Parent = frame

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.92, 0.9)
	lbl.Position = UDim2.fromScale(0.04, 0.05)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = frame

	task.delay(4.2, function()
		if bb.Parent then
			bb:Destroy()
		end
	end)
end

function PresetChatService.init()
	local sendEv = Remotes.getEvent("SendPresetChat")
	local broadcastEv = Remotes.getEvent("PresetChatBroadcast")

	sendEv.OnServerEvent:Connect(function(player, msgId)
		if type(msgId) ~= "string" then
			return
		end
		if not AntiExploitService.allow(player, "PresetChat", GameConfig.CHAT_COOLDOWN_SEC, 1) then
			return
		end
		local msg = PresetChatCatalog.BY_ID[msgId]
		if not msg then
			return
		end
		showWorldBubble(player, msg.text, msg.color)
		broadcastEv:FireAllClients({
			playerName = player.DisplayName,
			text = msg.text,
			color = { msg.color.R, msg.color.G, msg.color.B },
		})
	end)

	Players.PlayerRemoving:Connect(function(player)
		AntiExploitService.cleanupPlayer(player)
	end)
end

return PresetChatService
