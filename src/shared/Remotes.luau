--!strict
-- Remotes.luau: Tum RemoteEvent ve RemoteFunction nesnelerini tek merkezde tanimlar

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "DriftMeetRemotes"

local EVENT_NAMES = {
	-- Drift, Surus & Multiplayer Gorsel Senkron
	"DriftTick",
	"DriftCommit",
	"DriftBanked",
	"ExhaustPop",
	"CarVisualSync",
	"FlipCar",
	"ExitCar",
	"SetGhostMode",
	"SpawnCar",
	"ApexHit",
	-- Gelismis Para Sistemi (Sur-Kazan, Hiz Radari, Yakin Makas, Oynama Suresi)
	"DriveDistanceTick",
	"NearMissTick",
	"EconomyPopup",
	"ClaimPlaytimeReward",
	-- Lobi & Gunluk Harita Katilim
	"ReturnToLobby",
	"CycleDailyMapTest",
	"DailyMapChanged",
	"CheckpointProgress",
	-- Multiplayer Yaris & Arkadasa Isinlanma
	"RaceAction",
	"RaceStateUpdated",
	"TeleportToPlayer",
	-- Bildirim & Senkron
	"ProfileUpdated",
	"Notify",
	"WeatherUpdated",
	"MeetStateUpdated",
	"PresetChatBroadcast",
	"PhotoTaken",
	"CrateResult",
	-- FTUE
	"FTUECompleteStep",
	-- Gorev / Gunluk / Sezon
	"ClaimDailyLogin",
	"ClaimQuest",
	"ClaimSeasonTier",
	-- Preset Chat
	"SendPresetChat",
	-- Street Meet
	"JoinMeet",
	"SubmitMeetVote",
	"TriggerTestMeet",
}

local FUNCTION_NAMES = {
	"GetInitialState",
	"JoinOpenMap",
	"SelectMap",
	"BuyCar",
	"BuyMod",
	"ApplyMods",
	"SavePreset",
	"LoadPreset",
	"OpenCrate",
	"RequestPurchase",
	"TeleportToZone",
}

local Remotes = {}

local cachedFolder: Folder? = nil

local function getFolder(): Folder
	if cachedFolder and cachedFolder.Parent then
		return cachedFolder
	end
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			cachedFolder = existing
		else
			local f = Instance.new("Folder")
			f.Name = FOLDER_NAME
			f.Parent = ReplicatedStorage
			cachedFolder = f
		end
		for _, name in ipairs(EVENT_NAMES) do
			if not cachedFolder:FindFirstChild(name) then
				local ev = Instance.new("RemoteEvent")
				ev.Name = name
				ev.Parent = cachedFolder
			end
		end
		for _, name in ipairs(FUNCTION_NAMES) do
			if not cachedFolder:FindFirstChild(name) then
				local fn = Instance.new("RemoteFunction")
				fn.Name = name
				fn.Parent = cachedFolder
			end
		end
	else
		cachedFolder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
	end
	return cachedFolder :: Folder
end

function Remotes.init()
	return getFolder()
end

function Remotes.getEvent(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.getFunction(name: string): RemoteFunction
	return getFolder():WaitForChild(name) :: RemoteFunction
end

Remotes.EVENT_NAMES = EVENT_NAMES
Remotes.FUNCTION_NAMES = FUNCTION_NAMES

return Remotes
