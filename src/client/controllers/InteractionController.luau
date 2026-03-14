local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Packages = ReplicatedStorage.Packages

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local Trove = require(Packages.trove)

local InteractionController = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local ACTION_NAME = "RequestWorldInteract"
local requestInteractRemote: RemoteEvent
local promptUpdatedRemote: RemoteEvent
local heartbeatConnection: RBXScriptConnection?
local currentTarget: Instance? = nil
local isStarted = false
local billboardGui: BillboardGui?
local billboardLabel: TextLabel?
local targetHighlight: Highlight?
local trove = Trove.new()

local function resolveAdornee(target: Instance?): Instance?
	if not target then
		return nil
	end

	if target:IsA("BasePart") or target:IsA("Attachment") then
		return target
	end

	if target:IsA("Model") then
		return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
	end

	return target:FindFirstAncestorWhichIsA("BasePart")
end

local function ensurePromptVisuals()
	if billboardGui and billboardLabel and targetHighlight then
		return
	end

	billboardGui = Instance.new("BillboardGui")
	billboardGui.Name = "InteractionBillboard"
	billboardGui.Size = UDim2.fromOffset(200, 48)
	billboardGui.StudsOffset = Vector3.new(0, 3.5, 0)
	billboardGui.AlwaysOnTop = true
	billboardGui.Enabled = false
	billboardGui.Parent = playerGui
	trove:Add(billboardGui)

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
	frame.BackgroundTransparency = 0.3
	frame.BorderSizePixel = 0
	frame.Parent = billboardGui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(220, 220, 220)
	stroke.Thickness = 1
	stroke.Transparency = 0.2
	stroke.Parent = frame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	billboardLabel = Instance.new("TextLabel")
	billboardLabel.BackgroundTransparency = 1
	billboardLabel.Size = UDim2.fromScale(1, 1)
	billboardLabel.TextColor3 = Color3.fromRGB(245, 245, 245)
	billboardLabel.TextStrokeTransparency = 0.65
	billboardLabel.Font = Enum.Font.Bodoni
	billboardLabel.TextScaled = true
	billboardLabel.TextWrapped = true
	billboardLabel.Parent = frame

	targetHighlight = Instance.new("Highlight")
	targetHighlight.Name = "InteractionHighlight"
	targetHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
	targetHighlight.FillColor = Color3.fromRGB(170, 30, 30)
	targetHighlight.FillTransparency = 0.8
	targetHighlight.OutlineColor = Color3.fromRGB(255, 240, 220)
	targetHighlight.OutlineTransparency = 0.15
	targetHighlight.Enabled = false
	targetHighlight.Parent = playerGui
	trove:Add(targetHighlight)
end

local function hidePromptVisuals()
	if billboardGui then
		billboardGui.Enabled = false
		billboardGui.Adornee = nil
	end

	if targetHighlight then
		targetHighlight.Enabled = false
		targetHighlight.Adornee = nil
	end
end

local function showPromptVisuals(target: Instance)
	ensurePromptVisuals()

	local adornee = resolveAdornee(target)
	if not adornee or not billboardGui or not billboardLabel or not targetHighlight then
		hidePromptVisuals()
		return
	end

	local promptText = target:GetAttribute("PromptText")
	billboardLabel.Text = typeof(promptText) == "string" and `[E] {string.upper(promptText)}` or "[E] INTERACT"
	billboardGui.Adornee = adornee
	billboardGui.Enabled = true

	targetHighlight.Adornee = target
	targetHighlight.Enabled = true
end

local function buildPromptPayload(target: Instance?)
	if not target then
		return nil
	end

	local promptText = target:GetAttribute("PromptText")
	local interactionId = target:GetAttribute("InteractionId")
	if typeof(promptText) ~= "string" or typeof(interactionId) ~= "string" then
		return nil
	end

	return {
		Text = promptText,
		TargetId = interactionId,
	}
end

local function findInteractableTarget(hit: Instance?): Instance?
	local current = hit
	while current do
		local promptText = current:GetAttribute("PromptText")
		local interactionId = current:GetAttribute("InteractionId")
		if typeof(promptText) == "string" and typeof(interactionId) == "string" then
			return current
		end
		current = current.Parent
	end

	return nil
end

local function updatePromptTarget(nextTarget: Instance?)
	if currentTarget == nextTarget then
		return
	end

	currentTarget = nextTarget
	if currentTarget then
		showPromptVisuals(currentTarget)
	else
		hidePromptVisuals()
	end
	promptUpdatedRemote:FireServer(buildPromptPayload(currentTarget))
end

local function sampleTarget()
	local camera = Workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then
		updatePromptTarget(nil)
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local origin = camera.CFrame.Position
	local direction = camera.CFrame.LookVector * 12
	local result = Workspace:Raycast(origin, direction, params)

	if not result then
		updatePromptTarget(nil)
		return
	end

	updatePromptTarget(findInteractableTarget(result.Instance))
end

local function onInteractAction(_actionName, inputState, _inputObject)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end

	if currentTarget then
		requestInteractRemote:FireServer(currentTarget)
		return Enum.ContextActionResult.Sink
	end

	return Enum.ContextActionResult.Pass
end

function InteractionController.TryInteract()
	if currentTarget then
		requestInteractRemote:FireServer(currentTarget)
	end
end

function InteractionController.Start()
	if isStarted then
		return
	end

	isStarted = true
	requestInteractRemote = Remotes.GetRemoteEvent(RemoteNames.RequestInteract)
	promptUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.InteractionPromptUpdated)
	ensurePromptVisuals()

	ContextActionService:BindAction(ACTION_NAME, onInteractAction, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	trove:Add(function()
		ContextActionService:UnbindAction(ACTION_NAME)
	end)
	heartbeatConnection = trove:Connect(RunService.Heartbeat, sampleTarget)
end

function InteractionController.Destroy()
	trove:Destroy()
end

return InteractionController
