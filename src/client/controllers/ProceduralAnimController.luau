--[[
	ProceduralAnimController — Hybrid: Roblox strafe + C0 upper body overlay
	
	Strategy:
	- Keep Animate script ENABLED → Roblox handles walk/run/strafe/idle legs
	- UseStrafingAnimations = true (set on server) → legs auto-strafe  
	- Layer C0 offsets for upper body only → RE4-style feel
	  • Hip bob + sway (Root)
	  • Waist counter-rotation + lean + breathing (Waist)
	  • Head stabilization (Neck)
	  • Arm swing overlay (Shoulders)
	  • Elbow bend overlay (Elbows)
	
	C0 is never touched by the Animator, so our offsets compose with
	the default animation's Transform → both effects visible.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ProceduralAnimController = {}
local player = Players.LocalPlayer

local DEBUG_INTERVAL = 3
local lastDebugTime = 0

-- ═══════════════════════════════════════════════════════════════════════════
-- TUNABLES
-- ═══════════════════════════════════════════════════════════════════════════

local SPEED_DEAD_ZONE = 0.3
local BLEND_SPEED = 5
local LEAN_SMOOTH = 10

-- Hip / Root (subtle bob + sway)
local HIP_BOB = 0.035
local HIP_SWAY_TILT = math.rad(1.8)
local HIP_SWAY_YAW = math.rad(1.2)
local HIP_LATERAL = 0.02

-- Waist (counter-rotation + directional lean)
local WAIST_COUNTER_YAW = math.rad(2.5)
local WAIST_LEAN_STRAFE = math.rad(4)
local WAIST_LEAN_BACK = math.rad(3)

-- Neck (head stabilization)
local NECK_COUNTER = 0.35
local NECK_BOB = math.rad(0.8)

-- Arms (additive over default anim — keep moderate)
local ARM_SWING = math.rad(0.8)
local ARM_SIDE = math.rad(0.2)
local ARM_STRAFE_MULT = 0.3

-- Idle breathing
local BREATH_HZ = 0.2
local BREATH_AMOUNT = math.rad(2)

-- Aiming
local AIM_SMOOTH = 12

-- ═══════════════════════════════════════════════════════════════════════════
-- TYPES & STATE
-- ═══════════════════════════════════════════════════════════════════════════

type JointData = {
	motor: Motor6D,
	originalC0: CFrame,
}

type RigData = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	rootJoint: JointData?,
	waist: JointData?,
	neck: JointData?,
	leftShoulder: JointData?,
	rightShoulder: JointData?,
	leftElbow: JointData?,
	rightElbow: JointData?,
}

local rig: RigData? = nil
local heartbeatConn: RBXScriptConnection? = nil

local phase = 0
local bodyIntensity = 0
local leanZ = 0
local leanX = 0
local currentSwayScale = 1
local isAiming = false
local aimWeight = 0
local lastMoveDir = Vector3.new(0, 0, 1)

local lastStepPhase = 0

local FOOTSTEP_SOUNDS = {
	"rbxassetid://139932856876296",
}

local function playFootstep(rootPart)
	if #FOOTSTEP_SOUNDS == 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = FOOTSTEP_SOUNDS[math.random(1, #FOOTSTEP_SOUNDS)]
	sound.Volume = 0.3
	sound.TimePosition = 0
	sound.Parent = rootPart
	sound.PlayOnRemove = true
	sound:Destroy()
end

local function zeroState()
	phase = 0
	bodyIntensity = 0
	leanZ = 0
	leanX = 0
	currentSwayScale = 1
	isAiming = false
	aimWeight = 0
	lastMoveDir = Vector3.new(0, 0, 1)
	lastStepPhase = 0
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════════════════════════════════════

local function expSmooth(current: number, target: number, speed: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

local function wrapJoint(parent: Instance?, name: string): JointData?
	if not parent then
		return nil
	end
	local m = parent:FindFirstChild(name)
	if m and m:IsA("Motor6D") then
		return { motor = m, originalC0 = m.C0 }
	end
	return nil
end

local function wrapJointFallback(primary: Instance?, fallback: Instance?, name: string): JointData?
	local j = wrapJoint(primary, name)
	return if j then j else wrapJoint(fallback, name)
end

local function setJointOffset(j: JointData?, offset: CFrame)
	if j then
		j.motor.C0 = j.originalC0 * offset
	end
end

local function resetJoint(j: JointData?)
	if j then
		j.motor.C0 = j.originalC0
	end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- RIG SETUP / TEARDOWN
-- ═══════════════════════════════════════════════════════════════════════════

local function teardownRig()
	if not rig then
		return
	end
	resetJoint(rig.rootJoint)
	resetJoint(rig.waist)
	resetJoint(rig.neck)
	resetJoint(rig.leftShoulder)
	resetJoint(rig.rightShoulder)
	resetJoint(rig.leftElbow)
	resetJoint(rig.rightElbow)
	rig = nil
	zeroState()
end

local function setupRig(character: Model)
	teardownRig()

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		warn("ProceduralAnimController: missing humanoid/root")
		return
	end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("ProceduralAnimController: R15 only")
		return
	end

	local lowerTorso = character:FindFirstChild("LowerTorso")
	local upperTorso = character:FindFirstChild("UpperTorso")
	local head = character:FindFirstChild("Head")
	local leftUpperArm = character:FindFirstChild("LeftUpperArm")
	local rightUpperArm = character:FindFirstChild("RightUpperArm")
	local leftLowerArm = character:FindFirstChild("LeftLowerArm")
	local rightLowerArm = character:FindFirstChild("RightLowerArm")

	if not lowerTorso or not upperTorso then
		warn("ProceduralAnimController: missing torso")
		return
	end

	-- Wrap upper body joints only (legs owned by Animate script)
	local rootJoint = wrapJoint(lowerTorso, "Root")
	local waist = wrapJoint(upperTorso, "Waist")
	local neck = wrapJointFallback(head, upperTorso, "Neck")
	local leftShoulder = wrapJointFallback(leftUpperArm, upperTorso, "LeftShoulder")
	local rightShoulder = wrapJointFallback(rightUpperArm, upperTorso, "RightShoulder")
	local leftElbow = wrapJointFallback(leftLowerArm, leftUpperArm, "LeftElbow")
	local rightElbow = wrapJointFallback(rightLowerArm, rightUpperArm, "RightElbow")

	-- NOTE: Animate script stays ENABLED — Roblox handles legs
	-- UseStrafingAnimations enabled on server handles strafe/backstep

	print("[DEBUG] ProceduralAnimController (Hybrid Mode)")
	print("[DEBUG] Animate: ENABLED | Legs: Roblox default + strafe")
	print(
		"[DEBUG] Root="
			.. (if rootJoint then "Y" else "N")
			.. " Waist="
			.. (if waist then "Y" else "N")
			.. " Neck="
			.. (if neck then "Y" else "N")
			.. " LShoulder="
			.. (if leftShoulder then "Y" else "N")
			.. " RShoulder="
			.. (if rightShoulder then "Y" else "N")
	)

	rig = {
		character = character,
		humanoid = humanoid,
		root = root :: BasePart,
		rootJoint = rootJoint,
		waist = waist,
		neck = neck,
		leftShoulder = leftShoulder,
		rightShoulder = rightShoulder,
		leftElbow = leftElbow,
		rightElbow = rightElbow,
	}

	zeroState()
	print("ProceduralAnimController: hybrid locomotion enabled")
end

-- ═══════════════════════════════════════════════════════════════════════════
-- MAIN UPDATE
-- ═══════════════════════════════════════════════════════════════════════════

local function updateFrame(dt: number)
	local r = rig
	if not r then
		return
	end
	if not r.character.Parent then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	-- ─── MOVEMENT ANALYSIS ─────────────────────────────────────────
	local moveDir = r.humanoid.MoveDirection
	local velocity = r.root.AssemblyLinearVelocity
	local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude

	-- Gunakan base speed statis agar speedRatio selalu merefleksikan kecepatan absolut (sprint = >1.0, jalan = 1.0)
	local BASE_SPEED = 8
	local speedRatio = planarSpeed / BASE_SPEED
	local moving = moveDir.Magnitude > 0.05 and planarSpeed > SPEED_DEAD_ZONE

	-- Cache moveDir so when player stops pressing WASD, the lean/sway fades out smoothly instead of snapping to 0
	if moveDir.Magnitude > 0.05 then
		lastMoveDir = moveDir
	end

	local look = camera.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.001 then
		return
	end
	flatLook = flatLook.Unit
	local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)

	-- Use lastMoveDir so direction remains valid as we decelerate
	local forwardDot = lastMoveDir:Dot(flatLook)
	local rightDot = lastMoveDir:Dot(flatRight)

	-- ─── STEP CYCLE ────────────────────────────────────────────────
	-- Frekuensi langkah dihitung dinamis dari speed (misal: ~1 putaran per detik pada Base Speed 8)
	-- Ini akan selaras sempurna dengan kecepatan sprint maupun decelerate
	local stepHz = math.clamp(speedRatio * 1.0, 0.5, 2.0)

	-- ALWAYS advance phase so the animation never freezes mid-stride!
	-- It will naturally settle into idle because bodyIntensity (bi) fades to 0 smoothly.
	phase = phase + dt * stepHz * math.pi * 2

	local sinL = math.sin(phase)
	local sinR = math.sin(phase + math.pi)
	local cosDouble = math.cos(phase * 2)

	-- Intensitas bobbing tubuh juga dipengaruhi seberapa cepat kita berlari
	local intensityTarget = if moving then math.clamp(speedRatio, 0.15, 1.3) else 0
	bodyIntensity = expSmooth(bodyIntensity, intensityTarget, BLEND_SPEED, dt)
	local bi = bodyIntensity

	-- Footstep Check
	local currentStepPhase = math.floor(phase / math.pi)
	if currentStepPhase > lastStepPhase then
		lastStepPhase = currentStepPhase
		if moving and bi > 0.1 then
			playFootstep(r.root)
		end
	end

	-- Mute default running sound to prevent overlapping with synced footsteps
	local defaultRunSound = r.root:FindFirstChild("Running")
	if defaultRunSound and defaultRunSound:IsA("Sound") and defaultRunSound.SoundId ~= "" then
		defaultRunSound.SoundId = ""
	end

	local dirRight = math.abs(rightDot)
	local isBackward = forwardDot < -0.2
	local dirForward = math.abs(forwardDot)
	local armScale = if dirRight > 0.5 then ARM_STRAFE_MULT else 1

	-- ─── HIP / ROOT (Blend down during forward walk to reduce conflict with default anim) ─
	local targetSwayScale = 1 - (dirForward * 0.7) -- Only use 30% of our sway when moving straight forward
	currentSwayScale = expSmooth(currentSwayScale, targetSwayScale, BLEND_SPEED, dt)

	local bob = -math.cos(phase * 2) * HIP_BOB * bi * currentSwayScale
	local tiltZ = sinL * HIP_SWAY_TILT * bi * currentSwayScale
	local hipYaw = sinL * HIP_SWAY_YAW * bi * currentSwayScale
	local shiftX = sinL * HIP_LATERAL * bi * currentSwayScale
	setJointOffset(r.rootJoint, CFrame.new(shiftX, bob, 0) * CFrame.Angles(0, hipYaw, tiltZ))

	local targetAim = if isAiming then 1 else 0
	aimWeight = expSmooth(aimWeight, targetAim, AIM_SMOOTH, dt)
	local invAim = 1 - aimWeight

	-- ─── WAIST ─────────────────────────────────────────────────────
	-- Calculate camera pitch for up/down aiming
	-- The LookVector Y comp ranges from -1 (looking straight down) to 1 (straight up)
	-- We clamp it slightly below 1 to avoid math.asin domain errors (NaN) which cause severe jitter
	local clampedY = math.clamp(look.Y, -0.99, 0.99)
	local cameraPitch = math.asin(clampedY)

	-- Only apply pitch if aiming
	local targetAimPitch = if isAiming then cameraPitch * 0.75 else 0

	-- Instead of local aimPitch resetting to 0 every frame, we use the global module variable
	-- or we blend it smoothly using aimWeight since it's already smoothed!
	local aimPitch = targetAimPitch * aimWeight

	-- Multiply the target leans by `bi` so they smoothly return to upright when stopping
	local targetLeanZ = -rightDot * WAIST_LEAN_STRAFE * bi
	local targetLeanX = (if isBackward then -dirForward * WAIST_LEAN_BACK else 0) * bi
	leanZ = expSmooth(leanZ, targetLeanZ, LEAN_SMOOTH, dt)
	leanX = expSmooth(leanX, targetLeanX, LEAN_SMOOTH, dt)

	local counterYaw = -sinL * WAIST_COUNTER_YAW * bi
	local breathX = 0
	if bi < 0.1 then
		breathX = math.sin(os.clock() * BREATH_HZ * math.pi * 2) * BREATH_AMOUNT
	end

	-- Apply movement lean, breath, and aiming pitch
	setJointOffset(r.waist, CFrame.Angles(leanX + breathX + aimPitch, counterYaw, leanZ))

	-- ─── NECK ──────────────────────────────────────────────────────
	local neckYaw = sinL * WAIST_COUNTER_YAW * NECK_COUNTER * bi
	local neckBob = cosDouble * NECK_BOB * bi
	-- We counter the aimPitch slightly so the head stays somewhat level
	setJointOffset(
		r.neck,
		CFrame.Angles(-leanX * NECK_COUNTER + neckBob - (aimPitch * 0.5), neckYaw, -leanZ * NECK_COUNTER)
	)

	-- ─── ARMS (additive over Animate's default anim) ───────────────
	-- invAim fades out the procedural arm swing so it doesn't fight the aiming animation
	local lSwing = sinR * ARM_SWING * bi * armScale * invAim
	local rSwing = sinL * ARM_SWING * bi * armScale * invAim

	local swingLShoulder = CFrame.Angles(lSwing, 0, sinR * ARM_SIDE * bi * invAim)
	local swingRShoulder = CFrame.Angles(rSwing, 0, -sinL * ARM_SIDE * bi * invAim)

	setJointOffset(r.leftShoulder, swingLShoulder)
	setJointOffset(r.rightShoulder, swingRShoulder)

	-- ─── ELBOWS ────────────────────────────────────────────────────
	setJointOffset(r.leftElbow, CFrame.new())
	setJointOffset(r.rightElbow, CFrame.new())

	-- ─── CANCEL DEFAULT ARM SWING ─────────────────────────────────
	-- Overwrite the Animate script's Transform completely so the arms stay steady when aiming
	if aimWeight > 0.001 then
		local zeroCF = CFrame.new()
		if r.leftShoulder then
			r.leftShoulder.motor.Transform = r.leftShoulder.motor.Transform:Lerp(zeroCF, aimWeight)
		end
		if r.rightShoulder then
			r.rightShoulder.motor.Transform = r.rightShoulder.motor.Transform:Lerp(zeroCF, aimWeight)
		end
		if r.leftElbow then
			r.leftElbow.motor.Transform = r.leftElbow.motor.Transform:Lerp(zeroCF, aimWeight)
		end
		if r.rightElbow then
			r.rightElbow.motor.Transform = r.rightElbow.motor.Transform:Lerp(zeroCF, aimWeight)
		end
	end

	-- ─── DEBUG ─────────────────────────────────────────────────────
	local now = os.clock()
	if now - lastDebugTime > DEBUG_INTERVAL then
		lastDebugTime = now
		print(
			string.format(
				"[DEBUG] moving=%s spd=%.1f bi=%.3f fwd=%.2f right=%.2f aim=%.2f",
				tostring(moving),
				planarSpeed,
				bi,
				forwardDot,
				rightDot,
				aimWeight
			)
		)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- PUBLIC API
-- ═══════════════════════════════════════════════════════════════════════════

function ProceduralAnimController.Start()
	print("ProceduralAnimController started (Hybrid: Roblox strafe + C0 overlay)")

	if player.Character then
		task.spawn(setupRig, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		setupRig(character)
	end)

	if heartbeatConn then
		heartbeatConn:Disconnect()
	end
	heartbeatConn = RunService.Heartbeat:Connect(updateFrame)
end

function ProceduralAnimController.Stop()
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	teardownRig()
end

function ProceduralAnimController.SetAiming(aiming: boolean)
	isAiming = aiming
	if aiming then
		print("ProceduralAnimController: Aiming ON")
	else
		print("ProceduralAnimController: Aiming OFF")
	end
end

return ProceduralAnimController
