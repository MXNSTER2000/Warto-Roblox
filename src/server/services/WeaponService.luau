local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WeaponIds = require(ReplicatedStorage.Shared.constants.WeaponIds)
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local WeaponTypes = require(ReplicatedStorage.Shared.types.WeaponTypes)
local WeaponRules = require(ReplicatedStorage.Shared.utils.WeaponRules)

local WeaponService = {}

local services
local requestFireWeaponRemote: RemoteEvent
local requestReloadWeaponRemote: RemoteEvent
local weaponHitConfirmedRemote: RemoteEvent
local toastRemote: RemoteEvent

local playerWeaponStates: { [Player]: any } = {}

local function getWeaponState(player: Player)
	return playerWeaponStates[player]
end

local function pushState(player: Player)
	local playerStateService = services and services.PlayerStateService
	local state = getWeaponState(player)
	if not playerStateService or not state then
		return
	end

	playerStateService.SetWeaponState(
		player,
		state.EquippedWeaponId,
		state.AmmoInMagazine,
		state.ReserveAmmo,
		state.IsReloading
	)
end

local function resolveShotOrigin(player: Player, requestedOrigin: Vector3?): Vector3?
	local character = player.Character
	if not character then
		return nil
	end

	local head = character:FindFirstChild("Head")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local referencePart = if head and head:IsA("BasePart") then head else rootPart
	if not referencePart or not referencePart:IsA("BasePart") then
		return nil
	end

	if typeof(requestedOrigin) == "Vector3" and (requestedOrigin - referencePart.Position).Magnitude <= 8 then
		return requestedOrigin
	end

	return referencePart.Position + Vector3.new(0, 0.25, 0)
end

local function raycastFromOrigin(player: Player, origin: Vector3, direction: Vector3, range: number)
	local character = player.Character

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	return Workspace:Raycast(origin, direction.Unit * range, params)
end

local function applyHit(player: Player, result: RaycastResult?, weaponDefinition)
	if not result then
		return
	end

	local instance = result.Instance
	if not instance then
		return
	end

	local model = instance:FindFirstAncestorOfClass("Model")
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if humanoid and model ~= player.Character then
		local threatResult = services
			and services.ThreatService
			and services.ThreatService.ApplyDamage
			and services.ThreatService.ApplyDamage(model, weaponDefinition.Damage)
		if threatResult then
			weaponHitConfirmedRemote:FireClient(player, threatResult.Position or result.Position)
			return
		end

		humanoid:TakeDamage(weaponDefinition.Damage)
		weaponHitConfirmedRemote:FireClient(player, result.Position)
		return
	end

	local threatResult = services
		and services.ThreatService
		and services.ThreatService.ApplyDamage
		and services.ThreatService.ApplyDamage(instance, weaponDefinition.Damage)
	if threatResult then
		weaponHitConfirmedRemote:FireClient(player, threatResult.Position or result.Position)
		return
	end

	local proceduralTargetService = services and services.ProceduralTargetService
	local targetPart = proceduralTargetService and proceduralTargetService.IsRegisteredTarget(instance)
	if targetPart then
		local hitResult = proceduralTargetService.ApplyDamage(targetPart, weaponDefinition.Damage)
		if hitResult then
			weaponHitConfirmedRemote:FireClient(player, hitResult.Position or result.Position)
		end
	end
end

function WeaponService.Init(context)
	services = context
	requestFireWeaponRemote = Remotes.GetRemoteEvent(RemoteNames.RequestFireWeapon)
	requestReloadWeaponRemote = Remotes.GetRemoteEvent(RemoteNames.RequestReloadWeapon)
	weaponHitConfirmedRemote = Remotes.GetRemoteEvent(RemoteNames.WeaponHitConfirmed)
	toastRemote = Remotes.GetRemoteEvent(RemoteNames.ToastPushed)

	Players.PlayerRemoving:Connect(function(player: Player)
		playerWeaponStates[player] = nil
	end)

	requestFireWeaponRemote.OnServerEvent:Connect(function(player: Player, origin: Vector3?, lookVector: Vector3?)
		WeaponService.Fire(player, origin, lookVector)
	end)

	requestReloadWeaponRemote.OnServerEvent:Connect(function(player: Player)
		WeaponService.Reload(player)
	end)
end

