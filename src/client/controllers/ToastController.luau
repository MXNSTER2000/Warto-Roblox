local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local ToastController = {}

local toastRemote: RemoteEvent
local listeners = {}
local isStarted = false

local function notifyListeners(toast)
	for _, listener in ipairs(listeners) do
		listener(toast)
	end
end

function ToastController.Start()
	if isStarted then
		return
	end

	isStarted = true
	toastRemote = Remotes.GetRemoteEvent(RemoteNames.ToastPushed)
	toastRemote.OnClientEvent:Connect(function(toast)
		if typeof(toast) == "table" then
			notifyListeners(toast)
		end
	end)
end

function ToastController.Subscribe(listener)
	table.insert(listeners, listener)

	return function()
		for index, callback in ipairs(listeners) do
			if callback == listener then
				table.remove(listeners, index)
				break
			end
		end
	end
end

return ToastController
