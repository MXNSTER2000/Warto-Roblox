local ProceduralTargetService = {}

local registeredTargets: { [BasePart]: true } = {}

local function resolveTargetPart(instance: Instance?): BasePart?
	if not instance then
		return nil
	end

	if instance:IsA("BasePart") and registeredTargets[instance] then
		return instance
	end

	local candidate = instance:FindFirstAncestorWhichIsA("BasePart")
	if candidate and registeredTargets[candidate] then
		return candidate
	end

	return nil
end

function ProceduralTargetService.Init()
	table.clear(registeredTargets)
end

function ProceduralTargetService.CreateTarget(parent: Instance, config)
	local target = Instance.new("Part")
	target.Name = config.Name
	target.Size = config.Size or Vector3.new(3, 5, 1)
	target.Position = config.Position
	target.Anchored = true
	target.CanCollide = true
	target.Material = config.Material or Enum.Material.Metal
	target.Color = config.Color or Color3.fromRGB(110, 110, 110)
	target.TopSurface = Enum.SurfaceType.Smooth
	target.BottomSurface = Enum.SurfaceType.Smooth
	target:SetAttribute("WeaponTarget", true)
	target:SetAttribute("Health", config.Health or 100)
	target:SetAttribute("MaxHealth", config.Health or 100)
	target.Parent = parent
	registeredTargets[target] = true
	return target
end

function ProceduralTargetService.IsRegisteredTarget(instance: Instance)
	return resolveTargetPart(instance)
end

function ProceduralTargetService.ApplyDamage(targetPart: BasePart, damage: number)
	local resolvedTarget = resolveTargetPart(targetPart)
	if not resolvedTarget then
		return nil
	end

	local currentHealth = resolvedTarget:GetAttribute("Health") or 0
	local nextHealth = math.max(currentHealth - damage, 0)
	resolvedTarget:SetAttribute("Health", nextHealth)

	if nextHealth <= 0 then
		resolvedTarget.Material = Enum.Material.Neon
		resolvedTarget.Color = Color3.fromRGB(255, 80, 80)
	else
		resolvedTarget.Color = Color3.fromRGB(255, 185, 185)
		task.delay(0.08, function()
			if resolvedTarget.Parent and (resolvedTarget:GetAttribute("Health") or 0) > 0 then
				resolvedTarget.Color = Color3.fromRGB(110, 110, 110)
			end
		end)
	end

	return {
		DidHit = true,
		DidKill = nextHealth <= 0,
		TargetType = "Target",
		Position = resolvedTarget.Position,
		Target = resolvedTarget,
	}
end

return ProceduralTargetService
