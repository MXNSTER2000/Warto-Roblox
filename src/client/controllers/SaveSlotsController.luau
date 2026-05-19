local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local Signal = require(Packages.signal)
local Trove = require(Packages.trove)
local UISignals = require(script.Parent.Parent.utils.Signals.UISignals)

local SaveSlotsController = {}

local currentSlots = {}
local isStarted = false
local saveSlotsUpdatedRemote: RemoteEvent
local requestSaveSlotsRemote: RemoteFunction
local requestLoadSlotRemote: RemoteFunction
local requestSaveSlotRemote: RemoteFunction
local openSaveManagerRemote: RemoteEvent
local trove = Trove.new()

SaveSlotsController.SlotsUpdated = Signal.new()

local function notify()
	SaveSlotsController.SlotsUpdated:Fire(currentSlots)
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

	trove:Connect(saveSlotsUpdatedRemote.OnClientEvent, function(nextSlots)
		currentSlots = nextSlots or {}
		notify()
	end)

	trove:Connect(openSaveManagerRemote.OnClientEvent, function()
		UISignals.OpenSaveManager:Fire()
	end)

	local ok, result = pcall(function()
		return requestSaveSlotsRemote:InvokeServer()
	end)
	if ok and type(result) == "table" then
		currentSlots = result
		notify()
	end
end

function SaveSlotsController.GetSlots()
	return currentSlots
end

function SaveSlotsController.OpenManager()
	UISignals.OpenSaveManager:Fire()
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

function SaveSlotsController.Destroy()
	trove:Destroy()
	SaveSlotsController.SlotsUpdated:DisconnectAll()
end

return SaveSlotsController
