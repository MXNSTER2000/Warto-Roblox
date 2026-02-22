local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local CameraModeController = {}

local player = Players.LocalPlayer
local ACTION_NAME = "ToggleCameraMode"

local RE_CAMERA_OFFSET = Vector3.new(2, 0.5, 0) -- Right shoulder offset (Normal)
local AIM_CAMERA_OFFSET = Vector3.new(1.5, 0.5, 0) -- Tighter shoulder offset (Aiming)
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
			local tween =
				TweenService:Create(humanoid, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CameraOffset = DEFAULT_CAMERA_OFFSET,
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
		local tween =
			TweenService:Create(humanoid, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CameraOffset = RE_CAMERA_OFFSET,
			})
		tween:Play()

		-- AutoRotate is managed by MovementController (set to false for strafing)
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
		-- We don't force CFrame here to allow smooth transition by Roblox camera,
		-- but setting Min/Max clamps it.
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

local lastUserZoom = 8 -- Default Fallback

function CameraModeController.SetAiming(aiming: boolean)
	if isFirstPersonMode() then
		-- FPS Aiming
		return
	end

	-- TPS Aiming
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera

	if aiming then
		-- 1. Capture current zoom distance
		if camera then
			local dist = (camera.CFrame.Position - camera.Focus.Position).Magnitude
			lastUserZoom = math.clamp(dist, 4, 8) -- Ensure it's within our valid range
		end

		-- Smooth Zoom In: Force Max down to 4
		local tweenZoom =
			TweenService:Create(player, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CameraMaxZoomDistance = 4,
				CameraMinZoomDistance = 4,
			})
		tweenZoom:Play()

		if humanoid then
			local tweenOffset =
				TweenService:Create(humanoid, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CameraOffset = AIM_CAMERA_OFFSET,
				})
			tweenOffset:Play()
		end
	else
		-- Smooth Release: Force Min UP to lastUserZoom to push camera out
		local tweenPushOut =
			TweenService:Create(player, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CameraMinZoomDistance = lastUserZoom,
				CameraMaxZoomDistance = lastUserZoom,
			})
		tweenPushOut:Play()

		-- Then unlock the zoom range after transition
		task.delay(0.35, function()
			if not isFirstPersonMode() then
				player.CameraMinZoomDistance = 4
				player.CameraMaxZoomDistance = 8
			end
		end)

		if humanoid then
			local tweenOffset =
				TweenService:Create(humanoid, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CameraOffset = RE_CAMERA_OFFSET,
				})
			tweenOffset:Play()
		end
	end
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

	ContextActionService:BindAction(ACTION_NAME, function(_actionName, inputState)
		if inputState == Enum.UserInputState.Begin then
			print("Toggling camera mode")
			toggleMode()
		end
	end, false, Enum.KeyCode.V)
end

return CameraModeController
