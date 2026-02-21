local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function StepperButton(props)
	local isHovered, setHovered = React.useState(false)

	return React.createElement("TextButton", {
		Text = props.Text,
		Size = UDim2.fromOffset(32, 32),
		Position = props.Position,
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0.5),
		BackgroundColor3 = isHovered and Color3.fromRGB(40, 40, 40) or Color3.fromRGB(20, 20, 20),
		BorderColor3 = isHovered and Color3.fromRGB(160, 20, 20) or Color3.fromRGB(60, 60, 60),
		TextColor3 = isHovered and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180),
		TextSize = 18,
		Font = Enum.Font.Bodoni,
		AutoButtonColor = false,
		[React.Event.MouseEnter] = function()
			setHovered(true)
		end,
		[React.Event.MouseLeave] = function()
			setHovered(false)
		end,
		[React.Event.Activated] = props.OnClick,
	})
end

return StepperButton
