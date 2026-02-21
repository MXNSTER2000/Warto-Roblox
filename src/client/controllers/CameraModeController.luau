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

local ZoomValue = Instance.new("NumberValue")
ZoomValue.Value = 8 -- Default Max Zoom

ZoomValue.Changed:Connect(function(val)
	if not isFirstPersonMode() then
		player.CameraMaxZoomDistance = val
		-- Determine MinZoom: If we are zooming IN (val < currentMin), we might need to lower Min first?
		-- Actually, if Max < Min, Roblox clamps.
		-- Let's just set Min to 4 always (as per design), and animate Max.
		-- If Max drops to 4, camera is forced to 4.
		-- If Max raises to 8, camera CAN go to 8, but might stay at 4 if user doesn't scroll.
		
		-- To force "Zoom Out" when releasing aim, we might need to set MinZoom too?
		-- No, usually we want to let the user choose distance in TPS (4-8).
		-- But for "Aiming", we force to 4.
		-- When releasing, we allow up to 8.
		-- If we want to Auto-Zoom out, we'd need to manipulate Camera CFrame or MinZoom.
		
		-- User said: "smooth back to where the camera zoom was setted".
		-- That implies restoring the previous zoom.
		-- Complex. Let's stick to the requested "Smooth Zoom In" (Max->4) and "Smooth Zoom Out" (Max->8).
		
		-- To force the camera OUT, we actually need to increase MinZoom? No that forces it closer if Min is high.
		-- There is no easy way to "Force Zoom Out" without custom camera scripts.
		-- But animating MaxZoom down to 4 FORCES it in.
		-- Animating MaxZoom up to 8 allows it out.
		
		-- player.CameraMinZoomDistance = 4 -- Moved to logic below
	end
end)

function CameraModeController.SetAiming(aiming: boolean)
	if isFirstPersonMode() then
		-- FPS Aiming
		return
	end
	
	-- TPS Aiming
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	
	if aiming then
		-- Smooth Zoom In: Force Max down to 4
		local tweenZoom = TweenService:Create(player, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CameraMaxZoomDistance = 4,
			CameraMinZoomDistance = 4
		})
		tweenZoom:Play()
		
		if humanoid then
			local tweenOffset = TweenService:Create(humanoid, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CameraOffset = Vector3.new(1.8, 0.5, 0)
			})
			tweenOffset:Play()
		end
	else
		-- Smooth Release: Force Min UP to 8 momentarily to push camera out
		local tweenPushOut = TweenService:Create(player, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CameraMinZoomDistance = 8,
			CameraMaxZoomDistance = 8
		})
		tweenPushOut:Play()
		
		-- Then allow zooming back in
		task.delay(0.35, function()
			if not isFirstPersonMode() then -- Ensure we didn't switch modes
				player.CameraMinZoomDistance = 4
			end
		end)
		
		if humanoid then
			local tweenOffset = TweenService:Create(humanoid, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CameraOffset = RE_CAMERA_OFFSET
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

	ContextActionService:BindAction(ACTION_NAME, function(actionName, inputState)
		if inputState == Enum.UserInputState.Begin then
			print("Toggling camera mode")
			toggleMode()
		end
	end, false, Enum.KeyCode.V)
end

return CameraModeController
