local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local WeaponController = require(script.Parent.WeaponController)
local ViewmodelController = require(script.Parent.ViewmodelController)

local WeaponFeedbackController = {}

local isStarted = false

local function createMuzzleFlash(origin: Vector3, direction: Vector3)
	local flash = Instance.new("Part")
	flash.Name = "WeaponMuzzleFlash"
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(0.35, 0.35, 0.35)
	flash.Anchored = true
	flash.CanCollide = false
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 225, 160)
	flash.Position = origin + (direction.Unit * 2)
	flash.Parent = Workspace

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 140)
	light.Brightness = 2.5
	light.Range = 8
	light.Parent = flash

	task.delay(0.05, function()
		if flash.Parent then
			flash:Destroy()
		end
	end)
end

local function createHitMarker(hitPosition: Vector3)
	local marker = Instance.new("Part")
	marker.Name = "WeaponHitMarker"
	marker.Shape = Enum.PartType.Ball
	marker.Size = Vector3.new(0.45, 0.45, 0.45)
	marker.Anchored = true
	marker.CanCollide = false
	marker.Material = Enum.Material.Neon
	marker.Color = Color3.fromRGB(255, 220, 140)
	marker.Position = hitPosition
	marker.Parent = Workspace
	task.delay(0.08, function()
		if marker.Parent then
			marker:Destroy()
		end
	end)
end

function WeaponFeedbackController.PlayFireFeedback(origin: Vector3?, direction: Vector3?)
	ViewmodelController.PlayWeaponKick()
	local muzzleOrigin, muzzleDirection = ViewmodelController.GetMuzzleTransform()
	local resolvedOrigin = if typeof(muzzleOrigin) == "Vector3" then muzzleOrigin else origin
	local resolvedDirection = if typeof(muzzleDirection) == "Vector3" and muzzleDirection.Magnitude > 0
		then muzzleDirection
		else direction

	if typeof(resolvedOrigin) == "Vector3" and typeof(resolvedDirection) == "Vector3" and resolvedDirection.Magnitude > 0 then
		createMuzzleFlash(resolvedOrigin, resolvedDirection)
	end
end

function WeaponFeedbackController.PlayReloadFeedback()
	ViewmodelController.PlayReloadDip()
end

function WeaponFeedbackController.Start()
	if isStarted then
		return
	end

	isStarted = true

	WeaponController.SubscribeLocalEvents(function(event)
		if event.Type == "FireRequested" then
			WeaponFeedbackController.PlayFireFeedback(event.Origin, event.Direction)
		elseif event.Type == "ReloadRequested" then
			WeaponFeedbackController.PlayReloadFeedback()
		end
	end)

	Remotes.GetRemoteEvent(RemoteNames.WeaponHitConfirmed).OnClientEvent:Connect(function(hitPosition: Vector3)
		createHitMarker(hitPosition)
	end)
end

return WeaponFeedbackController
