local ThreatService = {}
local registeredThreats: { [Instance]: { Health: number } } = {}

function ThreatService.Init(_context)
	-- Threat runtime will be implemented in a later task.
end

function ThreatService.ApplyDamage(targetInstance: Instance, damage: number)
	local threatState = registeredThreats[targetInstance]
	if not threatState then
		return nil
	end

	threatState.Health = math.max(threatState.Health - damage, 0)

	return {
		DidHit = true,
		DidKill = threatState.Health <= 0,
		TargetType = "Threat",
		Position = targetInstance:GetPivot().Position,
		Target = targetInstance,
	}
end

return ThreatService
