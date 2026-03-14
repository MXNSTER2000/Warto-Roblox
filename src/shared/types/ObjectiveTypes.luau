local ObjectiveIds = require(script.Parent.Parent.constants.ObjectiveIds)

export type ObjectiveDefinition = {
	Id: string,
	Title: string,
	Description: string,
	CompletionEvent: string?,
	NextObjectiveId: string?,
}

local definitions: { [string]: ObjectiveDefinition } = {
	[ObjectiveIds.FIND_FLASHLIGHT] = {
		Id = ObjectiveIds.FIND_FLASHLIGHT,
		Title = "Find a Light Source",
		Description = "Search the area and secure a flashlight before moving deeper.",
		CompletionEvent = "PickedUpFlashlight",
		NextObjectiveId = ObjectiveIds.FIND_KEY,
	},
	[ObjectiveIds.FIND_KEY] = {
		Id = ObjectiveIds.FIND_KEY,
		Title = "Find the Rusty Key",
		Description = "Search the nearby rooms for a key that can open the storage door.",
		CompletionEvent = "PickedUpRustyKey",
		NextObjectiveId = ObjectiveIds.UNLOCK_STORAGE,
	},
	[ObjectiveIds.UNLOCK_STORAGE] = {
		Id = ObjectiveIds.UNLOCK_STORAGE,
		Title = "Unlock the Storage Door",
		Description = "Use the rusty key to open the locked storage room.",
		CompletionEvent = "UnlockedStorageDoor",
		NextObjectiveId = ObjectiveIds.FIND_FUSE,
	},
	[ObjectiveIds.FIND_FUSE] = {
		Id = ObjectiveIds.FIND_FUSE,
		Title = "Find the Fuse",
		Description = "Search the storage room for a fuse that can restore power.",
		CompletionEvent = "PickedUpFuse",
		NextObjectiveId = ObjectiveIds.RESTORE_POWER,
	},
	[ObjectiveIds.RESTORE_POWER] = {
		Id = ObjectiveIds.RESTORE_POWER,
		Title = "Restore Power",
		Description = "Install the fuse and restore power to the generator.",
		CompletionEvent = "RestoredPower",
		NextObjectiveId = ObjectiveIds.ESCAPE,
	},
	[ObjectiveIds.ESCAPE] = {
		Id = ObjectiveIds.ESCAPE,
		Title = "Escape",
		Description = "Get out before the threat catches you.",
		CompletionEvent = "ReachedEscapeTrigger",
		NextObjectiveId = nil,
	},
}

local ObjectiveTypes = {}

function ObjectiveTypes.getDefinition(objectiveId: string?): ObjectiveDefinition?
	if not objectiveId then
		return nil
	end

	return definitions[objectiveId]
end

function ObjectiveTypes.getDescription(objectiveId: string?): string
	local definition = ObjectiveTypes.getDefinition(objectiveId)
	if definition then
		return definition.Description
	end

	return "No active objective."
end

function ObjectiveTypes.getDefinitions(): { [string]: ObjectiveDefinition }
	return definitions
end

return ObjectiveTypes
