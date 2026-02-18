local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local FlashlightController = {}

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local flashlight = nil
local isOn = false

local function createFlashlight()
	if not character then
		return
	end

	local head = character:WaitForChild("Head", 10)
	if not head then
		return
	end

	flashlight = Instance.new("SpotLight")
	flashlight.Name = "Flashlight"
	flashlight.Brightness = 2
	flashlight.Range = 60
	flashlight.Angle = 90
	flashlight.Face = Enum.NormalId.Front
	flashlight.Color = Color3.fromRGB(255, 255, 240) -- Slightly warm/yellow
	flashlight.Enabled = false
	flashlight.Parent = head
end

local function toggleFlashlight()
	if not flashlight then
		createFlashlight()
	end

	if flashlight then
		isOn = not isOn
		flashlight.Enabled = isOn

		-- Optional: Play click sound here
	end
end

function FlashlightController.Toggle()
	toggleFlashlight()
end

function FlashlightController.Start()
	player.CharacterAdded:Connect(function(newCharacter)
		character = newCharacter
		isOn = false -- Reset state on respawn
		createFlashlight()
	end)

	-- Initial setup if character already exists
	if character then
		createFlashlight()
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end

		if input.KeyCode == Enum.KeyCode.F then
			toggleFlashlight()
		end
	end)
end

return FlashlightController