function WeaponService.InitializePlayerWeaponState(player: Player)
	local definition = WeaponTypes.getDefinition(WeaponIds.HANDGUN)
	if not definition then
		return
	end

	playerWeaponStates[player] = {
		EquippedWeaponId = WeaponIds.HANDGUN,
		AmmoInMagazine = definition.MagazineSize,
		ReserveAmmo = definition.MagazineSize,
		IsReloading = false,
		LastFiredAt = 0,
	}

	pushState(player)
end

function WeaponService.AddReserveAmmo(player: Player, amount: number)
	local state = getWeaponState(player)
	if not state then
		return false
	end

	state.ReserveAmmo += amount
	pushState(player)
	return true
end

function WeaponService.SerializePlayerState(player: Player)
	local state = getWeaponState(player)
	if not state then
		return nil
	end

	return {
		EquippedWeaponId = state.EquippedWeaponId,
		AmmoInMagazine = state.AmmoInMagazine,
		ReserveAmmo = state.ReserveAmmo,
		IsReloading = false,
	}
end

function WeaponService.LoadPlayerState(player: Player, savedWeaponState)
	if type(savedWeaponState) ~= "table" then
		return false
	end

	local currentState = getWeaponState(player) or {}
	playerWeaponStates[player] = {
		EquippedWeaponId = savedWeaponState.EquippedWeaponId,
		AmmoInMagazine = savedWeaponState.AmmoInMagazine or 0,
		ReserveAmmo = savedWeaponState.ReserveAmmo or 0,
		IsReloading = false,
		LastFiredAt = currentState.LastFiredAt or 0,
	}
	pushState(player)
	return true
end

function WeaponService.Fire(player: Player, origin: Vector3?, lookVector: Vector3?)
	local state = getWeaponState(player)
	if not state then
		toastRemote:FireClient(player, {
			Message = "No weapon equipped",
			Variant = "warning",
		})
		return false
	end

	if state.IsReloading then
		return false
	end

	local definition = WeaponTypes.getDefinition(state.EquippedWeaponId)
	if not definition then
		toastRemote:FireClient(player, {
			Message = "No weapon equipped",
			Variant = "warning",
		})
		return false
	end

	local now = os.clock()
	if not WeaponRules.CanFire(state, definition, now) then
		if state.AmmoInMagazine <= 0 then
			toastRemote:FireClient(player, {
				Message = "Empty magazine",
				Variant = "warning",
			})
		end
		return false
	end

	local direction = lookVector
	if typeof(direction) ~= "Vector3" or direction.Magnitude <= 0 then
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		direction = rootPart and rootPart.CFrame.LookVector or Vector3.new(0, 0, -1)
	end

	local shotOrigin = resolveShotOrigin(player, origin)
	if not shotOrigin then
		return false
	end

	local nextState = WeaponRules.ApplyFire(state, now)
	playerWeaponStates[player] = nextState
	pushState(player)

	local result = raycastFromOrigin(player, shotOrigin, direction, definition.Range)
	applyHit(player, result, definition)
	return true
end

function WeaponService.Reload(player: Player)
	local state = getWeaponState(player)
	if not state then
		toastRemote:FireClient(player, {
			Message = "No weapon equipped",
			Variant = "warning",
		})
		return false
	end

	if state.IsReloading then
		return false
	end

	local definition = WeaponTypes.getDefinition(state.EquippedWeaponId)
	if not definition then
		toastRemote:FireClient(player, {
			Message = "No weapon equipped",
			Variant = "warning",
		})
		return false
	end

	if state.AmmoInMagazine >= definition.MagazineSize then
		toastRemote:FireClient(player, {
			Message = "Magazine full",
			Variant = "info",
		})
		return false
	end

	if not WeaponRules.CanReload(state, definition) then
		toastRemote:FireClient(player, {
			Message = "No reserve ammo",
			Variant = "warning",
		})
		return false
	end

	state.IsReloading = true
	pushState(player)
	toastRemote:FireClient(player, {
		Message = "Reloading...",
		Variant = "info",
	})

	task.delay(definition.ReloadDuration, function()
		local latestState = getWeaponState(player)
		if not latestState then
			return
		end

		local reloadedState = WeaponRules.ApplyReload(latestState, definition)
		reloadedState.IsReloading = false
		playerWeaponStates[player] = reloadedState
		pushState(player)
		toastRemote:FireClient(player, {
			Message = "Reloaded handgun",
			Variant = "info",
		})
	end)

	return true
end

return WeaponService
