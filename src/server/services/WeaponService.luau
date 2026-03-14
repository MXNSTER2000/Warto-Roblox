local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ItemIds = require(ReplicatedStorage.Shared.constants.ItemIds)
local WeaponIds = require(ReplicatedStorage.Shared.constants.WeaponIds)
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local WeaponTypes = require(ReplicatedStorage.Shared.types.WeaponTypes)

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

local function raycastFromCharacter(player: Player, direction: Vector3, range: number)
	local character = player.Character
	if not character then
		return nil
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart or not rootPart:IsA("BasePart") then
		return nil
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	return Workspace:Raycast(rootPart.Position + Vector3.new(0, 1.5, 0), direction.Unit * range, params)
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
		humanoid:TakeDamage(weaponDefinition.Damage)
		weaponHitConfirmedRemote:FireClient(player, result.Position)
		return
	end

	local targetPart = instance:IsA("BasePart") and instance or instance:FindFirstAncestorWhichIsA("BasePart")
	if targetPart and targetPart:GetAttribute("WeaponTarget") == true then
		local currentHealth = targetPart:GetAttribute("Health") or 0
		local nextHealth = math.max(currentHealth - weaponDefinition.Damage, 0)
		targetPart:SetAttribute("Health", nextHealth)
		if nextHealth <= 0 then
			targetPart.Material = Enum.Material.Neon
			targetPart.Color = Color3.fromRGB(255, 80, 80)
		end
		weaponHitConfirmedRemote:FireClient(player, result.Position)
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

	requestFireWeaponRemote.OnServerEvent:Connect(function(player: Player, lookVector: Vector3?)
		WeaponService.Fire(player, lookVector)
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

function WeaponService.Fire(player: Player, lookVector: Vector3?)
	local state = getWeaponState(player)
	if not state or state.IsReloading then
		return false
	end

	local definition = WeaponTypes.getDefinition(state.EquippedWeaponId)
	if not definition then
		return false
	end

	local now = os.clock()
	if now - state.LastFiredAt < definition.FireCooldown then
		return false
	end

	if state.AmmoInMagazine <= 0 then
		toastRemote:FireClient(player, {
			Message = "Empty magazine",
			Variant = "warning",
		})
		return false
	end

	local direction = lookVector
	if typeof(direction) ~= "Vector3" or direction.Magnitude <= 0 then
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		direction = rootPart and rootPart.CFrame.LookVector or Vector3.new(0, 0, -1)
	end

	state.LastFiredAt = now
	state.AmmoInMagazine -= 1
	pushState(player)

	local result = raycastFromCharacter(player, direction, definition.Range)
	applyHit(player, result, definition)
	return true
end

function WeaponService.Reload(player: Player)
	local state = getWeaponState(player)
	if not state or state.IsReloading then
		return false
	end

	local definition = WeaponTypes.getDefinition(state.EquippedWeaponId)
	if not definition then
		return false
	end

	if state.AmmoInMagazine >= definition.MagazineSize then
		return false
	end

	if state.ReserveAmmo <= 0 then
		toastRemote:FireClient(player, {
			Message = "No reserve ammo",
			Variant = "warning",
		})
		return false
	end

	state.IsReloading = true
	pushState(player)

	task.delay(definition.ReloadDuration, function()
		local latestState = getWeaponState(player)
		if not latestState then
			return
		end

		local missing = definition.MagazineSize - latestState.AmmoInMagazine
		local transferred = math.min(missing, latestState.ReserveAmmo)
		latestState.AmmoInMagazine += transferred
		latestState.ReserveAmmo -= transferred
		latestState.IsReloading = false
		pushState(player)
		toastRemote:FireClient(player, {
			Message = "Reloaded handgun",
			Variant = "info",
		})
	end)

	return true
end

return WeaponService
