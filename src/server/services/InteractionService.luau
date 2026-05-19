local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameFlags = require(ReplicatedStorage.Shared.constants.GameFlags)
local ThreatIds = require(ReplicatedStorage.Shared.constants.ThreatIds)
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local InteractionService = {}
local services
local requestInteractRemote: RemoteEvent
local promptUpdatedRemote: RemoteEvent
local toastRemote: RemoteEvent
local openSaveManagerRemote: RemoteEvent

local function pushToast(player: Player, message: string, variant: string?)
	toastRemote:FireClient(player, {
		Message = message,
		Variant = variant or "info",
	})
end

local function getRootPosition(player: Player): Vector3?
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return nil
	end

	return rootPart.Position
end

local function firePrompt(player: Player, prompt)
	promptUpdatedRemote:FireClient(player, prompt)
	local playerStateService = services.PlayerStateService
	if playerStateService then
		playerStateService.SetPrompt(player, prompt)
	end
end

local function validateDistance(player: Player, target: Instance): boolean
	local rootPosition = getRootPosition(player)
	local targetPosition = (target :: PVInstance):GetPivot().Position
	local maxDistance = target:GetAttribute("InteractionDistance")

	if typeof(maxDistance) ~= "number" then
		maxDistance = 12
	end

	if not rootPosition then
		return false
	end

	return (rootPosition - targetPosition).Magnitude <= maxDistance
end

local function applyInteractionEffects(player: Player, target: Instance)
	local completionEvent = target:GetAttribute("CompletionEvent")
	local grantedFlag = target:GetAttribute("GrantFlag")
	local grantedItemId = target:GetAttribute("GrantedItemId")
	local clearPrompt = target:GetAttribute("ClearPromptOnInteract")
	local destroyOnInteract = target:GetAttribute("DestroyOnInteract")
	local openOnInteract = target:GetAttribute("OpenOnInteract")
	local consumeRequiredItem = target:GetAttribute("ConsumeRequiredItem")
	local requiredItemId = target:GetAttribute("RequiredItemId")

	if typeof(grantedFlag) == "string" and services.PlayerStateService then
		services.PlayerStateService.SetFlag(player, grantedFlag, true)
	end

	if typeof(grantedItemId) == "string" and services.InventoryService then
		services.InventoryService.AddItemById(player, grantedItemId)
	end

	if consumeRequiredItem == true and typeof(requiredItemId) == "string" and services.InventoryService then
		services.InventoryService.RemoveItem(player, requiredItemId)
	end

	if typeof(completionEvent) == "string" and services.ObjectiveService then
		services.ObjectiveService.HandleEvent(player, completionEvent, {
			Target = target,
		})
	end

	if target:GetAttribute("InteractionType") == "Generator" and services.PlayerStateService then
		services.PlayerStateService.SetFlag(player, GameFlags.POWER_RESTORED, true)
		services.PlayerStateService.SetFlag(player, GameFlags.THREAT_RELEASED, true)
		if services.ThreatService and services.ThreatService.ReleaseThreat then
			services.ThreatService.ReleaseThreat(ThreatIds.PROCEDURAL_STALKER)
		end
		pushToast(player, "Generator power restored", "success")
	end

	if target:GetAttribute("InteractionType") == "Door" then
		pushToast(player, "Storage door unlocked", "success")
	end

	if target:GetAttribute("InteractionType") == "Exit" then
		pushToast(player, "You escaped", "success")
	end

	if target:GetAttribute("InteractionType") == "SavePoint" then
		local checkpointId = target:GetAttribute("CheckpointId")
		if typeof(checkpointId) == "string" and services.PlayerStateService then
			services.PlayerStateService.UpdateState(player, {
				LastCheckpointId = checkpointId,
			})
		end
		openSaveManagerRemote:FireClient(player)
		pushToast(player, "Save manager opened", "info")
	end

	if clearPrompt == true then
		firePrompt(player, nil)
	end

	if openOnInteract == true and target:IsA("BasePart") then
		target.CanCollide = false
		target.Transparency = 0.65
	end

	if target:GetAttribute("InteractionType") == "Generator" and target:IsA("BasePart") then
		target.Color = Color3.fromRGB(120, 255, 140)
		target.Material = Enum.Material.Neon
		target:SetAttribute("PromptText", "Power restored")
	end

	if destroyOnInteract == true then
		target:Destroy()
	end
end

local function canInteract(player: Player, target: Instance): (boolean, string?)
	if not target:IsDescendantOf(workspace) then
		return false, "Target is no longer valid"
	end

	if not validateDistance(player, target) then
		return false, "Move closer"
	end

	local requiredFlag = target:GetAttribute("RequiredFlag")
	if typeof(requiredFlag) == "string" and services.PlayerStateService then
		if services.PlayerStateService.GetFlag(player, requiredFlag) ~= true then
			return false, "You cannot use this yet"
		end
	end

	local requiredItemId = target:GetAttribute("RequiredItemId")
	if typeof(requiredItemId) == "string" and services.InventoryService then
		if not services.InventoryService.HasItem(player, requiredItemId) then
			local definition = services.InventoryService.GetItemDefinition(requiredItemId)
			local itemName = definition and definition.Name or "required item"
			return false, `Missing {itemName}`
		end
	end

	return true, nil
end

function InteractionService.Init(context)
	services = context
	requestInteractRemote = Remotes.GetRemoteEvent(RemoteNames.RequestInteract)
	promptUpdatedRemote = Remotes.GetRemoteEvent(RemoteNames.InteractionPromptUpdated)
	toastRemote = Remotes.GetRemoteEvent(RemoteNames.ToastPushed)
	openSaveManagerRemote = Remotes.GetRemoteEvent(RemoteNames.OpenSaveManager)

	requestInteractRemote.OnServerEvent:Connect(function(player: Player, target: Instance)
		if typeof(target) ~= "Instance" then
			return
		end

		local allowed, reason = canInteract(player, target)
		if not allowed then
			if reason then
				pushToast(player, reason, "warning")
			end
			return
		end

		applyInteractionEffects(player, target)
	end)

	promptUpdatedRemote.OnServerEvent:Connect(function(player: Player, prompt)
		if prompt == nil then
			firePrompt(player, nil)
			return
		end

		if typeof(prompt) ~= "table" then
			return
		end

		firePrompt(player, {
			Text = prompt.Text,
			TargetId = prompt.TargetId,
		})
	end)
end

return InteractionService
