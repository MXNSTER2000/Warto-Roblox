export type SaveSlotSummary = {
	SlotId: string,
	IsEmpty: boolean,
	LocationLabel: string,
	LastUpdatedAt: string?,
}

export type SerializedWeaponState = {
	EquippedWeaponId: string?,
	AmmoInMagazine: number,
	ReserveAmmo: number,
	IsReloading: boolean,
}

export type SavePayload = {
	CurrentObjectiveId: string,
	Flags: {
		[string]: boolean,
	},
	Inventory: { [number]: any },
	Weapon: SerializedWeaponState?,
	Health: number,
	Stamina: number,
	Battery: number,
	LastCheckpointId: string?,
	Documents: { [number]: string },
}

export type SaveSlotRecord = {
	Payload: SavePayload?,
	LocationLabel: string,
	LastUpdatedAt: string?,
}

return {}
