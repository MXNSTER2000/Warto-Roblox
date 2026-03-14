local Workspace = game:GetService("Workspace")

local GameFlags = require(game:GetService("ReplicatedStorage").Shared.constants.GameFlags)
local ItemIds = require(game:GetService("ReplicatedStorage").Shared.constants.ItemIds)

local ProceduralTestWorldService = {}

local function createPart(name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function createInteractable(parent: Instance, config)
	local part = createPart(config.Name, config.Size, config.Position, config.Color)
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

function ProceduralTestWorldService.Init(context)
	local proceduralTargetService = context and context.ProceduralTargetService
	local folder = Workspace:FindFirstChild("ProceduralTestWorld")
	if folder then
		folder:Destroy()
	end

	folder = Instance.new("Folder")
	folder.Name = "ProceduralTestWorld"
	folder.Parent = Workspace

	local floor = createPart("Floor", Vector3.new(80, 1, 80), Vector3.new(0, 0, 0), Color3.fromRGB(30, 30, 30))
	floor.Parent = folder

	createInteractable(folder, {
		Name = "SavePoint",
		InteractionId = "SAVE_POINT_MAIN",
		InteractionType = "SavePoint",
		PromptText = "Use typewriter",
		Size = Vector3.new(3, 3, 2),
		Position = Vector3.new(-20, 2.5, -6),
		Color = Color3.fromRGB(96, 102, 118),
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
		Position = Vector3.new(-12, 2, -10),
		Color = Color3.fromRGB(200, 180, 60),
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
		Position = Vector3.new(8, 2, 10),
		Color = Color3.fromRGB(200, 180, 60),
	})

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
		Position = Vector3.new(0, 2, -10),
		Color = Color3.fromRGB(255, 240, 160),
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
		Position = Vector3.new(12, 2, -10),
		Color = Color3.fromRGB(140, 100, 50),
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
		Size = Vector3.new(4, 8, 1),
		Position = Vector3.new(24, 4, -10),
		Color = Color3.fromRGB(90, 30, 30),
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
		Position = Vector3.new(36, 2, -10),
		Color = Color3.fromRGB(120, 180, 255),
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
		Position = Vector3.new(48, 2, -10),
		Color = Color3.fromRGB(180, 70, 20),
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
		Size = Vector3.new(6, 8, 1),
		Position = Vector3.new(62, 4, -10),
		Color = Color3.fromRGB(80, 140, 80),
	})

	for index = 1, 4 do
		if proceduralTargetService and proceduralTargetService.CreateTarget then
			proceduralTargetService.CreateTarget(folder, {
				Name = `WeaponTarget{index}`,
				Position = Vector3.new(-8 + (index * 8), 3, -28),
				Health = index == 4 and 160 or 100,
				Color = Color3.fromRGB(110, 110, 110),
			})
		end
	end
end

return ProceduralTestWorldService
