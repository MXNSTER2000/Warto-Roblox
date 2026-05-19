local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local ObjectiveTypes = require(ReplicatedStorage.Shared.types.ObjectiveTypes)
local PlayerStateTypes = require(ReplicatedStorage.Shared.types.PlayerStateTypes)

local PlayerStateService = {}
local playerStates = {}
local services

local runtimeStateUpdatedRemote: RemoteEvent
local requestRetryRemote: RemoteEvent

local function cloneTable<T>(input: T & {}): T
	local copy = table.clone(input)

	for key, value in pairs(copy) do
		if type(value) == "table" then
			copy[key] = cloneTable(value)
		end
	end

	return copy
end

local function applyObjectiveText(state)
	state.CurrentObjectiveText = ObjectiveTypes.getDescription(state.CurrentObjectiveId)
	return state
end

function PlayerStateService.Init(_context)
	services = _context
	runtimeStateUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.RuntimeStateUpdated)
	requestRetryRemote = Remotes.GetRemoteEvent(RemoteNames.RequestRetry)

	local function onPlayerAdded(player: Player)
		PlayerStateService.CreatePlayerState(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		playerStates[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	requestRetryRemote.OnServerEvent:Connect(function(player: Player)
		local state = PlayerStateService.GetState(player)
		if not state or state.IsDead ~= true or state.CanRetry ~= true then
			return
		end

		PlayerStateService.ResetForRetry(player)
	end)
end

function PlayerStateService.CreateDefaultState()
	return applyObjectiveText(PlayerStateTypes.createDefaultState())
end

function PlayerStateService.CreatePlayerState(player: Player)
	local state = PlayerStateService.CreateDefaultState()
	playerStates[player] = state
	PlayerStateService.PushStateToClient(player)
	return state
end

function PlayerStateService.GetState(player: Player)
	return playerStates[player]
end

function PlayerStateService.UpdateState(player: Player, patch)
	local currentState = playerStates[player] or PlayerStateService.CreatePlayerState(player)
	local nextState = cloneTable(currentState)

	for key, value in pairs(patch) do
		nextState[key] = value
	end

	applyObjectiveText(nextState)
	playerStates[player] = nextState
	PlayerStateService.PushStateToClient(player)
	return nextState
end

function PlayerStateService.SetFlag(player: Player, flagName: string, value: boolean)
	local currentState = playerStates[player] or PlayerStateService.CreatePlayerState(player)
	local nextState = cloneTable(currentState)
	local nextFlags = cloneTable(currentState.Flags)

	nextFlags[flagName] = value
	nextState.Flags = nextFlags
	playerStates[player] = nextState
	PlayerStateService.PushStateToClient(player)
	return nextState
end

function PlayerStateService.SetPrompt(player: Player, prompt)
	return PlayerStateService.UpdateState(player, {
		CurrentPrompt = prompt,
	})
end

function PlayerStateService.SetWeaponState(
	player: Player,
	equippedWeaponId: string?,
	ammoInMagazine: number,
	reserveAmmo: number,
	isReloading: boolean?
)
	return PlayerStateService.UpdateState(player, {
		EquippedWeaponId = equippedWeaponId,
		AmmoInMagazine = ammoInMagazine,
		ReserveAmmo = reserveAmmo,
		IsReloading = isReloading == true,
	})
end

function PlayerStateService.GetFlag(player: Player, flagName: string): boolean?
	local currentState = playerStates[player]
	if not currentState then
		return nil
	end

	return currentState.Flags[flagName]
end

function PlayerStateService.FindCheckpoint(checkpointId: string?): BasePart?
	if typeof(checkpointId) ~= "string" or checkpointId == "" then
		return nil
	end

	local proceduralWorld = Workspace:FindFirstChild("ProceduralTestWorld")
	if not proceduralWorld then
		return nil
	end

	for _, descendant in ipairs(proceduralWorld:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant:GetAttribute("CheckpointId") == checkpointId then
			return descendant
		end
	end

	return nil
end

function PlayerStateService.ResetForRetry(player: Player)
	local currentState = playerStates[player] or PlayerStateService.CreatePlayerState(player)
	local patch = {
		Health = 100,
		Stamina = 100,
		Battery = 100,
		IsDead = false,
		CanRetry = false,
		DeathReason = nil,
		CurrentPrompt = nil,
	}

	local nextState = PlayerStateService.UpdateState(player, patch)
	local checkpoint = PlayerStateService.FindCheckpoint(currentState.LastCheckpointId)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if checkpoint and rootPart and rootPart:IsA("BasePart") then
		rootPart.CFrame = checkpoint.CFrame + Vector3.new(0, 3, 0)
	end

	local threatService = services and services.ThreatService
	if threatService and threatService.ResetForRetry then
		threatService.ResetForRetry(player)
	end

	return nextState
end

function PlayerStateService.PushStateToClient(player: Player)
	local state = playerStates[player]
	if not state then
		return
	end

	runtimeStateUpdatedRemote:FireClient(player, cloneTable(state))
end

return PlayerStateService
