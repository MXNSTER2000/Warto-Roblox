local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local SaveService = {}

local services
local requestLoadSlotRemote: RemoteFunction
local requestSaveSlotRemote: RemoteFunction
local requestSaveSlotsRemote: RemoteFunction
local saveSlotsUpdatedRemote: RemoteEvent
local toastRemote: RemoteEvent
local playerSlotData: { [number]: { [string]: any } } = {}

local function buildSlotSummary(slotId: string, payload)
	return {
		SlotId = slotId,
		IsEmpty = payload == nil,
		LocationLabel = payload and "Procedural Test World" or "Empty Slot",
		LastUpdatedAt = payload and payload.LastUpdatedAt or nil,
	}
end

local function getOrCreatePlayerSlots(player: Player)
	local userId = player.UserId
	playerSlotData[userId] = playerSlotData[userId] or {}
	return playerSlotData[userId]
end

local function pushSlotSummaries(player: Player)
	local slotData = getOrCreatePlayerSlots(player)
	local summaries = {}

	for _, slotId in ipairs({ "slot_1", "slot_2", "slot_3" }) do
		table.insert(summaries, buildSlotSummary(slotId, slotData[slotId]))
	end

	saveSlotsUpdatedRemote:FireClient(player, summaries)
	return summaries
end

function SaveService.Init(context)
	services = context
	requestLoadSlotRemote = Remotes.GetRemoteFunction(RemoteNames.RequestLoadSlot)
	requestSaveSlotRemote = Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlot)
	requestSaveSlotsRemote = Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlots)
	saveSlotsUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.SaveSlotsUpdated)
	toastRemote = Remotes.GetRemoteEvent(RemoteNames.ToastPushed)

	Players.PlayerAdded:Connect(function(player: Player)
		pushSlotSummaries(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		pushSlotSummaries(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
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
	local weaponService = services and services.WeaponService
	local runtimeState = playerStateService and playerStateService.GetState(player)

	if not runtimeState then
		return false
	end

	local slotData = getOrCreatePlayerSlots(player)
	slotData[slotId] = {
		CurrentObjectiveId = runtimeState.CurrentObjectiveId,
		Flags = table.clone(runtimeState.Flags),
		Weapon = weaponService and weaponService.SerializePlayerState(player) or nil,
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
	local slotData = getOrCreatePlayerSlots(player)
	local payload = slotData[slotId]
	if not payload then
		return false
	end

	local playerStateService = services and services.PlayerStateService
	local weaponService = services and services.WeaponService
	if not playerStateService then
		return false
	end

	playerStateService.UpdateState(player, {
		CurrentObjectiveId = payload.CurrentObjectiveId,
		Flags = table.clone(payload.Flags or {}),
	})

	if weaponService and weaponService.LoadPlayerState then
		weaponService.LoadPlayerState(player, payload.Weapon)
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

return SaveService
