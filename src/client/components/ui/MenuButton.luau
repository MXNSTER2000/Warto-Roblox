local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function MenuButton(props)
	local isHovered, setIsHovered = React.useState(false)

	return React.createElement("TextButton", {
		Text = props.Text,
		Size = props.Size or UDim2.new(1, 0, 0, 40),
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		BackgroundTransparency = 1,
		TextColor3 = isHovered and Color3.fromRGB(200, 0, 0) or Color3.fromRGB(180, 180, 180),
		TextScaled = true,
		Font = Enum.Font.Bodoni,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = props.LayoutOrder,

		[React.Event.MouseEnter] = function()
			setIsHovered(true)
		end,
		[React.Event.MouseLeave] = function()
			setIsHovered(false)
		end,
		[React.Event.Activated] = props.OnClick,
	}, {

		Glow = isHovered and React.createElement("Frame", {
			Size = UDim2.new(0, 4, 1, 0),
			Position = UDim2.fromOffset(-10, 0),
			BackgroundColor3 = Color3.fromRGB(200, 0, 0),
			BorderSizePixel = 0,
		}),

		Shadow = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(0, 0, 0),
			TextTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 0,
		}),
	})
end

return MenuButton
