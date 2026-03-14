local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local PlayerStateTypes = require(ReplicatedStorage.Shared.types.PlayerStateTypes)

type PlayerRuntimeState = PlayerStateTypes.PlayerRuntimeState

local RuntimeStateController = {}

local runtimeStateUpdatedRemote: RemoteEvent
local currentState: PlayerRuntimeState = PlayerStateTypes.createDefaultState()
local listeners = {}
local isStarted = false

local function notifyListeners()
	for _, listener in ipairs(listeners) do
		listener(currentState)
	end
end

function RuntimeStateController.Start()
	if isStarted then
		return
	end

	isStarted = true
	runtimeStateUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.RuntimeStateUpdated)
	runtimeStateUpdatedRemote.OnClientEvent:Connect(function(nextState: PlayerRuntimeState)
		currentState = nextState
		notifyListeners()
	end)
end

function RuntimeStateController.GetState(): PlayerRuntimeState
	return currentState
end

function RuntimeStateController.Subscribe(listener: (PlayerRuntimeState) -> ())
	table.insert(listeners, listener)
	listener(currentState)

	return function()
		for index, callback in ipairs(listeners) do
			if callback == listener then
				table.remove(listeners, index)
				break
			end
		end
	end
end

return RuntimeStateController
