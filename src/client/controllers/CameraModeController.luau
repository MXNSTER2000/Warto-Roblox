local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CameraModeController = {}

local player = Players.LocalPlayer
local ACTION_NAME = "ToggleCameraMode"

local function isFirstPersonMode()
	return player.CameraMode == Enum.CameraMode.LockFirstPerson
end

local function applyMode(enabled: boolean)
	if enabled then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		return
	end

	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 12
	player.CameraMaxZoomDistance = 12
	game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.Default

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom

		local character = player.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end

	-- Roblox can re-apply camera constraints in the same frame; reinforce on next tick.
	task.defer(function()
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 12
	end)
end

local function toggleMode()
	applyMode(not isFirstPersonMode())
end

function CameraModeController.Toggle()
	toggleMode()
end

function CameraModeController.SetFirstPerson(enabled: boolean)
	applyMode(enabled)
end

function CameraModeController.Start()
	print("CameraModeController started")
	ContextActionService:BindAction(ACTION_NAME, function(actionName, inputState)
		if inputState == Enum.UserInputState.Begin then
			print("Toggling camera mode")
			toggleMode()
		end
	end, false, Enum.KeyCode.V)
end

return CameraModeController
