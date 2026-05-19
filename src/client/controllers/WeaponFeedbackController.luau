local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local ViewmodelController = require(script.Parent.ViewmodelController)
local WeaponSignals = require(script.Parent.Parent.utils.Signals.WeaponSignals)
local Trove = require(Packages.trove)
local Ripple = require(Packages.ripple)

local WeaponFeedbackController = {}

local isStarted = false
local trove = Trove.new()

local function createTransientEffect(part: BasePart, updateVisual: (number) -> ())
	local effectTrove = Trove.new()
	local motion = Ripple.createMotion(1, {
		start = true,
	})

	effectTrove:Add(part)
	effectTrove:Add(motion, "destroy")
	effectTrove:Add(motion:onStep(function(value)
		updateVisual(value)
	end))
	effectTrove:Add(motion:onComplete(function(value)
		if value <= 0.05 then
			effectTrove:Destroy()
		end
	end))
	effectTrove:Add(function()
		if part.Parent then
			part:Destroy()
		end
	end)

	task.defer(function()
		motion:spring(0, {
			tension = 340,
			friction = 30,
		})
	end)
end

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

	createTransientEffect(flash, function(value)
		local scale = 0.16 + (0.22 * value)
		flash.Size = Vector3.new(scale, scale, scale)
		flash.Transparency = 1 - (value * 0.9)
		light.Brightness = 0.6 + (value * 2.4)
		light.Range = 1.5 + (value * 6.5)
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

	createTransientEffect(marker, function(value)
		local scale = 0.16 + (0.28 * value)
		marker.Size = Vector3.new(scale, scale, scale)
		marker.Transparency = 1 - (value * 0.92)
	end)
end

function WeaponFeedbackController.PlayFireFeedback(event)
	local _actionResult = ViewmodelController.PlayWeaponAction(event.WeaponId, event.ActionName or "Fire")
	ViewmodelController.PlayWeaponKick()
	local muzzleOrigin, muzzleDirection = ViewmodelController.GetMuzzleTransform()
	local resolvedOrigin = if typeof(muzzleOrigin) == "Vector3" then muzzleOrigin else event.Origin
	local resolvedDirection = if typeof(muzzleDirection) == "Vector3" and muzzleDirection.Magnitude > 0
		then muzzleDirection
		else event.Direction

	if typeof(resolvedOrigin) == "Vector3" and typeof(resolvedDirection) == "Vector3" and resolvedDirection.Magnitude > 0 then
		createMuzzleFlash(resolvedOrigin, resolvedDirection)
	end
end

function WeaponFeedbackController.PlayReloadFeedback(event)
	local _actionResult = ViewmodelController.PlayWeaponAction(event and event.WeaponId, event and event.ActionName or "Reload")
	ViewmodelController.PlayReloadDip()
end

function WeaponFeedbackController.Start()
	if isStarted then
		return
	end

	isStarted = true

	trove:Connect(WeaponSignals.FireRequested, function(event)
		WeaponFeedbackController.PlayFireFeedback(event)
	end)

	trove:Connect(WeaponSignals.ReloadRequested, function(event)
		WeaponFeedbackController.PlayReloadFeedback(event)
	end)

	trove:Connect(Remotes.GetRemoteEvent(RemoteNames.WeaponHitConfirmed).OnClientEvent, function(hitPosition: Vector3)
		createHitMarker(hitPosition)
	end)
end

function WeaponFeedbackController.Destroy()
	trove:Destroy()
end

return WeaponFeedbackController
