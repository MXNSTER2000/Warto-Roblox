local ObjectiveIds = require(script.Parent.Parent.constants.ObjectiveIds)

export type RuntimeFlags = {
	[string]: boolean,
}

export type CurrentPrompt = {
	Text: string,
	TargetId: string?,
}?

export type PlayerRuntimeState = {
	Health: number,
	Stamina: number,
	Battery: number,
	IsDead: boolean,
	EquippedWeaponId: string?,
	AmmoInMagazine: number,
	ReserveAmmo: number,
	IsReloading: boolean,
	CurrentObjectiveId: string,
	CurrentObjectiveText: string,
	CurrentPrompt: CurrentPrompt,
	Flags: RuntimeFlags,
}

local function createDefaultState(): PlayerRuntimeState
	return {
		Health = 100,
		Stamina = 100,
		Battery = 100,
		IsDead = false,
		EquippedWeaponId = nil,
		AmmoInMagazine = 0,
		ReserveAmmo = 0,
		IsReloading = false,
		CurrentObjectiveId = ObjectiveIds.FIND_FLASHLIGHT,
		CurrentObjectiveText = "Search the area and secure a flashlight before moving deeper.",
		CurrentPrompt = nil,
		Flags = {},
	}
end

return {
	createDefaultState = createDefaultState,
}
