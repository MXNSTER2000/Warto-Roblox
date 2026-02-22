local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ContextActionService = game:GetService("ContextActionService")

local MovementController = {}

local player = Players.LocalPlayer

-- Speed Configuration
local BASE_SPEED = 8
local STRAFE_SPEED_MULT = 0.75
local BACKSTEP_SPEED_MULT = 0.6
local SPRINT_SPEED_MULT = 1.55

local currentSpeedMultiplier = 1
local SPEED_SMOOTHING = 1.8 -- How fast the speed blends (lower = more gradual)

-- Sprint Configuration
local TIME_TO_SPRINT = 2.2

-- Thresholds for direction detection (dot product)
local BACKSTEP_THRESHOLD = -0.5
local STRAFE_THRESHOLD = 0.5
local FORWARD_CLEAR_THRESHOLD = 0.3

local currentMoveVelocity = Vector3.zero

-- Rotation smoothing
local ROTATION_SPEED = 8 -- Higher = snappier rotation toward camera

local ACTION_DISABLE_JUMP = "DisableJump"

local heartbeatConnection = nil

local function disableJump(humanoid: Humanoid)
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0

	ContextActionService:BindAction(ACTION_DISABLE_JUMP, function()
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
end

local function getSpeedMultiplier(moveDir: Vector3, lookVector: Vector3, rightVector: Vector3): number
	if moveDir.Magnitude < 0.01 then
		return 1
	end

	local forwardDot = moveDir:Dot(lookVector)
	local rightDot = moveDir:Dot(rightVector)

	-- Backpedaling
	if forwardDot < BACKSTEP_THRESHOLD then
		return BACKSTEP_SPEED_MULT
	end

	-- Pure strafing
	if math.abs(rightDot) > STRAFE_THRESHOLD and math.abs(forwardDot) < FORWARD_CLEAR_THRESHOLD then
		return STRAFE_SPEED_MULT
	end

	return 1
end

local isAiming = false
local forwardMoveTime = 0
local aimAnimTrack: AnimationTrack? = nil
local AIM_ANIM_ID = "rbxassetid://75433928630842"
local ProceduralAnimController = require(script.Parent.ProceduralAnimController)

local function onAimAction(_actionName, inputState, _inputObject)
	if inputState == Enum.UserInputState.Begin then
		isAiming = true
		ProceduralAnimController.SetAiming(true)
		if aimAnimTrack then
			aimAnimTrack:Play(0.2) -- 0.2s fade in
		end
	elseif inputState == Enum.UserInputState.End then
		isAiming = false
		ProceduralAnimController.SetAiming(false)
		if aimAnimTrack then
			aimAnimTrack:Stop(0.2) -- 0.2s fade out
		end
	end
	return Enum.ContextActionResult.Pass
end

local function onHeartbeat(dt)
	local character = player.Character
	if not character then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")

	if not humanoid or not rootPart or humanoid:GetState() == Enum.HumanoidStateType.Dead then
		return
	end

	-- Get camera look direction projected onto XZ plane (ignore pitch)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local cameraLook = camera.CFrame.LookVector
	local flatLook = Vector3.new(cameraLook.X, 0, cameraLook.Z)

	if flatLook.Magnitude < 0.01 then
		return
	end

	flatLook = flatLook.Unit

	-- Smoothly rotate character to face camera direction
	local currentCFrame = rootPart.CFrame
	local targetCFrame = CFrame.lookAt(currentCFrame.Position, currentCFrame.Position + flatLook)

	-- Lerp rotation for smooth turning
	local rotateAlpha = math.min(dt * ROTATION_SPEED, 1)
	rootPart.CFrame = currentCFrame:Lerp(targetCFrame, rotateAlpha)

	-- Use camera-relative vectors for speed multiplier (since character now faces camera)
	local cameraRight = Vector3.new(-cameraLook.Z, 0, cameraLook.X).Unit -- perpendicular on XZ
	local moveDir = humanoid.MoveDirection

	local forwardDot = moveDir:Dot(flatLook)
	local rightDot = moveDir:Dot(cameraRight)

	local multiplier = getSpeedMultiplier(moveDir, flatLook, cameraRight)

	-- Auto-sprint logic
	local isMovingForwardPure = (forwardDot > FORWARD_CLEAR_THRESHOLD)
		and (math.abs(rightDot) < STRAFE_THRESHOLD)
		and (moveDir.Magnitude >= 0.01)

	if isMovingForwardPure and not isAiming then
		forwardMoveTime = math.min(forwardMoveTime + dt, TIME_TO_SPRINT)
	else
		-- If we stop moving forward pure, smoothly lose sprint momentum
		forwardMoveTime = math.max(forwardMoveTime - (dt * 2), 0)
	end

	-- Apply aim speed overrides
	local targetMultiplier = multiplier
	if isAiming then
		targetMultiplier = targetMultiplier * 0.95
	else
		-- Gradual sprint interpolation based on how long we've been moving forward
		local sprintAlpha = math.clamp(forwardMoveTime / TIME_TO_SPRINT, 0, 1)

		-- Use a slight ease-in curve for a heavier feel (alpha^2), or just use `sprintAlpha` for linear
		local easedAlpha = sprintAlpha * sprintAlpha
		targetMultiplier = targetMultiplier + (SPRINT_SPEED_MULT - targetMultiplier) * easedAlpha
	end

	-- Smooth out the overall speed changes (e.g., stopping or sudden turns)
	local speedAlpha = 1 - math.exp(-SPEED_SMOOTHING * dt)
	currentSpeedMultiplier += (targetMultiplier - currentSpeedMultiplier) * speedAlpha

	-- Apply physical inertia / deceleration to the actual movement
	-- When `moveDir` goes to Vector3.zero, we don't immediately stop.
	if moveDir.Magnitude > 0 then
		currentMoveVelocity = currentMoveVelocity:Lerp(moveDir, dt * 8) -- Accelerate quickly
	else
		currentMoveVelocity = currentMoveVelocity:Lerp(Vector3.zero, dt * 5) -- Decelerate smoothly
	end

	-- Prevent micro-drifting when completely stopped
	if currentMoveVelocity.Magnitude < 0.05 then
		currentMoveVelocity = Vector3.zero
	end

	humanoid.WalkSpeed = BASE_SPEED * currentSpeedMultiplier
	humanoid:Move(currentMoveVelocity, false)
end

local function createPlaceholderGun(character)
	local rightHand = character:WaitForChild("RightHand", 5)
	if not rightHand then
		return
	end

	-- Create main model
	local gunModel = Instance.new("Model")
	gunModel.Name = "PlaceholderGun"

	-- Slide / Upper part (Laras Atas)
	local slide = Instance.new("Part")
	slide.Name = "Slide"
	slide.Size = Vector3.new(0.3, 0.35, 1.4)
	slide.Color = Color3.fromRGB(150, 150, 150) -- Lighter grey
	slide.Material = Enum.Material.Metal
	slide.CanCollide = false
	slide.Massless = true
	slide.Parent = gunModel

	-- Grip (Gagang)
	local grip = Instance.new("Part")
	grip.Name = "Grip"
	grip.Size = Vector3.new(0.25, 0.7, 0.4)
	grip.Color = Color3.fromRGB(20, 20, 20) -- Black
	grip.Material = Enum.Material.Plastic
	grip.CanCollide = false
	grip.Massless = true
	grip.Parent = gunModel

	-- Position grip relative to slide (bentuk huruf L)
	grip.CFrame = slide.CFrame * CFrame.new(0, -0.4, 0.45) * CFrame.Angles(math.rad(15), 0, 0)

	-- Weld grip to slide
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = slide
	weld.Part1 = grip
	weld.Parent = slide

	gunModel.Parent = character

	-- Attach to hand
	-- We offset the slide forward and up so the grip sits nicely in the palm
	local rightGrip = rightHand:FindFirstChild("RightGripAttachment")
	if rightGrip then
		slide.CFrame = rightHand.CFrame * rightGrip.CFrame * CFrame.new(0, 0.4, -0.4)
	else
		slide.CFrame = rightHand.CFrame * CFrame.new(0, 0.1, -0.6)
	end

	local handWeld = Instance.new("WeldConstraint")
	handWeld.Part0 = rightHand
	handWeld.Part1 = slide
	handWeld.Parent = rightHand
end

local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end

	if not character:FindFirstChild("Animate") then
		warn("MovementController: Animate script not found on character; locomotion can appear as sliding")
	end

	disableJump(humanoid)
	humanoid.WalkSpeed = BASE_SPEED

	-- Disable AutoRotate so the character doesn't turn to face move direction
	-- This is what enables true strafing
	humanoid.AutoRotate = false

	-- Disable jumping via StateChanged as a safety net
	humanoid.StateChanged:Connect(function(_old, new)
		if new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Freefall then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end
	end)

	-- Load custom animations
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local aimAnim = Instance.new("Animation")
		aimAnim.AnimationId = AIM_ANIM_ID
		aimAnimTrack = animator:LoadAnimation(aimAnim)
		if aimAnimTrack then
			aimAnimTrack.Priority = Enum.AnimationPriority.Action
		end
	end

	-- Create placeholder weapon
	createPlaceholderGun(character)
end

function MovementController.Start()
	print("MovementController started")

	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end

	player.CharacterAdded:Connect(onCharacterAdded)

	ContextActionService:BindAction(
		"CharacterAim",
		onAimAction,
		false,
		Enum.UserInputType.MouseButton2,
		Enum.KeyCode.ButtonL2
	)
	heartbeatConnection = RunService.Heartbeat:Connect(onHeartbeat)
end

function MovementController.Stop()
	if heartbeatConnection then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	end

	ContextActionService:UnbindAction(ACTION_DISABLE_JUMP)

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = BASE_SPEED
			humanoid.JumpPower = 50
			humanoid.JumpHeight = 7.2
			humanoid.AutoRotate = true
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
	end
end

return MovementController
