return {
	{
		name = "missing fire animation falls back to procedural",
		run = function(config)
			local result = config.resolveAction("Handgun", "Fire", {})
			assert(result.UseProceduralFallback == true, "expected procedural fallback")
		end,
	},
	{
		name = "configured reload animation is returned when present",
		run = function(config)
			local result = config.resolveAction("Handgun", "Reload", {
				Handgun_Reload = true,
			})
			assert(result.TrackName == "Handgun_Reload", "expected authored track")
		end,
	},
}
