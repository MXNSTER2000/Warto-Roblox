local WeaponIds = require(script.Parent.Parent.constants.WeaponIds)

export type WeaponDefinition = {
	Id: string,
	DisplayName: string,
	MagazineSize: number,
	ReserveAmmoItemId: string,
	Damage: number,
	Range: number,
	FireCooldown: number,
	ReloadDuration: number,
}

local WeaponTypes = {}

local definitions: { [string]: WeaponDefinition } = {
	[WeaponIds.HANDGUN] = {
		Id = WeaponIds.HANDGUN,
		DisplayName = "Handgun",
		MagazineSize = 12,
		ReserveAmmoItemId = "ITEM_HANDGUN_AMMO",
		Damage = 34,
		Range = 220,
		FireCooldown = 0.24,
		ReloadDuration = 1.4,
	},
}

function WeaponTypes.getDefinition(weaponId: string): WeaponDefinition?
	return definitions[weaponId]
end

function WeaponTypes.getDefinitions(): { [string]: WeaponDefinition }
	return definitions
end

return WeaponTypes
