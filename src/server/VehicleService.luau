--!strict
-- VehicleService.luau: Arac spawn, NetworkOwner, Ghost/Solid carpisma gruplari ve TextService plaka filtresi

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarBuilder = require(Shared:WaitForChild("CarBuilder"))
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModCatalog = require(Shared:WaitForChild("ModCatalog"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RoadNetwork = require(Shared:WaitForChild("RoadNetwork"))

local AntiExploitService = require(script.Parent:WaitForChild("AntiExploitService"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local VehicleService = {}

local GROUP_SOLID = "DriftCarsSolid"
local GROUP_GHOST = "DriftCarsGhost"

local activeCars: { [number]: Model } = {}
local carsFolder: Folder? = nil
local meetGhostOverride = false

local function ensureCollisionGroups()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP_SOLID)
	end)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP_GHOST)
	end)
	pcall(function()
		-- Tum araclar birbirine ASLA carpmaz! (Ic ice gecme durumunda istemci devir kesici + rastgele yavaslatma devreye girer)
		PhysicsService:CollisionGroupSetCollidable(GROUP_GHOST, GROUP_GHOST, false)
		PhysicsService:CollisionGroupSetCollidable(GROUP_GHOST, GROUP_SOLID, false)
		PhysicsService:CollisionGroupSetCollidable(GROUP_SOLID, GROUP_SOLID, false)
	end)
end

local function getCarsFolder(): Folder
	if carsFolder and carsFolder.Parent then
		return carsFolder
	end
	local f = workspace:FindFirstChild("ActiveCars")
	if f and f:IsA("Folder") then
		carsFolder = f
	else
		local nf = Instance.new("Folder")
		nf.Name = "ActiveCars"
		nf.Parent = workspace
		carsFolder = nf
	end
	return carsFolder :: Folder
end

function VehicleService.setCarCollisionGroup(car: Model, isGhost: boolean)
	local group = (isGhost or meetGhostOverride) and GROUP_GHOST or GROUP_SOLID
	for _, desc in ipairs(car:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.CollisionGroup = group
		end
	end
	car:SetAttribute("IsGhost", isGhost or meetGhostOverride)
end

function VehicleService.setMeetGhostOverride(enabled: boolean)
	meetGhostOverride = enabled
	for userId, car in pairs(activeCars) do
		local p = Players:GetPlayerByUserId(userId)
		local prof = p and DataService.getProfile(p) or nil
		VehicleService.setCarCollisionGroup(car, prof and prof.GhostMode == true or false)
	end
end

function VehicleService.getPlayerCar(player: Player): Model?
	local c = activeCars[player.UserId]
	if c and c.Parent then
		return c
	end
	return nil
end

function VehicleService.getAllCars(): { [number]: Model }
	return activeCars
end

-- Surus sirasinda oyuncuyu ARABADAN INDIRMEDEN modifiye (jant / egzoz alevi / neon) canli uygular!
function VehicleService.applyLiveMod(player: Player, kind: string, itemId: string): boolean
	local car = VehicleService.getPlayerCar(player)
	if not car then
		return false
	end
	if kind == "rim" then
		local rimDef = ModCatalog.RIMS_BY_ID[itemId]
		if not rimDef then
			return false
		end
		for _, d in ipairs(car:GetDescendants()) do
			if d:IsA("BasePart") then
				local ln = string.lower(d.Name)
				if string.find(ln, "rimbarrel") or string.find(ln, "riminner") or string.find(ln, "spoke") or d.Name == "Rim" then
					if not string.find(ln, "sw_") then
						d.Color = rimDef.color
						d.Material = rimDef.neon and Enum.Material.Neon or Enum.Material.Metal
					end
				end
			end
		end
		return true
	elseif kind == "flame" then
		local flameDef = ModCatalog.FLAMES_BY_ID[itemId]
		if not flameDef then
			return false
		end
		for _, d in ipairs(car:GetDescendants()) do
			if d:IsA("ParticleEmitter") and d.Name == "ExhaustFlame" then
				d.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, flameDef.color1),
					ColorSequenceKeypoint.new(1, flameDef.color2),
				})
			end
		end
		return true
	elseif kind == "neon" then
		local neonDef = ModCatalog.NEONS_BY_ID[itemId]
		if not neonDef then
			return false
		end
		for _, d in ipairs(car:GetDescendants()) do
			if d:IsA("BasePart") and (d:GetAttribute("IsUnderglow") or string.find(d.Name, "UnderglowBar")) then
				d.Color = neonDef.color
			elseif d:IsA("PointLight") and d.Name == "UnderglowLight" then
				d.Color = neonDef.color
			end
		end
		car:SetAttribute("RGBNeon", neonDef.rgb == true)
		return true
	end
	return false
end

