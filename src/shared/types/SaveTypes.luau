export type SaveSlotSummary = {
	SlotId: string,
	IsEmpty: boolean,
	LocationLabel: string,
	LastUpdatedAt: string?,
}

export type SavePayload = {
	CurrentObjectiveId: string,
	Flags: {
		[string]: boolean,
	},
	Weapon: {
		EquippedWeaponId: string?,
		AmmoInMagazine: number,
		ReserveAmmo: number,
		IsReloading: boolean,
	}?,
}

return {}
