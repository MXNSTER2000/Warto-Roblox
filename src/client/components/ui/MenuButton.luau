local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function MenuButton(props)
	local isHovered, setIsHovered = React.useState(false)

	return React.createElement("TextButton", {
		Text = "", -- Hit-box only ensures flawless inner layer rendering
		Size = props.Size or UDim2.new(1, 0, 0, 40),
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		LayoutOrder = props.LayoutOrder,
		ZIndex = props.ZIndex or 1,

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

		-- Heavy Drop Shadow (Dark depth)
		Shadow = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(0, 0, 0),
			TextTransparency = 0.4,
			TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = props.ZIndex or 1,
		}),

		-- Highlight Bevel (Top-Left Light Edge)
		Highlight = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(-1, -1),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(220, 220, 220),
			TextTransparency = isHovered and 0.4 or 0.6,
			TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = (props.ZIndex or 1) + 1,
		}),

		-- Main Face
		Main = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			TextColor3 = isHovered and Color3.fromRGB(220, 20, 20) or Color3.fromRGB(160, 160, 160),
			TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = (props.ZIndex or 1) + 2,
		}),
	})
end

return MenuButton
