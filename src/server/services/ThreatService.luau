local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameFlags = require(ReplicatedStorage.Shared.constants.GameFlags)
local ThreatRules = require(ReplicatedStorage.Shared.utils.ThreatRules)
local ThreatRegistry = require(script.Parent.Parent.data.ThreatRegistry)
local RagdollUtils = require(script.Parent.Parent.utils.RagdollUtils)

local ThreatService = {}
local services
local registeredThreats: { [Instance]: any } = {}
local isStarted = false

local function getThreatRoot(model: Instance): BasePart?
	if model:IsA("Model") then
		return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	end

	return if model:IsA("BasePart") then model else nil
end

local function getLivingPlayers()
	local livingPlayers = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local state = services and services.PlayerStateService and services.PlayerStateService.GetState(player)
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if state and state.IsDead ~= true and rootPart and rootPart:IsA("BasePart") then
			table.insert(livingPlayers, player)
		end
	end
	return livingPlayers
end

local function getNearestPlayer(threatState)
	local threatRoot = getThreatRoot(threatState.Model)
	if not threatRoot then
		return nil, nil
	end

	local nearestPlayer = nil
	local nearestDistance = math.huge
	for _, player in ipairs(getLivingPlayers()) do
		local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if rootPart and rootPart:IsA("BasePart") then
			local distance = (rootPart.Position - threatRoot.Position).Magnitude
			if distance < nearestDistance then
				nearestDistance = distance
				nearestPlayer = player
			end
		end
	end

	return nearestPlayer, nearestDistance
end

local function canSeePlayer(threatState, player: Player): boolean
	local threatRoot = getThreatRoot(threatState.Model)
	local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not threatRoot or not rootPart or not rootPart:IsA("BasePart") then
		return false
	end

	local direction = rootPart.Position - threatRoot.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { threatState.Model }
	local result = Workspace:Raycast(threatRoot.Position, direction, params)
	return result == nil or result.Instance:IsDescendantOf(player.Character)
end

local function moveThreatTowards(threatState, targetPosition: Vector3, speed: number, dt: number)
	local threatRoot = getThreatRoot(threatState.Model)
	if not threatRoot then
		return
	end

	local delta = targetPosition - threatRoot.Position
	if delta.Magnitude <= 0.05 then
		return
	end

	local moveStep = math.min(delta.Magnitude, speed * dt)
	local direction = delta.Unit
	local nextPosition = threatRoot.Position + (direction * moveStep)
	threatState.Model:PivotTo(CFrame.new(nextPosition, targetPosition))
end

