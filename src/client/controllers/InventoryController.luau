local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local InventoryController = {}

local inventoryUpdatedRemote: RemoteEvent
local requestMoveItemRemote: RemoteEvent
local requestRotateItemRemote: RemoteEvent
local requestUseItemRemote: RemoteEvent
local currentInventory = {}
local listeners = {}
local isStarted = false

local function notifyListeners()
	for _, listener in ipairs(listeners) do
		listener(currentInventory)
	end
end

function InventoryController.Start()
	if isStarted then
		return
	end

	isStarted = true
	inventoryUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.InventoryUpdated)
	requestMoveItemRemote = Remotes.GetRemoteEvent(RemoteNames.RequestMoveItem)
	requestRotateItemRemote = Remotes.GetRemoteEvent(RemoteNames.RequestRotateItem)
	requestUseItemRemote = Remotes.GetRemoteEvent(RemoteNames.RequestUseItem)

	inventoryUpdatedRemote.OnClientEvent:Connect(function(nextInventory)
		currentInventory = nextInventory
		notifyListeners()
	end)
end

function InventoryController.GetInventory()
	return currentInventory
end

function InventoryController.Subscribe(listener)
	table.insert(listeners, listener)
	listener(currentInventory)

	return function()
		for index, callback in ipairs(listeners) do
			if callback == listener then
				table.remove(listeners, index)
				break
			end
		end
	end
end

function InventoryController.MoveItem(itemId: string, newX: number, newY: number)
	requestMoveItemRemote:FireServer(itemId, newX, newY)
end

function InventoryController.RotateItem(itemId: string)
	requestRotateItemRemote:FireServer(itemId)
end

function InventoryController.UseItem(itemId: string)
	requestUseItemRemote:FireServer(itemId)
end

return InventoryController
