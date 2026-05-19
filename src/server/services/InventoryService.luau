local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DocumentIds = require(ReplicatedStorage.Shared.constants.DocumentIds)
local ItemIds = require(ReplicatedStorage.Shared.constants.ItemIds)
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local InventoryService = {}
local playerInventories = {}
local inventoryUpdatedRemote: RemoteEvent
local toastRemote: RemoteEvent
local services

local GRID_WIDTH = 10
local GRID_HEIGHT = 8

local ITEM_LIBRARY = {
	[ItemIds.FLASHLIGHT] = {
		Id = ItemIds.FLASHLIGHT,
		Name = "Flashlight",
		Description = "A reliable flashlight for dark areas.",
		Image = "",
		Category = "equipment",
		Size = { Width = 2, Height = 2 },
		IsKeyItem = true,
	},
	[ItemIds.RUSTY_KEY] = {
		Id = ItemIds.RUSTY_KEY,
		Name = "Rusty Key",
		Description = "An old key that probably opens a storage door.",
		Image = "",
		Category = "key",
		Size = { Width = 2, Height = 2 },
		IsKeyItem = true,
	},
	[ItemIds.FUSE] = {
		Id = ItemIds.FUSE,
		Name = "Generator Fuse",
		Description = "A replacement fuse for the generator.",
		Image = "",
		Category = "key",
		Size = { Width = 2, Height = 2 },
		IsKeyItem = true,
	},
	[ItemIds.HERB] = {
		Id = ItemIds.HERB,
		Name = "Green Herb",
		Description = "Restores a small amount of health.",
		Image = "",
		Category = "consumable",
		Size = { Width = 2, Height = 2 },
	},
	[ItemIds.NOTE_01] = {
		Id = ItemIds.NOTE_01,
		Name = "Shift Note",
		Description = "A note left near the generator room.",
		Image = "",
		Category = "document",
		DocumentId = DocumentIds.MAINTENANCE_NOTE,
		Size = { Width = 2, Height = 2 },
		IsKeyItem = true,
	},
	[ItemIds.HANDGUN] = {
		Id = ItemIds.HANDGUN,
		Name = "Handgun",
		Description = "A standard sidearm with manageable recoil.",
		Image = "",
		Category = "weapon",
		Size = { Width = 2, Height = 2 },
		IsKeyItem = true,
	},
	[ItemIds.HANDGUN_AMMO] = {
		Id = ItemIds.HANDGUN_AMMO,
		Name = "Handgun Ammo",
		Description = "Reserve rounds for the handgun.",
		Image = "",
		Category = "ammo",
		Size = { Width = 2, Height = 2 },
	},
}

local function cloneTable<T>(input: T & {}): T
	local copy = table.clone(input)
	for key, value in pairs(copy) do
		if type(value) == "table" then
			copy[key] = cloneTable(value)
		end
	end
	return copy
end

local function getRotatedSize(item)
	if item.Rotation == 90 or item.Rotation == 270 then
		return item.Size.Height, item.Size.Width
	end

	return item.Size.Width, item.Size.Height
end

local function collides(items, movingId, x, y, width, height)
	local left1 = x
	local right1 = x + width - 1
	local top1 = y
	local bottom1 = y + height - 1

	for _, other in ipairs(items) do
		if other.Id ~= movingId then
			local otherWidth, otherHeight = getRotatedSize(other)
			local left2 = other.Position.X
			local right2 = other.Position.X + otherWidth - 1
			local top2 = other.Position.Y
			local bottom2 = other.Position.Y + otherHeight - 1

			if left1 <= right2 and right1 >= left2 and top1 <= bottom2 and bottom1 >= top2 then
				return true
			end
		end
	end

	return false
end

local function canPlace(items, item, x, y, rotation)
	local width = (rotation == 90 or rotation == 270) and item.Size.Height or item.Size.Width
	local height = (rotation == 90 or rotation == 270) and item.Size.Width or item.Size.Height

	if x < 1 or y < 1 or (x + width - 1) > GRID_WIDTH or (y + height - 1) > GRID_HEIGHT then
		return false
	end

	return not collides(items, item.Id, x, y, width, height)
end

local function findFreeSlot(items, item)
	for y = 1, GRID_HEIGHT do
		for x = 1, GRID_WIDTH do
			if canPlace(items, item, x, y, 0) then
				return x, y
			end
		end
	end

	return nil, nil
end

local function pushInventory(player: Player)
	inventoryUpdatedRemote:FireClient(player, cloneTable(playerInventories[player] or {}))
end

local function createStarterInventory()
	return {
		{
			Id = ItemIds.HANDGUN,
			Name = ITEM_LIBRARY[ItemIds.HANDGUN].Name,
			Description = ITEM_LIBRARY[ItemIds.HANDGUN].Description,
			Image = ITEM_LIBRARY[ItemIds.HANDGUN].Image,
			Category = ITEM_LIBRARY[ItemIds.HANDGUN].Category,
			Size = cloneTable(ITEM_LIBRARY[ItemIds.HANDGUN].Size),
			Position = { X = 1, Y = 1 },
			Rotation = 0,
			IsKeyItem = ITEM_LIBRARY[ItemIds.HANDGUN].IsKeyItem,
		},
		{
			Id = ItemIds.HERB,
			Name = ITEM_LIBRARY[ItemIds.HERB].Name,
			Description = ITEM_LIBRARY[ItemIds.HERB].Description,
			Image = ITEM_LIBRARY[ItemIds.HERB].Image,
			Category = ITEM_LIBRARY[ItemIds.HERB].Category,
			Size = cloneTable(ITEM_LIBRARY[ItemIds.HERB].Size),
			Position = { X = 3, Y = 1 },
			Rotation = 0,
			IsKeyItem = ITEM_LIBRARY[ItemIds.HERB].IsKeyItem,
		},
	}
