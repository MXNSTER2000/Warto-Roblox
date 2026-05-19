local RagdollUtils = {}

local function createLimb(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = true
	part.Anchored = true
	part.Parent = model
	return part
end

local function weldParts(part0: BasePart, part1: BasePart, name: string, c0: CFrame, c1: CFrame)
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = part0
	motor.Part1 = part1
	motor.C0 = c0
	motor.C1 = c1
	motor.Parent = part0
	return motor
end

function RagdollUtils.CreateSimpleRig(parent: Instance, config)
	local model = Instance.new("Model")
	model.Name = config.Name

	local primaryColor = config.PrimaryColor or Color3.fromRGB(90, 90, 90)
	local accentColor = config.AccentColor or Color3.fromRGB(130, 120, 110)
	local position = config.Position

	local root = createLimb(model, "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(position), primaryColor)
	root.Transparency = 1
	root.CanCollide = false

	local torso = createLimb(model, "Torso", Vector3.new(2.5, 3, 1.4), CFrame.new(position + Vector3.new(0, 1.5, 0)), primaryColor)
	local head = createLimb(model, "Head", Vector3.new(1.8, 1.8, 1.8), CFrame.new(position + Vector3.new(0, 4.1, 0)), accentColor)
	local leftArm = createLimb(model, "LeftArm", Vector3.new(1, 3, 1), CFrame.new(position + Vector3.new(-1.9, 1.6, 0)), primaryColor)
	local rightArm = createLimb(model, "RightArm", Vector3.new(1, 3, 1), CFrame.new(position + Vector3.new(1.9, 1.6, 0)), primaryColor)
	local leftLeg = createLimb(model, "LeftLeg", Vector3.new(1, 3, 1), CFrame.new(position + Vector3.new(-0.7, -1.4, 0)), primaryColor)
	local rightLeg = createLimb(model, "RightLeg", Vector3.new(1, 3, 1), CFrame.new(position + Vector3.new(0.7, -1.4, 0)), primaryColor)

	weldParts(root, torso, "RootJoint", CFrame.new(0, 1.5, 0), CFrame.new())
	weldParts(torso, head, "Neck", CFrame.new(0, 1.8, 0), CFrame.new(0, -0.95, 0))
	weldParts(torso, leftArm, "LeftShoulder", CFrame.new(-1.75, 0.8, 0), CFrame.new(0, 1.2, 0))
	weldParts(torso, rightArm, "RightShoulder", CFrame.new(1.75, 0.8, 0), CFrame.new(0, 1.2, 0))
	weldParts(torso, leftLeg, "LeftHip", CFrame.new(-0.7, -1.8, 0), CFrame.new(0, 1.2, 0))
	weldParts(torso, rightLeg, "RightHip", CFrame.new(0.7, -1.8, 0), CFrame.new(0, 1.2, 0))

	model.PrimaryPart = root
	model.Parent = parent
	return model
end

function RagdollUtils.RagdollModel(model: Model, impulseDirection: Vector3?)
	if model:GetAttribute("IsRagdolled") == true then
		return
	end

	model:SetAttribute("IsRagdolled", true)

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("Motor6D") then
			local attachment0 = Instance.new("Attachment")
			attachment0.Name = descendant.Name .. "_A0"
			attachment0.CFrame = descendant.C0
			attachment0.Parent = descendant.Part0

			local attachment1 = Instance.new("Attachment")
			attachment1.Name = descendant.Name .. "_A1"
			attachment1.CFrame = descendant.C1
			attachment1.Parent = descendant.Part1

			local socket = Instance.new("BallSocketConstraint")
			socket.Name = descendant.Name .. "_Socket"
			socket.Attachment0 = attachment0
			socket.Attachment1 = attachment1
			socket.LimitsEnabled = true
			socket.TwistLimitsEnabled = false
			socket.UpperAngle = 35
			socket.Parent = descendant.Parent

			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = descendant.Name ~= "HumanoidRootPart"
		end
	end

	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.CanCollide = false
		root.AssemblyLinearVelocity = impulseDirection or Vector3.new(0, 12, -6)
	end
end

return RagdollUtils
