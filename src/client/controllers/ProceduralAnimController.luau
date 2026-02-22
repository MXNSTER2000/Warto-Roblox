--[[
	ProceduralAnimController
	
	Targeted approach:
	  - Finds and suppresses ONLY walk/run animation tracks (not idle)
	    by checking AnimationPriority == Movement
	  - Runs at highest render priority to ensure we have final say
	  - Applies procedural side-step and backstep gaits
	  - Restores walk tracks when returning to forward movement
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ProceduralAnimController = {}

local player = Players.LocalPlayer

-- ═══════════════════════════════════════════════════════════
-- CONFIGURATION
-- ═══════════════════════════════════════════════════════════

-- Body lean
local STRAFE_LEAN_ANGLE = math.rad(5)
local BACKSTEP_LEAN_ANGLE = math.rad(4)
local HEAD_STABILIZE = 0.4

-- Strafe side-step
local STRAFE_STEP_SPEED = 5.5
local STRAFE_HIP_SPREAD = math.rad(10)
local STRAFE_STEP_LIFT = math.rad(15)
local STRAFE_KNEE_BEND = math.rad(20)
local STRAFE_ANKLE_TILT = math.rad(4)

-- Backstep
local BACKSTEP_SPEED = 4.5
local BACKSTEP_SWING = math.rad(18)
local BACKSTEP_KNEE = math.rad(16)

-- Arms
local ARM_STRAFE_OUT = math.rad(8)
local ARM_BACKSTEP_GUARD = math.rad(6)

-- Smoothing
local SMOOTH_SPEED = 10

-- Run LAST so we always have final word on transforms
local RENDER_STEP_NAME = "ProceduralAnim"

-- ═══════════════════════════════════════════════════════════
-- STATE
-- ═══════════════════════════════════════════════════════════

local currentLeanZ = 0
local currentLeanX = 0
local currentRightDot = 0
local currentForwardDot = 0
local currentIntensity = 0
type JointMap = {
	Waist: Motor6D?,
	Neck: Motor6D?,
	RightShoulder: Motor6D?,
	LeftShoulder: Motor6D?,
	RightHip: Motor6D?,
	LeftHip: Motor6D?,
	RightKnee: Motor6D?,
	LeftKnee: Motor6D?,
	RightAnkle: Motor6D?,
	LeftAnkle: Motor6D?,
}

local function emptyJoints(): JointMap
	return {
		Waist = nil,
		Neck = nil,
		RightShoulder = nil,
		LeftShoulder = nil,
		RightHip = nil,
		LeftHip = nil,
		RightKnee = nil,
		LeftKnee = nil,
		RightAnkle = nil,
		LeftAnkle = nil,
	}
end

local joints: JointMap = emptyJoints()
local cachedAnimator: Animator? = nil
local suppressedTracks: { [AnimationTrack]: number } = {}
local lastWaistOffset = CFrame.identity
local lastNeckOffset = CFrame.identity

-- ═══════════════════════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════════════════════

local function findMotor6D(parent: Instance, name: string): Motor6D?
	for _, child in ipairs(parent:GetDescendants()) do
		if child:IsA("Motor6D") and child.Name == name then
			return child
		end
	end
	return nil
end

local function cacheJoints(character: Model)
	joints = {
		Waist = findMotor6D(character, "Waist"),
		Neck = findMotor6D(character, "Neck"),
		RightShoulder = findMotor6D(character, "RightShoulder"),
		LeftShoulder = findMotor6D(character, "LeftShoulder"),
		RightHip = findMotor6D(character, "RightHip"),
		LeftHip = findMotor6D(character, "LeftHip"),
		RightKnee = findMotor6D(character, "RightKnee"),
		LeftKnee = findMotor6D(character, "LeftKnee"),
		RightAnkle = findMotor6D(character, "RightAnkle"),
		LeftAnkle = findMotor6D(character, "LeftAnkle"),
	}

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		cachedAnimator = humanoid:FindFirstChildOfClass("Animator")
	end
end

local resetGaitTransforms: () -> ()

local function clearJoints()
	-- Restore any suppressed tracks before clearing
	for track, origWeight in pairs(suppressedTracks) do
		if track and track.IsPlaying then
			track:AdjustWeight(origWeight, 0.3)
		end
	end
	suppressedTracks = {}
	resetGaitTransforms()
	joints = emptyJoints()
	cachedAnimator = nil
	lastWaistOffset = CFrame.identity
	lastNeckOffset = CFrame.identity
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

resetGaitTransforms = function()
	if joints.RightHip then
		joints.RightHip.Transform = CFrame.identity
	end
	if joints.LeftHip then
		joints.LeftHip.Transform = CFrame.identity
	end
	if joints.RightKnee then
		joints.RightKnee.Transform = CFrame.identity
	end
	if joints.LeftKnee then
		joints.LeftKnee.Transform = CFrame.identity
	end
	if joints.RightAnkle then
		joints.RightAnkle.Transform = CFrame.identity
	end
	if joints.LeftAnkle then
		joints.LeftAnkle.Transform = CFrame.identity
	end
	if joints.RightShoulder then
		joints.RightShoulder.Transform = CFrame.identity
	end
	if joints.LeftShoulder then
		joints.LeftShoulder.Transform = CFrame.identity
	end
end

-- ═══════════════════════════════════════════════════════════
-- TARGETED TRACK SUPPRESSION
-- Only suppress Movement-priority tracks (walk/run), NOT idle/action
-- ═══════════════════════════════════════════════════════════

local function isMovementTrack(track: AnimationTrack): boolean
	-- Movement tracks: walk, run. These have Movement or Core priority
	-- Idle tracks usually have Idle priority
	local priority = track.Priority
	return priority == Enum.AnimationPriority.Movement or priority == Enum.AnimationPriority.Core
end

local function updateTrackSuppression(shouldSuppress: boolean)
	if not cachedAnimator then
		return
	end

	local playingTracks = cachedAnimator:GetPlayingAnimationTracks()

	if shouldSuppress then
		for _, track in ipairs(playingTracks) do
			if isMovementTrack(track) and track.WeightCurrent > 0.01 then
				-- Save original weight if not already tracked
				if not suppressedTracks[track] then
					suppressedTracks[track] = track.WeightCurrent
				end
				-- Fade weight to 0
				track:AdjustWeight(0, 0.15)
			end
		end
	else
		-- Restore suppressed tracks
		for track, origWeight in pairs(suppressedTracks) do
			if track.IsPlaying then
				track:AdjustWeight(origWeight, 0.2)
			end
		end
		suppressedTracks = {}
	end

	-- Cleanup stopped tracks
	for track in pairs(suppressedTracks) do
		if not track.IsPlaying then
			suppressedTracks[track] = nil
		end
	end
end

-- ═══════════════════════════════════════════════════════════
-- GAITS
-- ═══════════════════════════════════════════════════════════

local function applyStrafeGait(time: number, rightDot: number, intensity: number)
	local phase = time * STRAFE_STEP_SPEED
	local sinP = math.sin(phase)
	local cosP = math.cos(phase)
	local dir = if rightDot > 0 then 1 else -1

	-- LEGS — true side-step
	if joints.RightHip then
		local spread = dir * STRAFE_HIP_SPREAD * intensity
		local liftP = if dir > 0 then sinP else -sinP
		local lift = math.max(0, liftP) * STRAFE_STEP_LIFT * intensity
		joints.RightHip.Transform = CFrame.Angles(-lift, 0, spread + sinP * math.rad(3) * intensity)
	end

	if joints.LeftHip then
		local spread = dir * STRAFE_HIP_SPREAD * intensity
		local liftP = if dir < 0 then sinP else -sinP
		local lift = math.max(0, liftP) * STRAFE_STEP_LIFT * intensity
		joints.LeftHip.Transform = CFrame.Angles(-lift, 0, -spread - sinP * math.rad(3) * intensity)
	end

	if joints.RightKnee then
		local liftP = if dir > 0 then sinP else -sinP
		local bend = math.max(0, liftP) * STRAFE_KNEE_BEND * intensity
		joints.RightKnee.Transform = CFrame.Angles(bend, 0, 0)
	end

	if joints.LeftKnee then
		local liftP = if dir < 0 then sinP else -sinP
		local bend = math.max(0, liftP) * STRAFE_KNEE_BEND * intensity
		joints.LeftKnee.Transform = CFrame.Angles(bend, 0, 0)
	end

	if joints.RightAnkle then
		joints.RightAnkle.Transform = CFrame.Angles(0, 0, cosP * STRAFE_ANKLE_TILT * dir * intensity)
	end

	if joints.LeftAnkle then
		joints.LeftAnkle.Transform = CFrame.Angles(0, 0, -cosP * STRAFE_ANKLE_TILT * dir * intensity)
	end

	-- ARMS — balance pose
	if joints.RightShoulder then
		local sway = cosP * math.rad(4) * intensity
		joints.RightShoulder.Transform = CFrame.Angles(sway, 0, ARM_STRAFE_OUT * intensity)
	end

	if joints.LeftShoulder then
		local sway = -cosP * math.rad(4) * intensity
		joints.LeftShoulder.Transform = CFrame.Angles(sway, 0, -ARM_STRAFE_OUT * intensity)
	end
end

local function applyBackstepGait(time: number, intensity: number)
	local phase = time * BACKSTEP_SPEED
	local sinP = math.sin(phase)

	if joints.RightHip then
		joints.RightHip.Transform = CFrame.Angles(sinP * BACKSTEP_SWING * intensity, 0, 0)
	end

	if joints.LeftHip then
		joints.LeftHip.Transform = CFrame.Angles(-sinP * BACKSTEP_SWING * intensity, 0, 0)
	end

	if joints.RightKnee then
		joints.RightKnee.Transform = CFrame.Angles(math.max(0, sinP) * BACKSTEP_KNEE * intensity, 0, 0)
	end

	if joints.LeftKnee then
		joints.LeftKnee.Transform = CFrame.Angles(math.max(0, -sinP) * BACKSTEP_KNEE * intensity, 0, 0)
	end

	if joints.RightShoulder then
		local swing = -sinP * math.rad(5) * intensity
		joints.RightShoulder.Transform = CFrame.Angles(ARM_BACKSTEP_GUARD * intensity + swing, 0, 0)
	end

	if joints.LeftShoulder then
		local swing = sinP * math.rad(5) * intensity
		joints.LeftShoulder.Transform = CFrame.Angles(ARM_BACKSTEP_GUARD * intensity + swing, 0, 0)
	end
end

-- ═══════════════════════════════════════════════════════════
-- MAIN UPDATE
-- ═══════════════════════════════════════════════════════════

local function onRenderStepped(dt: number)
	local character = player.Character
	if not character then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart or humanoid:GetState() == Enum.HumanoidStateType.Dead then
		return
	end

	if not joints.Waist then
		cacheJoints(character)
		if not joints.Waist then
			return
		end
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	-- Movement analysis
	local moveDir = humanoid.MoveDirection
	local isMoving = moveDir.Magnitude > 0.1
	local speed = rootPart.AssemblyLinearVelocity.Magnitude

	local camLook = camera.CFrame.LookVector
	local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
	if flatLook.Magnitude < 0.01 then
		return
	end
	flatLook = flatLook.Unit
	local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)

	local targetFwd = if isMoving then moveDir:Dot(flatLook) else 0
	local targetRight = if isMoving then moveDir:Dot(flatRight) else 0

	local smoothT = math.min(dt * SMOOTH_SPEED, 1)
	currentForwardDot = lerp(currentForwardDot, targetFwd, smoothT)
	currentRightDot = lerp(currentRightDot, targetRight, smoothT)

	local targetIntensity = if isMoving then math.clamp(speed / 16, 0, 1) else 0
	currentIntensity = lerp(currentIntensity, targetIntensity, smoothT)

	local isStrafing = math.abs(currentRightDot) > 0.3 and math.abs(currentForwardDot) < 0.5
	local isBackstepping = currentForwardDot < -0.3
	local needsOverride = (isStrafing or isBackstepping) and currentIntensity > 0.1

	-- Suppress/restore walk tracks
	updateTrackSuppression(needsOverride)

	-- Body lean (composited on existing transform)
	local targetLeanZ = -currentRightDot * STRAFE_LEAN_ANGLE
	local targetLeanX = if isBackstepping then -BACKSTEP_LEAN_ANGLE * math.abs(currentForwardDot) else 0
	currentLeanZ = lerp(currentLeanZ, targetLeanZ, smoothT)
	currentLeanX = lerp(currentLeanX, targetLeanX, smoothT)

	if joints.Waist then
		local newOffset = CFrame.Angles(currentLeanX, 0, currentLeanZ)
		local baseTransform = joints.Waist.Transform * lastWaistOffset:Inverse()
		joints.Waist.Transform = baseTransform * newOffset
		lastWaistOffset = newOffset
	end

	if joints.Neck then
		local newOffset = CFrame.Angles(-currentLeanX * HEAD_STABILIZE, 0, -currentLeanZ * HEAD_STABILIZE)
		local baseTransform = joints.Neck.Transform * lastNeckOffset:Inverse()
		joints.Neck.Transform = baseTransform * newOffset
		lastNeckOffset = newOffset
	end

	-- Root bob during override (non-accumulative)
	if needsOverride then
		local sSpeed = if isStrafing then STRAFE_STEP_SPEED else BACKSTEP_SPEED
		local bobY = math.sin(tick() * sSpeed * 2) * 0.04 * currentIntensity
		if joints.Waist then
			local bobOffset = CFrame.new(0, bobY, 0)
			local baseTransform = joints.Waist.Transform * lastWaistOffset:Inverse()
			local composedOffset = lastWaistOffset * bobOffset
			joints.Waist.Transform = baseTransform * composedOffset
		end
	end

	-- Apply gaits
	local time = tick()
	if isStrafing and currentIntensity > 0.1 then
		applyStrafeGait(time, currentRightDot, currentIntensity)
	elseif isBackstepping and currentIntensity > 0.1 then
		applyBackstepGait(time, currentIntensity)
	else
		resetGaitTransforms()
	end
end

-- ═══════════════════════════════════════════════════════════
-- LIFECYCLE
-- ═══════════════════════════════════════════════════════════

local function onCharacterAdded(character)
	character:WaitForChild("Humanoid", 10)
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.2)

	cacheJoints(character)
	lastWaistOffset = CFrame.identity
	lastNeckOffset = CFrame.identity

	if joints.Waist then
		print("ProceduralAnimController: R15 joints cached successfully")
	else
		warn("ProceduralAnimController: Could not find R15 joints — procedural anim disabled")
	end
end

function ProceduralAnimController.Start()
	print("ProceduralAnimController started")

	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end

	player.CharacterAdded:Connect(function(char)
		clearJoints()
		onCharacterAdded(char)
	end)

	-- Use Camera.Value + 10 to run VERY late, well after the Animator
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 10, onRenderStepped)
end

function ProceduralAnimController.Stop()
	RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	clearJoints()
	lastWaistOffset = CFrame.identity
	lastNeckOffset = CFrame.identity
	currentLeanZ = 0
	currentLeanX = 0
	currentRightDot = 0
	currentForwardDot = 0
	currentIntensity = 0
end

return ProceduralAnimController
