local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.network.Remotes)

local SaveService = require(script.Parent.SaveService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local InventoryService = require(script.Parent.InventoryService)
local WeaponService = require(script.Parent.WeaponService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local InteractionService = require(script.Parent.InteractionService)
local ProceduralTargetService = require(script.Parent.Parent.components.Targets.ProceduralTargetService)
local ProceduralTestWorldService = require(script.Parent.ProceduralTestWorldService)
local ThreatService = require(script.Parent.ThreatService)

local ServiceRegistry = {}

local orderedServices = {
	{ Name = "SaveService", Module = SaveService },
	{ Name = "PlayerStateService", Module = PlayerStateService },
	{ Name = "InventoryService", Module = InventoryService },
	{ Name = "WeaponService", Module = WeaponService },
	{ Name = "ObjectiveService", Module = ObjectiveService },
	{ Name = "InteractionService", Module = InteractionService },
	{ Name = "ProceduralTargetService", Module = ProceduralTargetService },
	{ Name = "ProceduralTestWorldService", Module = ProceduralTestWorldService },
	{ Name = "ThreatService", Module = ThreatService },
}

local initializedServices = {}

function ServiceRegistry.GetServiceNames()
	local names = {}
	for _, entry in ipairs(orderedServices) do
		table.insert(names, entry.Name)
	end
	return names
end

function ServiceRegistry.Get(name: string)
	return initializedServices[name]
end

function ServiceRegistry.Init()
	Remotes.EnsureRuntime()

	for _, entry in ipairs(orderedServices) do
		if entry.Module.Init then
			entry.Module.Init(initializedServices)
		end
		initializedServices[entry.Name] = entry.Module
	end

	return initializedServices
end

return ServiceRegistry
