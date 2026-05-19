local RagdollUtils = require(script.Parent.Parent.Parent.utils.RagdollUtils)

local ProceduralTargetService = {}

local registeredTargets: { [Instance]: any } = {}

local function registerTargetModel(model: Model, state)
	registeredTargets[model] = state
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			registeredTargets[descendant] = state
		end
	end
end

local function getTargetState(instance: Instance?): any
	if not instance then
		return nil
	end
	if typeof(instance) ~= "Instance" then
		return nil
	end
	if registeredTargets[instance] then
		return registeredTargets[instance]
	end

	local model = instance:FindFirstAncestorOfClass("Model")
	if model and registeredTargets[model] then
		return registeredTargets[model]
	end

	return nil
end

local function tintTarget(model: Model, color: Color3)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name ~= "HumanoidRootPart" then
			descendant.Color = color
		end
	end
end

function ProceduralTargetService.Init()
	table.clear(registeredTargets)
end

function ProceduralTargetService.CreateTarget(parent: Instance, config)
	local model = RagdollUtils.CreateSimpleRig(parent, {
		Name = config.Name,
		Position = config.Position,
		PrimaryColor = config.Color or Color3.fromRGB(110, 110, 110),
		AccentColor = config.AccentColor or Color3.fromRGB(155, 150, 140),
	})

	local state = {
		Model = model,
		Health = config.Health or 100,
		MaxHealth = config.Health or 100,
	}

	model:SetAttribute("WeaponTarget", true)
	model:SetAttribute("Health", state.Health)
	model:SetAttribute("MaxHealth", state.MaxHealth)
	registerTargetModel(model, state)
	return model
end

function ProceduralTargetService.IsRegisteredTarget(instance: Instance)
	if getTargetState(instance) then
		return instance
	end
	return nil
end

function ProceduralTargetService.ApplyDamage(targetInstance: Instance, damage: number)
	local state = getTargetState(targetInstance)
	if not state then
		return nil
	end

	state.Health = math.max(state.Health - damage, 0)
	state.Model:SetAttribute("Health", state.Health)
	local hitPosition = state.Model.PrimaryPart and state.Model.PrimaryPart.Position or state.Model:GetPivot().Position

	if state.Health <= 0 then
		tintTarget(state.Model, Color3.fromRGB(255, 95, 95))
		RagdollUtils.RagdollModel(state.Model, Vector3.new(0, 10, -8))
	else
		tintTarget(state.Model, Color3.fromRGB(255, 185, 185))
		task.delay(0.08, function()
			if state.Model.Parent and state.Health > 0 then
				tintTarget(state.Model, Color3.fromRGB(110, 110, 110))
			end
		end)
	end

	return {
		DidHit = true,
		DidKill = state.Health <= 0,
		TargetType = "Target",
		Position = hitPosition,
		Target = state.Model,
	}
end

return ProceduralTargetService
