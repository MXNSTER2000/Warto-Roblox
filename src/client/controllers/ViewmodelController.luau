local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local Packages = ReplicatedStorage.Packages

local CameraModeController = require(script.Parent.CameraModeController)
local WeaponAnimationConfig = require(ReplicatedStorage.Shared.utils.WeaponAnimationConfig)
local Trove = require(Packages.trove)
local Ripple = require(Packages.ripple)

local ViewmodelController = {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local viewmodel = nil
local animator = nil
local loadedAnimations = {}
local currentAnim = nil
local currentAuthoredAction = nil
local lastAuthoredActionAt = 0
local isAiming = false
local aimWeight = 0 -- 0 = Hip, 1 = Aim
local weaponKick = 0
local reloadDip = 0
local firePose = 0
local supportPose = 0
local trove = Trove.new()
local fireMotion = Ripple.createMotion(0, { start = true })
local reloadMotion = Ripple.createMotion(0, { start = true })

-- Configuration
local ASSETS_FOLDER = ReplicatedStorage:FindFirstChild("Assets") or ReplicatedStorage
local VIEWMODEL_TEMPLATE = ASSETS_FOLDER:FindFirstChild("Viewmodel")

-- Offsets
local OFFSET_HIP_RIGHT = CFrame.new(1.2, -1.5, -0.5) * CFrame.Angles(math.rad(15), math.rad(5), 0)
local OFFSET_HIP_LEFT = CFrame.new(-1.2, -1.5, -0.5) * CFrame.Angles(math.rad(15), math.rad(-5), 0)

-- "Center" the right arm for aiming (Placeholder block style)
local OFFSET_AIM_RIGHT = CFrame.new(0, -1.35, -1) * CFrame.Angles(math.rad(5), math.rad(0), 0)
local OFFSET_AIM_LEFT = CFrame.new(-1, -1.8, -0.5) * CFrame.Angles(math.rad(45), math.rad(25), 0) -- Support hand lower

local BOB_SPEED = 6
local BOB_INTENSITY = 0.05

local function playAnimation(animName)
	if not animator or not loadedAnimations[animName] then
		return
	end
	if currentAnim == animName then
		return
	end

	for name, track in pairs(loadedAnimations) do
		if name ~= animName and track.IsPlaying then
			track:Stop(0.2)
		end
	end

	loadedAnimations[animName]:Play(0.2)
	currentAnim = animName
end

local function setupRiggedViewmodel(character)
	if viewmodel then
		viewmodel:Destroy()
	end
	table.clear(loadedAnimations)
	currentAnim = nil
	currentAuthoredAction = nil
	lastAuthoredActionAt = 0

	if not VIEWMODEL_TEMPLATE then
		warn("Viewmodel asset not found in ReplicatedStorage.Assets! Using fallback.")
		return false
	end

	viewmodel = VIEWMODEL_TEMPLATE:Clone()
	viewmodel.Name = "Viewmodel"
	viewmodel.Parent = camera

	local hum = viewmodel:FindFirstChild("Humanoid") or viewmodel:FindFirstChild("AnimationController")
	if hum then
		animator = hum:FindFirstChild("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = hum
		end
		for _, child in ipairs(viewmodel:GetChildren()) do
			if child:IsA("Animation") then
				loadedAnimations[child.Name] = animator:LoadAnimation(child)
			end
		end
	end

	local shirt = character:FindFirstChildOfClass("Shirt")
	if shirt then
		local vmShirt = viewmodel:FindFirstChildOfClass("Shirt")
		if not vmShirt then
			vmShirt = Instance.new("Shirt")
			vmShirt.Parent = viewmodel
		end
		vmShirt.ShirtTemplate = shirt.ShirtTemplate
	end

	return true
end

-- Procedural Fallback (Simple Blocks)
local function setupProceduralViewmodel(_character)
	if viewmodel then
		viewmodel:Destroy()
	end
	table.clear(loadedAnimations)
	currentAnim = nil
	currentAuthoredAction = nil
	lastAuthoredActionAt = 0

	viewmodel = Instance.new("Model")
	viewmodel.Name = "Viewmodel"

	local function createArm(name, color)
		local arm = Instance.new("Part")
		arm.Name = name
		arm.Size = Vector3.new(1, 2, 1)
		arm.Color = color
		arm.Material = Enum.Material.SmoothPlastic
		arm.CanCollide = false
		arm.CastShadow = false
		arm.Anchored = true
		arm.Parent = viewmodel
		return arm
	end

	createArm("LeftArm", Color3.fromRGB(0, 100, 255))
	createArm("RightArm", Color3.fromRGB(255, 100, 0))

	viewmodel:SetAttribute("IsProcedural", true)
	viewmodel.Parent = camera
	return true
end

function ViewmodelController.SetAiming(enabled)
	isAiming = enabled
	CameraModeController.SetAiming(enabled)
end

function ViewmodelController.PlayWeaponKick()
	fireMotion:set(1)
	fireMotion:spring(0, {
		tension = 260,
		friction = 22,
	})
end

function ViewmodelController.PlayReloadDip()
	reloadMotion:set(1)
	reloadMotion:spring(0, {
		tension = 140,
		friction = 18,
	})
end

function ViewmodelController.PlayWeaponAction(weaponId: string?, actionName: string)
	local availableTracks = {}
	for trackName in pairs(loadedAnimations) do
		availableTracks[trackName] = true
	end

	local resolvedAction = WeaponAnimationConfig.resolveAction(weaponId, actionName, availableTracks)
	if not resolvedAction.TrackName then
		return {
			PlayedAuthored = false,
			UsedProceduralFallback = true,
		}
	end

	local track = loadedAnimations[resolvedAction.TrackName]
	if not track then
		return {
			PlayedAuthored = false,
			UsedProceduralFallback = true,
		}
	end

	local now = os.clock()
	if actionName == "Fire" and currentAuthoredAction == actionName and now - lastAuthoredActionAt < 0.08 then
		return {
			PlayedAuthored = true,
			UsedProceduralFallback = false,
		}
	end

	track:Play(0.05, 1, 1)
	currentAuthoredAction = actionName
	lastAuthoredActionAt = now

	return {
		PlayedAuthored = true,
		UsedProceduralFallback = false,
	}
end

function ViewmodelController.GetMuzzleTransform()
	if not camera then
		return nil, nil
	end

	if viewmodel then
		local muzzlePart = viewmodel:FindFirstChild("Muzzle")
		if muzzlePart and muzzlePart:IsA("BasePart") then
			return muzzlePart.Position, muzzlePart.CFrame.LookVector
		end

		local rightHand = viewmodel:FindFirstChild("RightHand")
		if rightHand and rightHand:IsA("BasePart") then
			local muzzleOffset = rightHand.CFrame * CFrame.new(0, 0, -1.1)
			return muzzleOffset.Position, muzzleOffset.LookVector
		end

		local rightArm = viewmodel:FindFirstChild("RightArm")
		if rightArm and rightArm:IsA("BasePart") then
			local muzzleOffset = rightArm.CFrame * CFrame.new(0, 0, -1.1)
			return muzzleOffset.Position, muzzleOffset.LookVector
		end
	end

	local fallback = camera.CFrame * CFrame.new(0.5, -0.35, -1.2)
	return fallback.Position, fallback.LookVector
end

function ViewmodelController.Start()
	VIEWMODEL_TEMPLATE = ReplicatedStorage:WaitForChild("Assets", 2)
		and ReplicatedStorage.Assets:FindFirstChild("Viewmodel")

	local function onCharacterAdded(char)
		if not setupRiggedViewmodel(char) then
			setupProceduralViewmodel(char)
		end
	end

	if player.Character then
		onCharacterAdded(player.Character)
	end
	trove:Connect(player.CharacterAdded, onCharacterAdded)
	trove:Add(fireMotion, "destroy")
	trove:Add(reloadMotion, "destroy")
	trove:Add(fireMotion:onStep(function(value)
		weaponKick = value
		firePose = value
		supportPose = math.min(value * 0.75, 1)
	end))
	trove:Add(reloadMotion:onStep(function(value)
		reloadDip = value
	end))

	-- Input Binding
	ContextActionService:BindAction("Aim", function(_actionName, inputState)
		if inputState == Enum.UserInputState.Begin then
			ViewmodelController.SetAiming(true)
		elseif inputState == Enum.UserInputState.End then
			ViewmodelController.SetAiming(false)
		end
	end, false, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2)
	trove:Add(function()
		ContextActionService:UnbindAction("Aim")
	end)

	trove:Connect(RunService.RenderStepped, function(dt)
		local isFirstPerson = (player.CameraMode == Enum.CameraMode.LockFirstPerson)

		if not viewmodel then
			return
		end

		if not isFirstPerson then
			viewmodel.Parent = nil
			return
		elseif viewmodel.Parent ~= camera then
			viewmodel.Parent = camera
		end

		local velocity = player.Character and player.Character.PrimaryPart and player.Character.PrimaryPart.Velocity
			or Vector3.zero
		local speed = velocity.Magnitude
		local isMoving = speed > 0.5
		local time = tick()

		-- Lerp Aim Weight
		local targetWeight = isAiming and 1 or 0
		aimWeight = aimWeight + (targetWeight - aimWeight) * math.min(dt * 15, 1) -- Faster lerp for aim

		if not viewmodel:GetAttribute("IsProcedural") then
			if viewmodel.PrimaryPart then
				viewmodel.PrimaryPart.CFrame = camera.CFrame
			end
			-- For rigged viewmodels, you'd ideally play an "Aim" animation here
			-- or blend an "Aim" pose.
			if isMoving then
				playAnimation("Walk")
			else
				playAnimation("Idle")
			end
			return
		end

		-- Procedural Block Logic
		local leftArm = viewmodel:FindFirstChild("LeftArm")
		local rightArm = viewmodel:FindFirstChild("RightArm")

		-- Reduce bobbing when aiming
		local currentBobIntensity = BOB_INTENSITY * (1 - aimWeight * 0.9)

		local bobY = math.sin(time * (isMoving and BOB_SPEED or 1))
			* (isMoving and currentBobIntensity or currentBobIntensity * 0.2)
		local bobX = math.cos(time * (isMoving and BOB_SPEED / 2 or 0.5)) * (isMoving and currentBobIntensity or 0)
		local bobCFrame = CFrame.new(bobX, bobY - (reloadDip * 0.12), -weaponKick * 0.18)
		local rightFireCFrame = CFrame.new(0.06 * firePose, 0, -0.26 * firePose)
			* CFrame.Angles(math.rad(-18 * firePose), math.rad(8 * firePose), math.rad(10 * firePose))
		local leftSupportCFrame = CFrame.new(-0.03 * supportPose, -0.04 * supportPose, -0.1 * supportPose)
			* CFrame.Angles(math.rad(-8 * supportPose), math.rad(-6 * supportPose), math.rad(-12 * supportPose))

		-- Interpolate Offsets
		local currentLeft = OFFSET_HIP_LEFT:Lerp(OFFSET_AIM_LEFT, aimWeight)
		local currentRight = OFFSET_HIP_RIGHT:Lerp(OFFSET_AIM_RIGHT, aimWeight)

		if leftArm then
			leftArm.CFrame = camera.CFrame * currentLeft * bobCFrame * leftSupportCFrame
		end
		if rightArm then
			rightArm.CFrame = camera.CFrame * currentRight * bobCFrame * rightFireCFrame
		end
	end)
end

function ViewmodelController.Destroy()
	trove:Destroy()
end

return ViewmodelController
