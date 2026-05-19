local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local RuntimeStateController = require(script.Parent.RuntimeStateController)
local WeaponSignals = require(script.Parent.Parent.utils.Signals.WeaponSignals)

local WeaponController = {}

local requestFireWeaponRemote: RemoteEvent
local requestReloadWeaponRemote: RemoteEvent
local isStarted = false
local lastDryFireAt = 0

local function canUseWeapon(): boolean
	local state = RuntimeStateController.GetState()
	return state.EquippedWeaponId ~= nil and state.IsDead ~= true
end

local function canPlayLocalFireFeedback(): boolean
	local state = RuntimeStateController.GetState()
	return state.EquippedWeaponId ~= nil and state.IsReloading ~= true and state.AmmoInMagazine > 0
end

local function getEquippedWeaponId(): string?
	local state = RuntimeStateController.GetState()
	return state.EquippedWeaponId
end

function WeaponController.Start()
	if isStarted then
		return
	end

	isStarted = true
	requestFireWeaponRemote = Remotes.GetRemoteEvent(RemoteNames.RequestFireWeapon)
	requestReloadWeaponRemote = Remotes.GetRemoteEvent(RemoteNames.RequestReloadWeapon)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if gameProcessedEvent or not canUseWeapon() then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			WeaponController.Fire()
		elseif input.KeyCode == Enum.KeyCode.R then
			WeaponController.Reload()
		end
	end)
end

function WeaponController.Fire()
	if not canUseWeapon() then
		return
	end

	local state = RuntimeStateController.GetState()
	if state.AmmoInMagazine <= 0 then
		local now = os.clock()
		if now - lastDryFireAt < 0.25 then
			return
		end
		lastDryFireAt = now
	end

	local currentCamera = Workspace.CurrentCamera
	local origin = currentCamera and currentCamera.CFrame.Position or Vector3.zero
	local lookVector = currentCamera and currentCamera.CFrame.LookVector or Vector3.new(0, 0, -1)
	local weaponId = getEquippedWeaponId()
	requestFireWeaponRemote:FireServer(origin, lookVector)

	if canPlayLocalFireFeedback() then
		local event = {
			WeaponId = weaponId,
			ActionName = "Fire",
			Origin = origin,
			Direction = lookVector,
		}
		WeaponSignals.FireRequested:Fire(event)
		WeaponSignals.WeaponActionRequested:Fire(event)
	end
end

function WeaponController.Reload()
	if not canUseWeapon() then
		return
	end

	requestReloadWeaponRemote:FireServer()
	local event = {
		WeaponId = getEquippedWeaponId(),
		ActionName = "Reload",
	}
	WeaponSignals.ReloadRequested:Fire(event)
	WeaponSignals.WeaponActionRequested:Fire(event)
end

return WeaponController
