local SaveSlotSerializer = {}

local function cloneTable<T>(input: T & {}): T
	local copy = table.clone(input)
	for key, value in pairs(copy) do
		if type(value) == "table" then
			copy[key] = cloneTable(value)
		end
	end
	return copy
end

function SaveSlotSerializer.serialize(runtime)
	return {
		CurrentObjectiveId = runtime.CurrentObjectiveId,
		Flags = cloneTable(runtime.Flags or {}),
		Inventory = cloneTable(runtime.Inventory or {}),
		Weapon = runtime.Weapon and cloneTable(runtime.Weapon) or nil,
		Health = runtime.Health,
		Stamina = runtime.Stamina,
		Battery = runtime.Battery,
		LastCheckpointId = runtime.LastCheckpointId,
		Documents = cloneTable(runtime.Documents or {}),
	}
end

function SaveSlotSerializer.deserialize(payload)
	return {
		CurrentObjectiveId = payload.CurrentObjectiveId,
		Flags = cloneTable(payload.Flags or {}),
		Inventory = cloneTable(payload.Inventory or {}),
		Weapon = payload.Weapon and cloneTable(payload.Weapon) or nil,
		Health = payload.Health or 100,
		Stamina = payload.Stamina or 100,
		Battery = payload.Battery or 100,
		LastCheckpointId = payload.LastCheckpointId,
		Documents = cloneTable(payload.Documents or {}),
	}
end

return SaveSlotSerializer
