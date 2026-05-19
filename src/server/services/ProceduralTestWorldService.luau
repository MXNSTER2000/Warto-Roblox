local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameFlags = require(ReplicatedStorage.Shared.constants.GameFlags)
local ItemIds = require(ReplicatedStorage.Shared.constants.ItemIds)
local ThreatIds = require(ReplicatedStorage.Shared.constants.ThreatIds)
local RagdollUtils = require(script.Parent.Parent.utils.RagdollUtils)

local ProceduralTestWorldService = {}

local FLOOR_Y = 0
local WALL_HEIGHT = 12
local WALL_THICKNESS = 1
local CEILING_Y = WALL_HEIGHT + 0.5

local FLOOR_COLOR = Color3.fromRGB(36, 36, 34)
local ROOM_WALL_COLOR = Color3.fromRGB(68, 70, 76)
local HALL_WALL_COLOR = Color3.fromRGB(56, 58, 62)
local SAFE_ROOM_COLOR = Color3.fromRGB(78, 82, 92)
local ACCENT_COLOR = Color3.fromRGB(110, 44, 44)

local function createPart(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.Concrete
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = nil
	return part
end

local function mountPart(parent: Instance, part: BasePart)
	part.Parent = parent
	return part
end

local function createBlock(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?)
	return mountPart(parent, createPart(name, size, position, color, material))
end

local function createInteractable(parent: Instance, config)
	local part = createPart(config.Name, config.Size, config.Position, config.Color, config.Material)
	part:SetAttribute("InteractionId", config.InteractionId)
	part:SetAttribute("InteractionType", config.InteractionType)
	part:SetAttribute("PromptText", config.PromptText)
	part:SetAttribute("InteractionDistance", config.InteractionDistance or 12)

	if config.CompletionEvent then
		part:SetAttribute("CompletionEvent", config.CompletionEvent)
	end
	if config.GrantedItemId then
		part:SetAttribute("GrantedItemId", config.GrantedItemId)
	end
	if config.GrantFlag then
		part:SetAttribute("GrantFlag", config.GrantFlag)
	end
	if config.RequiredItemId then
		part:SetAttribute("RequiredItemId", config.RequiredItemId)
	end
	if config.RequiredFlag then
		part:SetAttribute("RequiredFlag", config.RequiredFlag)
	end
	if config.ConsumeRequiredItem ~= nil then
		part:SetAttribute("ConsumeRequiredItem", config.ConsumeRequiredItem)
	end
	if config.DestroyOnInteract ~= nil then
		part:SetAttribute("DestroyOnInteract", config.DestroyOnInteract)
	end
	if config.OpenOnInteract ~= nil then
		part:SetAttribute("OpenOnInteract", config.OpenOnInteract)
	end
	if config.ClearPromptOnInteract ~= nil then
		part:SetAttribute("ClearPromptOnInteract", config.ClearPromptOnInteract)
	end

	part.Parent = parent
	return part
end

local function createCheckpoint(parent: Instance, checkpointId: string, position: Vector3)
	local checkpoint = createPart("Checkpoint", Vector3.new(6, 1, 6), position, Color3.fromRGB(70, 70, 90), Enum.Material.SmoothPlastic)
	checkpoint.Transparency = 0.85
	checkpoint:SetAttribute("CheckpointId", checkpointId)
	checkpoint.Parent = parent
	return checkpoint
end

local function createThreatModel(parent: Instance, name: string, position: Vector3): Model
	return RagdollUtils.CreateSimpleRig(parent, {
		Name = name,
		Position = position,
		PrimaryColor = Color3.fromRGB(75, 18, 18),
		AccentColor = Color3.fromRGB(130, 120, 110),
	})
end

local function createSpawnLocation(parent: Instance, position: Vector3)
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "PlayerStart"
	spawnLocation.Size = Vector3.new(6, 1, 6)
	spawnLocation.Position = position
	spawnLocation.Anchored = true
	spawnLocation.CanCollide = true
	spawnLocation.Neutral = true
	spawnLocation.Transparency = 1
	spawnLocation.Enabled = true
	spawnLocation.Parent = parent
	return spawnLocation
end

local function createLight(parent: BasePart, brightness: number, range: number, color: Color3)
	local light = Instance.new("PointLight")
	light.Brightness = brightness
	light.Range = range
	light.Color = color
	light.Shadows = true
	light.Parent = parent
	return light
end

local function createRoom(parent: Instance, config)
	local center = config.Center
	local size = config.Size
	local wallColor = config.WallColor or ROOM_WALL_COLOR
	local floorColor = config.FloorColor or FLOOR_COLOR
	local halfX = size.X * 0.5
	local halfZ = size.Z * 0.5

	createBlock(parent, `${config.Name}_Floor`, Vector3.new(size.X, 1, size.Z), center + Vector3.new(0, FLOOR_Y, 0), floorColor, Enum.Material.Concrete)
	createBlock(parent, `${config.Name}_Ceiling`, Vector3.new(size.X, 1, size.Z), center + Vector3.new(0, CEILING_Y, 0), wallColor, Enum.Material.SmoothPlastic)

	for index, segment in ipairs(config.Walls or {}) do
		local axis = segment.Axis
		local length = segment.Length
		local offset = segment.Offset
		local wallSize = if axis == "X"
			then Vector3.new(length, WALL_HEIGHT, WALL_THICKNESS)
			else Vector3.new(WALL_THICKNESS, WALL_HEIGHT, length)
		createBlock(
			parent,
			`${config.Name}_Wall_${index}`,
			wallSize,
			center + offset,
			wallColor,
			Enum.Material.Concrete
		)
	end

	if config.Decals then
		for _, decalBlock in ipairs(config.Decals) do
			createBlock(parent, decalBlock.Name, decalBlock.Size, center + decalBlock.Offset, decalBlock.Color, decalBlock.Material)
		end
	end

	createBlock(parent, `${config.Name}_Trim`, Vector3.new(size.X, 0.4, size.Z), center + Vector3.new(0, 0.55, 0), floorColor:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.SmoothPlastic)
end

local function createWallSetForRectangle(width: number, depth: number, openings)
	openings = openings or {}
	local segments = {}
	local northGap = openings.NorthGap or 0
	local southGap = openings.SouthGap or 0
	local eastGap = openings.EastGap or 0
	local westGap = openings.WestGap or 0
	local northHalf = (width - northGap) * 0.5
	local southHalf = (width - southGap) * 0.5
	local eastHalf = (depth - eastGap) * 0.5
	local westHalf = (depth - westGap) * 0.5
	local yOffset = Vector3.new(0, WALL_HEIGHT * 0.5, 0)

	if northHalf > 0 then
		table.insert(segments, { Axis = "X", Length = northHalf, Offset = yOffset + Vector3.new(-(northGap * 0.25), 0, -(depth * 0.5)) })
		table.insert(segments, { Axis = "X", Length = northHalf, Offset = yOffset + Vector3.new((northGap * 0.25), 0, -(depth * 0.5)) })
	end
	if southHalf > 0 then
		table.insert(segments, { Axis = "X", Length = southHalf, Offset = yOffset + Vector3.new(-(southGap * 0.25), 0, depth * 0.5) })
		table.insert(segments, { Axis = "X", Length = southHalf, Offset = yOffset + Vector3.new((southGap * 0.25), 0, depth * 0.5) })
	end
	if eastHalf > 0 then
		table.insert(segments, { Axis = "Z", Length = eastHalf, Offset = yOffset + Vector3.new(width * 0.5, 0, -(eastGap * 0.25)) })
		table.insert(segments, { Axis = "Z", Length = eastHalf, Offset = yOffset + Vector3.new(width * 0.5, 0, eastGap * 0.25) })
	end
	if westHalf > 0 then
		table.insert(segments, { Axis = "Z", Length = westHalf, Offset = yOffset + Vector3.new(-(width * 0.5), 0, -(westGap * 0.25)) })
		table.insert(segments, { Axis = "Z", Length = westHalf, Offset = yOffset + Vector3.new(-(width * 0.5), 0, westGap * 0.25) })
	end

	return segments
end

local function buildCombatLane(parent: Instance, proceduralTargetService)
	local laneCenter = Vector3.new(-30, 0, -28)
	createRoom(parent, {
		Name = "CombatLane",
		Center = laneCenter,
		Size = Vector3.new(28, 28, 12),
		WallColor = HALL_WALL_COLOR,
		FloorColor = Color3.fromRGB(32, 32, 30),
		Walls = createWallSetForRectangle(28, 12, {
			EastGap = 8,
		}),
	})

	if proceduralTargetService and proceduralTargetService.CreateTarget then
		for index = 1, 4 do
			proceduralTargetService.CreateTarget(parent, {
				Name = `WeaponTarget{index}`,
				Position = laneCenter + Vector3.new(-6 + (index * 6), 2.5, 0),
				Health = index == 4 and 160 or 100,
				Color = Color3.fromRGB(110, 110, 110),
			})
		end
	end
end

function ProceduralTestWorldService.Init(context)
	local proceduralTargetService = context and context.ProceduralTargetService
	local threatService = context and context.ThreatService
	local folder = Workspace:FindFirstChild("ProceduralTestWorld")
	if folder then
		folder:Destroy()
	end

	folder = Instance.new("Folder")
	folder.Name = "ProceduralTestWorld"
	folder.Parent = Workspace

	createSpawnLocation(folder, Vector3.new(-34, 3, 0))

	createRoom(folder, {
		Name = "SafeRoom",
		Center = Vector3.new(-34, 0, 0),
		Size = Vector3.new(22, 22, 18),
		WallColor = SAFE_ROOM_COLOR,
		FloorColor = Color3.fromRGB(44, 44, 42),
		Walls = createWallSetForRectangle(22, 18, {
			EastGap = 8,
		}),
		Decals = {
			{
				Name = "SafeRoomTable",
				Size = Vector3.new(5, 2, 2.5),
				Offset = Vector3.new(-6, 1.5, -5),
				Color = Color3.fromRGB(82, 64, 48),
				Material = Enum.Material.Wood,
			},
		},
	})

	createRoom(folder, {
		Name = "MainHall",
		Center = Vector3.new(-4, 0, 0),
		Size = Vector3.new(34, 14, 14),
		WallColor = HALL_WALL_COLOR,
		FloorColor = Color3.fromRGB(34, 34, 32),
		Walls = createWallSetForRectangle(34, 14, {
			WestGap = 8,
			EastGap = 8,
			SouthGap = 10,
		}),
	})

	createRoom(folder, {
		Name = "StorageRoom",
		Center = Vector3.new(26, 0, 0),
		Size = Vector3.new(18, 16, 16),
		WallColor = ROOM_WALL_COLOR,
		FloorColor = Color3.fromRGB(37, 37, 35),
		Walls = createWallSetForRectangle(18, 16, {
			WestGap = 6,
			EastGap = 6,
		}),
		Decals = {
			{
				Name = "StorageCrateA",
				Size = Vector3.new(3, 3, 3),
				Offset = Vector3.new(-4, 1.5, -4),
				Color = Color3.fromRGB(90, 82, 62),
				Material = Enum.Material.WoodPlanks,
			},
			{
				Name = "StorageCrateB",
				Size = Vector3.new(3, 5, 3),
				Offset = Vector3.new(4, 2.5, 2),
				Color = Color3.fromRGB(84, 74, 58),
				Material = Enum.Material.WoodPlanks,
			},
		},
	})

	createRoom(folder, {
		Name = "GeneratorRoom",
		Center = Vector3.new(52, 0, 0),
		Size = Vector3.new(18, 18, 16),
		WallColor = ROOM_WALL_COLOR,
		FloorColor = Color3.fromRGB(32, 32, 30),
		Walls = createWallSetForRectangle(18, 16, {
			WestGap = 6,
			EastGap = 8,
			SouthGap = 8,
		}),
		Decals = {
			{
				Name = "GeneratorBank",
				Size = Vector3.new(5, 6, 2),
				Offset = Vector3.new(0, 3, -5),
				Color = Color3.fromRGB(55, 65, 72),
				Material = Enum.Material.Metal,
			},
		},
	})

	createRoom(folder, {
		Name = "ExitHall",
		Center = Vector3.new(78, 0, 0),
		Size = Vector3.new(22, 12, 12),
		WallColor = HALL_WALL_COLOR,
		FloorColor = Color3.fromRGB(35, 35, 33),
		Walls = createWallSetForRectangle(22, 12, {
			WestGap = 8,
			EastGap = 6,
		}),
	})

	createRoom(folder, {
		Name = "LowerThreatLane",
		Center = Vector3.new(46, 0, -18),
		Size = Vector3.new(38, 12, 10),
		WallColor = Color3.fromRGB(42, 42, 46),
		FloorColor = Color3.fromRGB(28, 28, 28),
		Walls = createWallSetForRectangle(38, 10, {
			NorthGap = 8,
			WestGap = 10,
		}),
	})

	buildCombatLane(folder, proceduralTargetService)

	local safeLamp = createBlock(folder, "SafeLamp", Vector3.new(1, 1, 1), Vector3.new(-38, 6, -5), Color3.fromRGB(255, 226, 176), Enum.Material.Neon)
	createLight(safeLamp, 2.2, 16, Color3.fromRGB(255, 230, 180))
	local hallLamp = createBlock(folder, "HallLamp", Vector3.new(1, 1, 1), Vector3.new(-2, 6, 0), Color3.fromRGB(210, 215, 255), Enum.Material.Neon)
	createLight(hallLamp, 1.4, 18, Color3.fromRGB(210, 215, 255))
	local genLamp = createBlock(folder, "GeneratorLamp", Vector3.new(1, 1, 1), Vector3.new(52, 6, -2), Color3.fromRGB(255, 190, 120), Enum.Material.Neon)
	createLight(genLamp, 1.8, 16, Color3.fromRGB(255, 190, 120))

	createCheckpoint(folder, "checkpoint_main_typewriter", Vector3.new(-34, 1.5, -1))

	createInteractable(folder, {
		Name = "SavePoint",
		InteractionId = "SAVE_POINT_MAIN",
		InteractionType = "SavePoint",
		PromptText = "Use typewriter",
		Size = Vector3.new(2.8, 2.5, 2),
		Position = Vector3.new(-39, 2, -5),
		Color = Color3.fromRGB(96, 102, 118),
		Material = Enum.Material.Metal,
	})
	local savePoint = folder:FindFirstChild("SavePoint")
	if savePoint and savePoint:IsA("BasePart") then
		savePoint:SetAttribute("CheckpointId", "checkpoint_main_typewriter")
	end

	createInteractable(folder, {
		Name = "FlashlightPickup",
		InteractionId = "PICKUP_FLASHLIGHT",
		InteractionType = "Pickup",
		PromptText = "Pick up flashlight",
		CompletionEvent = "PickedUpFlashlight",
		GrantedItemId = ItemIds.FLASHLIGHT,
		GrantFlag = GameFlags.HAS_FLASHLIGHT,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(-28, 2, 0),
		Color = Color3.fromRGB(255, 240, 160),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "MaintenanceNote",
		InteractionId = "PICKUP_MAINTENANCE_NOTE",
		InteractionType = "Pickup",
		PromptText = "Read maintenance note",
		GrantedItemId = ItemIds.NOTE_01,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(2, 1.5, 2),
		Position = Vector3.new(-10, 1.5, 3),
		Color = Color3.fromRGB(188, 188, 172),
		Material = Enum.Material.SmoothPlastic,
	})

	createInteractable(folder, {
		Name = "AmmoPickupNorth",
		InteractionId = "PICKUP_HANDGUN_AMMO_NORTH",
		InteractionType = "Pickup",
		PromptText = "Take handgun ammo",
		GrantedItemId = ItemIds.HANDGUN_AMMO,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(-12, 2, -3),
		Color = Color3.fromRGB(200, 180, 60),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "RustyKeyPickup",
		InteractionId = "PICKUP_RUSTY_KEY",
		InteractionType = "Pickup",
		PromptText = "Take rusty key",
		CompletionEvent = "PickedUpRustyKey",
		GrantedItemId = ItemIds.RUSTY_KEY,
		GrantFlag = GameFlags.HAS_RUSTY_KEY,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(10, 2, -3),
		Color = Color3.fromRGB(140, 100, 50),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "StorageDoor",
		InteractionId = "DOOR_STORAGE",
		InteractionType = "Door",
		PromptText = "Unlock storage door",
		CompletionEvent = "UnlockedStorageDoor",
		RequiredItemId = ItemIds.RUSTY_KEY,
		GrantFlag = GameFlags.STORAGE_UNLOCKED,
		OpenOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(1, 8, 6),
		Position = Vector3.new(17, 4, 0),
		Color = Color3.fromRGB(90, 30, 30),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "FusePickup",
		InteractionId = "PICKUP_FUSE",
		InteractionType = "Pickup",
		PromptText = "Take fuse",
		CompletionEvent = "PickedUpFuse",
		GrantedItemId = ItemIds.FUSE,
		GrantFlag = GameFlags.HAS_FUSE,
		RequiredFlag = GameFlags.STORAGE_UNLOCKED,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(30, 2, 4),
		Color = Color3.fromRGB(120, 180, 255),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "AmmoPickupSouth",
		InteractionId = "PICKUP_HANDGUN_AMMO_SOUTH",
		InteractionType = "Pickup",
		PromptText = "Take handgun ammo",
		GrantedItemId = ItemIds.HANDGUN_AMMO,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(40, 2, -18),
		Color = Color3.fromRGB(200, 180, 60),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "GeneratorSwitch",
		InteractionId = "GENERATOR_SWITCH",
		InteractionType = "Generator",
		PromptText = "Restore generator power",
		CompletionEvent = "RestoredPower",
		RequiredItemId = ItemIds.FUSE,
		ConsumeRequiredItem = true,
		GrantFlag = GameFlags.POWER_RESTORED,
		ClearPromptOnInteract = true,
		Size = Vector3.new(3, 4, 2),
		Position = Vector3.new(52, 2, -4),
		Color = Color3.fromRGB(180, 70, 20),
		Material = Enum.Material.Metal,
	})

	createInteractable(folder, {
		Name = "EscapeExit",
		InteractionId = "EXIT_ESCAPE",
		InteractionType = "Exit",
		PromptText = "Escape",
		CompletionEvent = "ReachedEscapeTrigger",
		RequiredFlag = GameFlags.POWER_RESTORED,
		GrantFlag = GameFlags.SLICE_COMPLETED,
		DestroyOnInteract = true,
		ClearPromptOnInteract = true,
		Size = Vector3.new(1, 8, 6),
		Position = Vector3.new(89, 4, 0),
		Color = Color3.fromRGB(80, 140, 80),
		Material = Enum.Material.Metal,
	})

	local threatModel = createThreatModel(folder, "ProceduralStalker", Vector3.new(56, 2.5, -18))
	threatModel:SetAttribute("ThreatId", ThreatIds.PROCEDURAL_STALKER)
	if threatService and threatService.RegisterThreat then
		threatService.RegisterThreat(threatModel, ThreatIds.PROCEDURAL_STALKER)
	end

	local bloodStripe = createBlock(folder, "ThreatWarningStripe", Vector3.new(16, 0.2, 3), Vector3.new(46, 0.7, -18), ACCENT_COLOR, Enum.Material.Neon)
	bloodStripe.Transparency = 0.6
end

return ProceduralTestWorldService
