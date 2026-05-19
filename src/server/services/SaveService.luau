local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local SaveSlotSerializer = require(ReplicatedStorage.Shared.utils.SaveSlotSerializer)
local ProfileService = require(ServerScriptService.ServerPackages.profileservice)

local SaveService = {}

local services
local requestLoadSlotRemote: RemoteFunction
local requestSaveSlotRemote: RemoteFunction
local requestSaveSlotsRemote: RemoteFunction
local saveSlotsUpdatedRemote: RemoteEvent
local toastRemote: RemoteEvent
local playerProfiles: { [number]: any } = {}

local PROFILE_TEMPLATE = {
	Slots = {
		slot_1 = {
			Payload = nil,
			LocationLabel = "Empty Slot",
			LastUpdatedAt = nil,
		},
		slot_2 = {
			Payload = nil,
			LocationLabel = "Empty Slot",
			LastUpdatedAt = nil,
		},
		slot_3 = {
			Payload = nil,
			LocationLabel = "Empty Slot",
			LastUpdatedAt = nil,
		},
	},
}

local profileStore = ProfileService.GetProfileStore("HorrorGame_SaveData_v1", PROFILE_TEMPLATE)

local function buildSlotSummary(slotId: string, slotRecord)
	return {
		SlotId = slotId,
		IsEmpty = slotRecord == nil or slotRecord.Payload == nil,
		LocationLabel = slotRecord and slotRecord.LocationLabel or "Empty Slot",
		LastUpdatedAt = slotRecord and slotRecord.LastUpdatedAt or nil,
	}
end

local function getPlayerProfile(player: Player)
	return playerProfiles[player.UserId]
end

local function pushSlotSummaries(player: Player)
	local profile = getPlayerProfile(player)
	local slotData = profile and profile.Data and profile.Data.Slots or PROFILE_TEMPLATE.Slots
	local summaries = {}

	for _, slotId in ipairs({ "slot_1", "slot_2", "slot_3" }) do
		table.insert(summaries, buildSlotSummary(slotId, slotData[slotId]))
	end

	saveSlotsUpdatedRemote:FireClient(player, summaries)
	return summaries
end

local function loadProfileForPlayer(player: Player)
	local profile = profileStore:LoadProfileAsync(`player_{player.UserId}`, "ForceLoad")
	if not profile then
		player:Kick("Unable to load save data.")
		return nil
	end

	profile:Reconcile()
	profile:ListenToRelease(function()
		playerProfiles[player.UserId] = nil
		if player:IsDescendantOf(Players) then
			player:Kick("Your save session was released.")
		end
	end)

	if not player:IsDescendantOf(Players) then
		profile:Release()
		return nil
	end

	playerProfiles[player.UserId] = profile
	return profile
end

local function releaseProfile(player: Player)
	local profile = getPlayerProfile(player)
	if profile then
		profile:Release()
	end
	playerProfiles[player.UserId] = nil
end

local function buildLocationLabel(runtimeState)
	if runtimeState and runtimeState.LastCheckpointId == "checkpoint_main_typewriter" then
		return "Typewriter Safe Point"
	end
	return "Procedural Test World"
end

function SaveService.Init(context)
	services = context
	requestLoadSlotRemote = Remotes.GetRemoteFunction(RemoteNames.RequestLoadSlot)
	requestSaveSlotRemote = Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlot)
	requestSaveSlotsRemote = Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlots)
	saveSlotsUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.SaveSlotsUpdated)
	toastRemote = Remotes.GetRemoteEvent(RemoteNames.ToastPushed)

	Players.PlayerAdded:Connect(function(player: Player)
		loadProfileForPlayer(player)
		pushSlotSummaries(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		releaseProfile(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		loadProfileForPlayer(player)
		pushSlotSummaries(player)
	end

	requestSaveSlotRemote.OnServerInvoke = function(player: Player, slotId: string?)
		return SaveService.SaveSlot(player, slotId or "slot_1")
	end

	requestLoadSlotRemote.OnServerInvoke = function(player: Player, slotId: string?)
		return SaveService.LoadSlot(player, slotId or "slot_1")
	end

	requestSaveSlotsRemote.OnServerInvoke = function(player: Player)
		return pushSlotSummaries(player)
	end
end

function SaveService.SaveSlot(player: Player, slotId: string)
	local playerStateService = services and services.PlayerStateService
	local inventoryService = services and services.InventoryService
	local weaponService = services and services.WeaponService
	local runtimeState = playerStateService and playerStateService.GetState(player)
	local profile = getPlayerProfile(player)

	if not runtimeState or not profile then
		return false
	end

	local payload = SaveSlotSerializer.serialize({
		CurrentObjectiveId = runtimeState.CurrentObjectiveId,
		Flags = runtimeState.Flags,
		Inventory = inventoryService and inventoryService.GetSerializableInventory(player) or {},
		Weapon = weaponService and weaponService.SerializePlayerState(player) or nil,
		Health = runtimeState.Health,
		Stamina = runtimeState.Stamina,
		Battery = runtimeState.Battery,
		LastCheckpointId = runtimeState.LastCheckpointId,
		Documents = inventoryService and inventoryService.GetCollectedDocumentIds(player) or {},
	})

	profile.Data.Slots[slotId] = {
		Payload = payload,
		LocationLabel = buildLocationLabel(runtimeState),
		LastUpdatedAt = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	}

	pushSlotSummaries(player)
	if toastRemote then
		toastRemote:FireClient(player, {
			Message = "Progress saved",
			Variant = "success",
		})
	end
	return true
end

function SaveService.LoadSlot(player: Player, slotId: string)
	local profile = getPlayerProfile(player)
	if not profile then
		return false
	end
	local slotData = profile.Data.Slots[slotId]
	local payload = slotData and slotData.Payload
	if not payload then
		return false
	end
	local restored = SaveSlotSerializer.deserialize(payload)

	local playerStateService = services and services.PlayerStateService
	local inventoryService = services and services.InventoryService
	local weaponService = services and services.WeaponService
	if not playerStateService then
		return false
	end

	playerStateService.UpdateState(player, {
		Health = restored.Health,
		Stamina = restored.Stamina,
		Battery = restored.Battery,
		Flags = table.clone(restored.Flags or {}),
		CurrentObjectiveId = restored.CurrentObjectiveId,
		LastCheckpointId = restored.LastCheckpointId,
		IsDead = false,
		CanRetry = false,
		DeathReason = nil,
		CurrentPrompt = nil,
	})

	if inventoryService and inventoryService.HydrateInventory then
		inventoryService.HydrateInventory(player, restored.Inventory, restored.Documents)
	end

	playerStateService.UpdateState(player, {
		CurrentObjectiveId = restored.CurrentObjectiveId,
	})

	if weaponService and weaponService.LoadPlayerState then
		weaponService.LoadPlayerState(player, restored.Weapon)
	end

	pushSlotSummaries(player)
	if toastRemote then
		toastRemote:FireClient(player, {
			Message = "Progress loaded",
			Variant = "success",
		})
	end
	return true
end

function SaveService.GetSlotSummaries(player: Player)
	return pushSlotSummaries(player)
end

return SaveService
