local WeaponAnimationConfig = {}

local configByWeapon = {
	Handgun = {
		Fire = {
			TrackNames = { "Handgun_Fire", "Fire" },
			UseProceduralFallback = true,
		},
		Reload = {
			TrackNames = { "Handgun_Reload", "Reload" },
			UseProceduralFallback = true,
		},
	},
}

function WeaponAnimationConfig.resolveAction(weaponId: string?, actionName: string, availableTracks)
	local weaponConfig = weaponId and configByWeapon[weaponId] or nil
	local actionConfig = weaponConfig and weaponConfig[actionName] or nil
	local trackNames = if actionConfig then actionConfig.TrackNames else {}

	for _, trackName in ipairs(trackNames) do
		if availableTracks[trackName] then
			return {
				TrackName = trackName,
				UseProceduralFallback = false,
			}
		end
	end

	return {
		TrackName = nil,
		UseProceduralFallback = true,
	}
end

return WeaponAnimationConfig