end

local function getItemById(items, itemId)
	for _, item in ipairs(items) do
		if item.Id == itemId then
			return item
		end
	end

	return nil
end

function InventoryService.Init(context)
	services = context
	inventoryUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.InventoryUpdated)
	toastRemote = Remotes.GetRemoteEvent(RemoteNames.ToastPushed)

	local requestMoveItemRemote = Remotes.GetRemoteEvent(RemoteNames.RequestMoveItem)
	local requestRotateItemRemote = Remotes.GetRemoteEvent(RemoteNames.RequestRotateItem)
	local requestUseItemRemote = Remotes.GetRemoteEvent(RemoteNames.RequestUseItem)

	local function createInventoryForPlayer(player: Player)
		playerInventories[player] = createStarterInventory()

		local weaponService = services and services.WeaponService
		if weaponService and weaponService.InitializePlayerWeaponState then
			weaponService.InitializePlayerWeaponState(player)
		end

		pushInventory(player)
	end

	Players.PlayerAdded:Connect(createInventoryForPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		playerInventories[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		createInventoryForPlayer(player)
	end

	requestMoveItemRemote.OnServerEvent:Connect(function(player: Player, itemId: string, newX: number, newY: number)
		InventoryService.MoveItem(player, itemId, newX, newY)
	end)

	requestRotateItemRemote.OnServerEvent:Connect(function(player: Player, itemId: string)
		InventoryService.RotateItem(player, itemId)
	end)

	requestUseItemRemote.OnServerEvent:Connect(function(player: Player, itemId: string)
		InventoryService.UseItem(player, itemId)
	end)
end

function InventoryService.GetInventory(player: Player)
	return playerInventories[player] or {}
end

function InventoryService.GetSerializableInventory(player: Player)
	return cloneTable(playerInventories[player] or {})
end

function InventoryService.GetCollectedDocumentIds(player: Player)
	local documents = {}
	for _, item in ipairs(playerInventories[player] or {}) do
		if item.Category == "document" then
			table.insert(documents, item.Id)
		end
	end
	return documents
end

function InventoryService.HydrateInventory(player: Player, savedInventory, _savedDocuments)
	local nextInventory = {}
	if type(savedInventory) == "table" then
		nextInventory = cloneTable(savedInventory)
	else
		nextInventory = createStarterInventory()
	end

	playerInventories[player] = nextInventory
	pushInventory(player)
	return true
end

function InventoryService.HasItem(player: Player, itemId: string): boolean
	return getItemById(InventoryService.GetInventory(player), itemId) ~= nil
end

function InventoryService.GetItemDefinition(itemId: string)
	return ITEM_LIBRARY[itemId]
end

function InventoryService.AddItemById(player: Player, itemId: string)
	local definition = ITEM_LIBRARY[itemId]
	if not definition then
		return false
	end

	local weaponService = services and services.WeaponService
	if itemId == ItemIds.HANDGUN_AMMO and weaponService and weaponService.AddReserveAmmo then
		local added = weaponService.AddReserveAmmo(player, 12)
		if added then
			toastRemote:FireClient(player, {
				Message = "Acquired Handgun Ammo",
				Variant = "success",
			})
		end
		return added
	end

	local items = playerInventories[player] or {}
	if getItemById(items, itemId) then
		return true
	end

	local nextItem = cloneTable(definition)
	local x, y = findFreeSlot(items, nextItem)
	if not x or not y then
		return false
	end

	nextItem.Position = { X = x, Y = y }
	nextItem.Rotation = 0
	table.insert(items, nextItem)
	playerInventories[player] = items
	pushInventory(player)
	toastRemote:FireClient(player, {
		Message = `Acquired {definition.Name}`,
		Variant = "success",
	})
	return true
end

function InventoryService.RemoveItem(player: Player, itemId: string)
	local items = playerInventories[player]
	if not items then
		return false
	end

	for index, item in ipairs(items) do
		if item.Id == itemId then
			table.remove(items, index)
			pushInventory(player)
			return true
		end
	end

	return false
end

function InventoryService.MoveItem(player: Player, itemId: string, newX: number, newY: number)
	local items = playerInventories[player]
	if not items then
		return false
	end

	local target = getItemById(items, itemId)
	if not target then
		return false
	end

	if not canPlace(items, target, newX, newY, target.Rotation) then
		return false
	end

	target.Position = { X = newX, Y = newY }
	pushInventory(player)
	return true
end

function InventoryService.RotateItem(player: Player, itemId: string)
	local items = playerInventories[player]
	if not items then
		return false
	end

	local target = getItemById(items, itemId)
	if not target then
		return false
	end

	local nextRotation = (target.Rotation + 90) % 360
	if not canPlace(items, target, target.Position.X, target.Position.Y, nextRotation) then
		return false
	end

	target.Rotation = nextRotation
	pushInventory(player)
	return true
end

function InventoryService.UseItem(player: Player, itemId: string)
	if itemId == ItemIds.HERB then
		local playerStateService = services and services.PlayerStateService
		if playerStateService then
			local state = playerStateService.GetState(player)
			if state then
				playerStateService.UpdateState(player, {
					Health = math.min(state.Health + 25, 100),
				})
			end
		end
		local removed = InventoryService.RemoveItem(player, itemId)
		if removed then
			toastRemote:FireClient(player, {
				Message = "Used Green Herb",
				Variant = "success",
			})
		end
		return removed
	end

	return InventoryService.HasItem(player, itemId)
end

return InventoryService
