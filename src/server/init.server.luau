local ServiceRegistry = require(script.services.ServiceRegistry)

local ok, servicesOrError = pcall(function()
	return ServiceRegistry.Init()
end)

if not ok then
	error(`Server bootstrap failed: {servicesOrError}`)
end

for _, serviceName in ipairs(ServiceRegistry.GetServiceNames()) do
	print(`[Server] Initialized {serviceName}`)
end