-- Cok oyunculuda araclarin ust uste binmemesi icin en yakin bos 24'lu grid noktasini sec!
function VehicleService.getFreeTrackSpawnCFrame(excludePlayer: Player?): CFrame
	local occupied: { Vector3 } = {}
	for userId, car in pairs(activeCars) do
		if (not excludePlayer or userId ~= excludePlayer.UserId) and car.Parent and car.PrimaryPart then
			table.insert(occupied, car.PrimaryPart.Position)
		end
	end
	local bestCF = RoadNetwork.getTrackSpawnCFrame(1)
	local bestMinDist = -1
	for slot = 1, 24 do
		local cand = RoadNetwork.getTrackSpawnCFrame(slot)
		local minDist = 1e9
		for _, op in ipairs(occupied) do
			local d = (op - cand.Position).Magnitude
			if d < minDist then
				minDist = d
			end
		end
		if minDist >= 13.5 then
			return cand
		end
		if minDist > bestMinDist then
			bestMinDist = minDist
			bestCF = cand
		end
	end
	return bestCF
end

function VehicleService.filterPlate(player: Player, rawText: string): string
	local stripped = string.gsub(tostring(rawText or "DRIFT"), "[^%w%s%-]", "")
	local cleaned = string.upper(stripped)
	cleaned = string.sub(cleaned, 1, GameConfig.PLATE_MAX_LENGTH)
	if #cleaned == 0 then
		return "DRIFT"
	end
	local ok, result = pcall(function()
		local filterObj = TextService:FilterStringAsync(cleaned, player.UserId)
		return filterObj:GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(result) == "string" and #result > 0 then
		return string.sub(result, 1, GameConfig.PLATE_MAX_LENGTH)
	end
	return cleaned
end

function VehicleService.despawnCar(player: Player)
	local old = activeCars[player.UserId]
	if old then
		old:Destroy()
		activeCars[player.UserId] = nil
	end
end

function VehicleService.spawnCar(player: Player, carIdOverride: string?, targetCF: CFrame?, seatPlayer: boolean?): Model?
	local profile = DataService.getProfile(player)
	if not profile then
		return nil
	end
	local carId = CarCatalog.resolveId(carIdOverride or profile.ActiveCar)
	if not profile.OwnedCars[carId] or not CarCatalog.get(carId) then
		carId = CarCatalog.DEFAULT_ID
		profile.OwnedCars[carId] = true
	end
	profile.ActiveCar = carId

	if not profile.CarMods[carId] then
		profile.CarMods[carId] = ModCatalog.getDefaultMods()
	elseif profile.CarMods[carId].neon == nil or profile.CarMods[carId].neon == "" then
		profile.CarMods[carId].neon = "neon_cyan"
	end

	local prevCF = targetCF
	if not prevCF then
		local existing = VehicleService.getPlayerCar(player)
		if existing and existing.PrimaryPart then
			prevCF = existing.PrimaryPart.CFrame + Vector3.new(0, 1.5, 0)
		elseif player.Character and player.Character.PrimaryPart then
			local hrp = player.Character.PrimaryPart
			prevCF = hrp.CFrame * CFrame.new(0, 3.2, -14)
		else
			prevCF = VehicleService.getFreeTrackSpawnCFrame(player)
		end
	end

	-- StreamingEnabled aktifken uzak pistlere isinlamada zeminin yuklenmesini iste!
	pcall(function()
		player:RequestStreamAroundAsync(prevCF.Position, 1.5)
	end)

	-- Hazir .rbxm pistlerde SADECE asfalt/zemin uzerine (bina catisi / kopru ustu / tabela haric) guvenli raycast!
	local dw = workspace:FindFirstChild("DriftWorld")
	if dw then
		local trackModel = dw:FindFirstChild("PremadeTrackModel", true)
		if trackModel then
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Include
			rp.FilterDescendantsInstances = { trackModel }
			-- Once yol seviyesinin hemen ustunden tara (Red Bull Ring vb. kopru/tabela ustune spawn olmasin!)
			local hit = workspace:Raycast(prevCF.Position + Vector3.new(0, 10, 0), Vector3.new(0, -34, 0), rp)
			if not (hit and hit.Normal.Y > 0.65) then
				hit = workspace:Raycast(prevCF.Position + Vector3.new(0, 55, 0), Vector3.new(0, -160, 0), rp)
			end
			if hit and hit.Normal.Y > 0.65 then
				local rot = prevCF - prevCF.Position
				prevCF = CFrame.new(hit.Position + Vector3.new(0, 2.35, 0)) * rot
			end
		end
	end

	VehicleService.despawnCar(player)

	local car = CarBuilder.buildCar(carId, profile.CarMods[carId], prevCF, player.DisplayName, false)
	car:SetAttribute("OwnerUserId", player.UserId)
	car.Parent = getCarsFolder()
	activeCars[player.UserId] = car

	VehicleService.setCarCollisionGroup(car, profile.GhostMode == true)

	local chassis = car.PrimaryPart
	if chassis then
		chassis.AssemblyLinearVelocity = Vector3.zero
		chassis.AssemblyAngularVelocity = Vector3.zero
		pcall(function()
			chassis:SetNetworkOwner(player)
		end)
	end

	-- E tusu ile araca binme ProximityPrompt + Space tusunun arabadan ziplatmasini engelleme (Arabadan inme = R tusu!)
	local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat?
	if seat then
		local lastOccupant: Humanoid? = nil
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occ = seat.Occupant
			if lastOccupant and lastOccupant ~= occ and lastOccupant.Parent then
				pcall(function()
					lastOccupant:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
					lastOccupant.JumpPower = 50
					lastOccupant.JumpHeight = 7.2
				end)
			end
			if occ then
				pcall(function()
					occ:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
					occ.JumpPower = 0
					occ.JumpHeight = 0
				end)
			end
			lastOccupant = occ
		end)

		local prompt = seat:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Triggered:Connect(function(triggerPlayer)
				if triggerPlayer.Character then
					local hum = triggerPlayer.Character:FindFirstChildOfClass("Humanoid")
					if hum and not seat.Occupant then
						seat:Sit(hum)
					end
				end
			end)
		end
	end

	-- Arac olustugunda oyuncuyu ONCE aracin yanina isinla, ardindan garantili retry ile koltuga oturt!
	if seatPlayer and player.Character and seat then
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			task.spawn(function()
				for attempt = 1, 4 do
					if not hum.Parent or not seat.Parent then
						break
					end
					if seat.Occupant == hum then
						break
					end
					if attempt == 1 and player.Character and player.Character.PrimaryPart then
						player.Character:PivotTo(seat.CFrame + Vector3.new(0, 1.5, 0))
					end
					hum.Sit = false
					task.wait(0.08)
					if hum.Parent and seat.Parent and seat.Occupant == nil then
						seat:Sit(hum)
					end
					task.wait(0.14)
				end
			end)
		end
	end

	return car
