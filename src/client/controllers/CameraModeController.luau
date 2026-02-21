local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local CameraModeController = {}

local player = Players.LocalPlayer
local ACTION_NAME = "ToggleCameraMode"

local RE_CAMERA_OFFSET = Vector3.new(2, 0.5, 0) -- Right shoulder offset
local DEFAULT_CAMERA_OFFSET = Vector3.new(0, 0, 0)

local function isFirstPersonMode()
	return player.CameraMode == Enum.CameraMode.LockFirstPerson
end

local function applyMode(enabled: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if enabled then
		-- Switch to First Person
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		if humanoid then
			local tween = TweenService:Create(humanoid, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CameraOffset = DEFAULT_CAMERA_OFFSET
			})
			tween:Play()
		end
		return
	end

	-- Switch to Third Person (RE Style)
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 4
	player.CameraMaxZoomDistance = 8
	game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.LockCenter

	if humanoid then
		local tween = TweenService:Create(humanoid, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CameraOffset = RE_CAMERA_OFFSET
		})
		tween:Play()
		
		-- Ensure AutoRotate is enabled for RE style movement
		humanoid.AutoRotate = true 
	end

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end

	-- Roblox can re-apply camera constraints in the same frame; reinforce on next tick.
	task.defer(function()
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 4
		player.CameraMaxZoomDistance = 8
		
		-- Force initial zoom setting if needed, though Min/Max usually handles it.
		if camera then
			-- We don't force CFrame here to allow smooth transition by Roblox camera, 
			-- but setting Min/Max clamps it.
		end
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
	
	-- Ensure initial state is correct if character spawns
	player.CharacterAdded:Connect(function(char)
		local humanoid = char:WaitForChild("Humanoid", 10)
		if humanoid then
			if isFirstPersonMode() then
				humanoid.CameraOffset = DEFAULT_CAMERA_OFFSET
			else
				-- Apply TPS offset immediately on spawn
				humanoid.CameraOffset = RE_CAMERA_OFFSET
				player.CameraMinZoomDistance = 4
				player.CameraMaxZoomDistance = 8
			end
		end
	end)

	ContextActionService:BindAction(ACTION_NAME, function(actionName, inputState)
		if inputState == Enum.UserInputState.Begin then
			print("Toggling camera mode")
			toggleMode()
		end
	end, false, Enum.KeyCode.V)
end

return CameraModeController
