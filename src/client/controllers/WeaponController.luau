local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local RuntimeStateController = require(script.Parent.RuntimeStateController)

local WeaponController = {}

local requestFireWeaponRemote: RemoteEvent
local requestReloadWeaponRemote: RemoteEvent
local weaponHitConfirmedRemote: RemoteEvent
local isStarted = false

local function canUseWeapon(): boolean
	local state = RuntimeStateController.GetState()
	return state.EquippedWeaponId ~= nil and state.IsDead ~= true
end

function WeaponController.Start()
	if isStarted then
		return
	end

	isStarted = true
	requestFireWeaponRemote = Remotes.GetRemoteEvent(RemoteNames.RequestFireWeapon)
	requestReloadWeaponRemote = Remotes.GetRemoteEvent(RemoteNames.RequestReloadWeapon)
	weaponHitConfirmedRemote = Remotes.GetRemoteEvent(RemoteNames.WeaponHitConfirmed)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if gameProcessedEvent or not canUseWeapon() then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local currentCamera = Workspace.CurrentCamera
			local lookVector = currentCamera and currentCamera.CFrame.LookVector or Vector3.new(0, 0, -1)
			requestFireWeaponRemote:FireServer(lookVector)
		elseif input.KeyCode == Enum.KeyCode.R then
			requestReloadWeaponRemote:FireServer()
		end
	end)

	weaponHitConfirmedRemote.OnClientEvent:Connect(function(hitPosition: Vector3)
		local currentCamera = Workspace.CurrentCamera
		if not currentCamera then
			return
		end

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
	end)
end

function WeaponController.Fire()
	if not canUseWeapon() then
		return
	end

	local currentCamera = Workspace.CurrentCamera
	local lookVector = currentCamera and currentCamera.CFrame.LookVector or Vector3.new(0, 0, -1)
	requestFireWeaponRemote:FireServer(lookVector)
end

function WeaponController.Reload()
	if not canUseWeapon() then
		return
	end

	requestReloadWeaponRemote:FireServer()
end

return WeaponController
