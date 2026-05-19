local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local Signal = require(Packages.signal)

return {
	FireRequested = Signal.new(),
	ReloadRequested = Signal.new(),
	WeaponActionRequested = Signal.new(),
}
