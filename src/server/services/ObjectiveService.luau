local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ObjectiveTypes = require(ReplicatedStorage.Shared.types.ObjectiveTypes)

local ObjectiveService = {}
local services

local function getCurrentDefinition(player: Player)
	local playerStateService = services.PlayerStateService
	local currentState = playerStateService and playerStateService.GetState(player)
	if not currentState then
		return nil
	end

	return ObjectiveTypes.getDefinition(currentState.CurrentObjectiveId)
end

function ObjectiveService.Init(context)
	services = context
end

function ObjectiveService.GetCurrentObjective(player: Player)
	return getCurrentDefinition(player)
end

function ObjectiveService.SetCurrentObjective(player: Player, objectiveId: string)
	local playerStateService = services.PlayerStateService
	if not playerStateService then
		return nil
	end

	return playerStateService.UpdateState(player, {
		CurrentObjectiveId = objectiveId,
	})
end

function ObjectiveService.HandleEvent(player: Player, eventName: string, _payload)
	local currentDefinition = getCurrentDefinition(player)
	if not currentDefinition then
		return nil
	end

	if eventName == "ThreatKill" then
		return services.PlayerStateService.UpdateState(player, {
			CurrentPrompt = nil,
			DeathReason = "ThreatKill",
		})
	end

	if currentDefinition.CompletionEvent ~= eventName then
		return nil
	end

	if not currentDefinition.NextObjectiveId then
		return services.PlayerStateService.UpdateState(player, {
			CurrentPrompt = nil,
		})
	end

	return ObjectiveService.SetCurrentObjective(player, currentDefinition.NextObjectiveId)
end

return ObjectiveService
