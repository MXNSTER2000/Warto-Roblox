local SpecRunner = {}

function SpecRunner.run(specModule, dependency)
	for _, case in ipairs(require(specModule)) do
		case.run(dependency)
	end

	return true
end

return SpecRunner
