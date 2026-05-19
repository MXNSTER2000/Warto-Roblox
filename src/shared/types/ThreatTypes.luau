export type ThreatStateName = "Dormant" | "Patrol" | "Alert" | "Chase" | "Attack" | "Reset" | "Dead"

export type ThreatSenseSnapshot = {
	Released: boolean,
	CanSeePlayer: boolean,
	InAttackRange: boolean,
	LostSightDuration: number?,
	ResetAfter: number?,
}

export type ThreatConfig = {
	ThreatId: string,
	MaxHealth: number,
	DetectionRadius: number,
	AttackRange: number,
	WalkSpeed: number,
	ChaseSpeed: number,
	ResetAfter: number,
	Damage: number,
	AttackCooldown: number,
}

return {}
