return {
	{
		name = "dormant threat becomes patrol when released",
		run = function(ThreatRules)
			local nextState = ThreatRules.advanceState("Dormant", {
				Released = true,
				CanSeePlayer = false,
				InAttackRange = false,
			})
			assert(nextState == "Patrol", "expected Patrol")
		end,
	},
	{
		name = "chasing threat becomes attack in range",
		run = function(ThreatRules)
			local nextState = ThreatRules.advanceState("Chase", {
				Released = true,
				CanSeePlayer = true,
				InAttackRange = true,
			})
			assert(nextState == "Attack", "expected Attack")
		end,
	},
	{
		name = "alert threat resets when player is lost long enough",
		run = function(ThreatRules)
			local nextState = ThreatRules.advanceState("Alert", {
				Released = true,
				CanSeePlayer = false,
				InAttackRange = false,
				LostSightDuration = 6,
				ResetAfter = 5,
			})
			assert(nextState == "Reset", "expected Reset")
		end,
	},
}