end

function VehicleService.exitCar(player: Player)
	if player:GetAttribute("InLobby") == true then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then
		return
	end
	local seat = hum.SeatPart
	local car = VehicleService.getPlayerCar(player)
	if not seat and (not car or not car.PrimaryPart) then
		return
	end

	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		hum.JumpPower = 50
		hum.JumpHeight = 7.2
	end)

	if seat then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
	end
	hum.Sit = false

	if car and car.PrimaryPart then
		local chassis = car.PrimaryPart
		chassis.AssemblyLinearVelocity = Vector3.zero
		chassis.AssemblyAngularVelocity = Vector3.zero
		local linVel = chassis:FindFirstChild("DriftVelocity") :: LinearVelocity?
		if linVel then
			linVel.VectorVelocity = Vector3.zero
		end
		-- Surucu kapisinin sol yanina guvenli sekilde indir
		local exitPos = (chassis.CFrame * CFrame.new(-6.4, 2.4, 0.2)).Position
		char:PivotTo(CFrame.lookAt(exitPos, Vector3.new(chassis.Position.X, exitPos.Y, chassis.Position.Z)))
	end
end

function VehicleService.flipCar(player: Player)
	local car = VehicleService.getPlayerCar(player)
	if not car or not car.PrimaryPart then
		return
	end
	local cf = car.PrimaryPart.CFrame
	local look = cf.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.05 then
		flatLook = Vector3.new(0, 0, -1)
	end
	local newPos = cf.Position + Vector3.new(0, 4.5, 0)
	car.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
	car.PrimaryPart.AssemblyAngularVelocity = Vector3.zero
	car:PivotTo(CFrame.lookAt(newPos, newPos + flatLook.Unit))
end

function VehicleService.init()
	ensureCollisionGroups()

	Remotes.getEvent("SpawnCar").OnServerEvent:Connect(function(player, carId)
		if carId ~= nil and type(carId) ~= "string" then
			return
		end
		local existing = VehicleService.getPlayerCar(player)
		if not carId and existing and existing.PrimaryPart and player.Character then
			local seat = existing:FindFirstChild("DriveSeat") :: VehicleSeat?
			local hum = player.Character:FindFirstChildOfClass("Humanoid")
			local dist = player.Character.PrimaryPart and (existing.PrimaryPart.Position - player.Character.PrimaryPart.Position).Magnitude or 999
			if seat and hum and not seat.Occupant and dist < 80 then
				seat:Sit(hum)
				return
			end
		end
		VehicleService.spawnCar(player, carId, nil, true)
	end)

	Remotes.getEvent("FlipCar").OnServerEvent:Connect(function(player)
		VehicleService.flipCar(player)
	end)

	Remotes.getEvent("ExitCar").OnServerEvent:Connect(function(player)
		VehicleService.exitCar(player)
	end)

	Remotes.getEvent("SetGhostMode").OnServerEvent:Connect(function(player, enabled)
		if type(enabled) ~= "boolean" then
			return
		end
		local profile = DataService.getProfile(player)
		if not profile then
			return
		end
		profile.GhostMode = enabled
		local car = VehicleService.getPlayerCar(player)
		if car then
			VehicleService.setCarCollisionGroup(car, enabled)
		end
		DataService.syncClient(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		VehicleService.despawnCar(player)
		AntiExploitService.cleanupPlayer(player)
	end)
end

return VehicleService
