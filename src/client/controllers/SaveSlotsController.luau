local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local SaveSlotsController = {}

local currentSlots = {}
local listeners = {}
local isStarted = false
local saveSlotsUpdatedRemote: RemoteEvent
local requestSaveSlotsRemote: RemoteFunction
local requestLoadSlotRemote: RemoteFunction
local requestSaveSlotRemote: RemoteFunction
local openSaveManagerRemote: RemoteEvent
local openManagerListeners = {}

local function notify()
	for _, listener in ipairs(listeners) do
		listener(currentSlots)
	end
end

function SaveSlotsController.Start()
	if isStarted then
		return
	end

	isStarted = true
	saveSlotsUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.SaveSlotsUpdated)
	requestSaveSlotsRemote = Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlots)
	requestLoadSlotRemote = Remotes.GetRemoteFunction(RemoteNames.RequestLoadSlot)
	requestSaveSlotRemote = Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlot)
	openSaveManagerRemote = Remotes.GetRemoteEvent(RemoteNames.OpenSaveManager)

	saveSlotsUpdatedRemote.OnClientEvent:Connect(function(nextSlots)
		currentSlots = nextSlots or {}
		notify()
	end)

	openSaveManagerRemote.OnClientEvent:Connect(function()
		for _, listener in ipairs(openManagerListeners) do
			listener()
		end
	end)

	local ok, result = pcall(function()
		return requestSaveSlotsRemote:InvokeServer()
	end)
	if ok and type(result) == "table" then
		currentSlots = result
		notify()
	end
end

function SaveSlotsController.SubscribeOpenManager(listener)
	table.insert(openManagerListeners, listener)

	return function()
		for index, callback in ipairs(openManagerListeners) do
			if callback == listener then
				table.remove(openManagerListeners, index)
				break
			end
		end
	end
end

function SaveSlotsController.GetSlots()
	return currentSlots
end

function SaveSlotsController.Subscribe(listener)
	table.insert(listeners, listener)
	listener(currentSlots)

	return function()
		for index, callback in ipairs(listeners) do
			if callback == listener then
				table.remove(listeners, index)
				break
			end
		end
	end
end

function SaveSlotsController.LoadSlot(slotId: string)
	local ok, result = pcall(function()
		return requestLoadSlotRemote:InvokeServer(slotId)
	end)
	return ok and result == true
end

function SaveSlotsController.SaveSlot(slotId: string)
	local ok, result = pcall(function()
		return requestSaveSlotRemote:InvokeServer(slotId)
	end)
	return ok and result == true
end

return SaveSlotsController