local function resetThreat(threatState)
	local threatRoot = getThreatRoot(threatState.Model)
	if threatRoot then
		for _, descendant in ipairs(threatState.Model:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.AssemblyLinearVelocity = Vector3.zero
				descendant.AssemblyAngularVelocity = Vector3.zero
			end
		end
		threatRoot.Color = Color3.fromRGB(75, 18, 18)
		threatRoot.Material = Enum.Material.SmoothPlastic
	end

	threatState.State = "Dormant"
	threatState.TargetPlayer = nil
	threatState.LastAttackAt = 0
	threatState.LastSeenAt = 0
	threatState.Health = threatState.Config.MaxHealth
	threatState.Model:PivotTo(threatState.SpawnPivot)
end

function ThreatService.Init(context)
	services = context
	if isStarted then
		return
	end

	isStarted = true
	RunService.Heartbeat:Connect(function(dt)
		for _, threatState in pairs(registeredThreats) do
			local threatRoot = getThreatRoot(threatState.Model)
			if not threatRoot then
				continue
			end

			local nearestPlayer, nearestDistance = getNearestPlayer(threatState)
			local visible = nearestPlayer ~= nil
				and nearestDistance ~= nil
				and nearestDistance <= threatState.Config.DetectionRadius
				and canSeePlayer(threatState, nearestPlayer)
			local inAttackRange = nearestPlayer ~= nil
				and nearestDistance ~= nil
				and nearestDistance <= threatState.Config.AttackRange

			if visible then
				threatState.LastSeenAt = os.clock()
				threatState.TargetPlayer = nearestPlayer
			end

			local nextState = ThreatRules.advanceState(threatState.State, {
				Released = threatState.Released,
				CanSeePlayer = visible == true,
				InAttackRange = inAttackRange == true,
				LostSightDuration = os.clock() - threatState.LastSeenAt,
				ResetAfter = threatState.Config.ResetAfter,
			})

			if threatState.Health <= 0 then
				nextState = "Dead"
			end

			threatState.State = nextState
			if nextState == "Dead" then
				continue
			elseif nextState == "Reset" then
				threatState.TargetPlayer = nil
				threatState.LastAttackAt = 0
				threatState.LastSeenAt = 0
				threatState.Model:PivotTo(threatState.SpawnPivot)
				threatState.State = threatState.Released and "Patrol" or "Dormant"
			elseif nextState == "Chase" or nextState == "Alert" then
				local targetRoot = threatState.TargetPlayer
					and threatState.TargetPlayer.Character
					and threatState.TargetPlayer.Character:FindFirstChild("HumanoidRootPart")
				if targetRoot and targetRoot:IsA("BasePart") then
					moveThreatTowards(threatState, targetRoot.Position, threatState.Config.ChaseSpeed, dt)
				end
			elseif nextState == "Attack" then
				local now = os.clock()
				if now - threatState.LastAttackAt >= threatState.Config.AttackCooldown and threatState.TargetPlayer then
					threatState.LastAttackAt = now
					local playerStateService = services and services.PlayerStateService
					local objectiveService = services and services.ObjectiveService
					if playerStateService then
						local state = playerStateService.GetState(threatState.TargetPlayer)
						if state then
							local nextHealth = math.max(state.Health - threatState.Config.Damage, 0)
							playerStateService.UpdateState(threatState.TargetPlayer, {
								Health = nextHealth,
								IsDead = nextHealth <= 0,
								CanRetry = nextHealth <= 0 and state.LastCheckpointId ~= nil,
								DeathReason = nextHealth <= 0 and "ThreatKill" or nil,
								CurrentPrompt = if nextHealth <= 0 then nil else state.CurrentPrompt,
							})
							if nextHealth <= 0 and objectiveService then
								objectiveService.HandleEvent(threatState.TargetPlayer, "ThreatKill", {
									Threat = threatState.Model,
								})
							end
						end
					end
				end
			end
		end
	end)
end

function ThreatService.RegisterThreat(model: Model, threatId: string)
	local config = ThreatRegistry[threatId]
	if not config then
		return nil
	end

	registeredThreats[model] = {
		Model = model,
		Config = config,
		Health = config.MaxHealth,
		State = "Dormant",
		Released = false,
		TargetPlayer = nil,
		LastSeenAt = 0,
		LastAttackAt = 0,
		SpawnPivot = model:GetPivot(),
	}

	return registeredThreats[model]
end

function ThreatService.ReleaseThreat(threatId: string)
	for _, threatState in pairs(registeredThreats) do
		if threatState.Config.ThreatId == threatId then
			threatState.Released = true
			if threatState.State == "Dormant" then
				threatState.State = "Patrol"
			end
		end
	end
end

function ThreatService.GetThreatState(model: Model)
	return registeredThreats[model]
end

function ThreatService.ResetForRetry(_player: Player)
	for _, threatState in pairs(registeredThreats) do
		if threatState.Health > 0 then
			resetThreat(threatState)
			local playerState = services
				and services.PlayerStateService
				and services.PlayerStateService.GetState(_player)
			local wasReleased = playerState and playerState.Flags and playerState.Flags[GameFlags.THREAT_RELEASED] == true
			threatState.Released = wasReleased == true
			threatState.State = if threatState.Released then "Patrol" else "Dormant"
		end
	end
end

function ThreatService.ApplyDamage(targetInstance: Instance, damage: number)
	local threatState = registeredThreats[targetInstance]
	if not threatState and targetInstance:IsA("BasePart") then
		local model = targetInstance:FindFirstAncestorOfClass("Model")
		threatState = model and registeredThreats[model] or nil
	end
	if not threatState then
		return nil
	end

	threatState.Health = math.max(threatState.Health - damage, 0)
	if threatState.Health <= 0 then
		threatState.State = "Dead"
		local threatRoot = getThreatRoot(threatState.Model)
		if threatRoot then
			threatRoot.Color = Color3.fromRGB(130, 20, 20)
			threatRoot.Material = Enum.Material.Neon
		end
		RagdollUtils.RagdollModel(threatState.Model, Vector3.new(0, 12, -10))
	end

	return {
		DidHit = true,
		DidKill = threatState.Health <= 0,
		TargetType = "Threat",
		Position = threatState.Model:GetPivot().Position,
		Target = threatState.Model,
	}
end

return ThreatService
