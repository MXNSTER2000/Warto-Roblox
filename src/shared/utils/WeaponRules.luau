local WeaponRules = {}

function WeaponRules.CanFire(state, weaponDefinition, now)
	return state.AmmoInMagazine > 0
		and state.IsReloading ~= true
		and (now - state.LastFiredAt) >= weaponDefinition.FireCooldown
end

function WeaponRules.ApplyFire(state, now)
	local nextState = table.clone(state)
	nextState.AmmoInMagazine -= 1
	nextState.LastFiredAt = now
	return nextState
end

function WeaponRules.CanReload(state, weaponDefinition)
	return state.IsReloading ~= true
		and state.AmmoInMagazine < weaponDefinition.MagazineSize
		and state.ReserveAmmo > 0
end

function WeaponRules.ApplyReload(state, weaponDefinition)
	local nextState = table.clone(state)
	local missing = weaponDefinition.MagazineSize - nextState.AmmoInMagazine
	local transferred = math.min(missing, nextState.ReserveAmmo)
	nextState.AmmoInMagazine += transferred
	nextState.ReserveAmmo -= transferred
	return nextState
end

return WeaponRules
