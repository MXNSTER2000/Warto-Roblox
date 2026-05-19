local ThreatRules = {}

function ThreatRules.advanceState(currentState: string, sense)
	if currentState == "Dead" then
		return "Dead"
	end

	if not sense.Released then
		return "Dormant"
	end

	if sense.InAttackRange then
		return "Attack"
	end

	if sense.CanSeePlayer then
		if currentState == "Dormant" then
			return "Alert"
		end
		return "Chase"
	end

	if (sense.LostSightDuration or 0) >= (sense.ResetAfter or 5) then
		return "Reset"
	end

	if currentState == "Dormant" then
		return "Patrol"
	end

	return currentState
end

return ThreatRules
