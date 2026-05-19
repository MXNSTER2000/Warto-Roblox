local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ThreatIds = require(ReplicatedStorage.Shared.constants.ThreatIds)

local ThreatRegistry = {
	[ThreatIds.PROCEDURAL_STALKER] = {
		ThreatId = ThreatIds.PROCEDURAL_STALKER,
		MaxHealth = 100,
		DetectionRadius = 30,
		AttackRange = 4.5,
		WalkSpeed = 4,
		ChaseSpeed = 10,
		ResetAfter = 4,
		Damage = 35,
		AttackCooldown = 1.25,
	},
}

return ThreatRegistry
