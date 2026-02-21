local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function MenuStyledText(props)
	local textColor = props.TextColor3 or Color3.fromRGB(180, 180, 180)
	local textTransparency = props.TextTransparency or 0
	local textXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local shadowTransparency = props.ShadowTransparency or 0.5
	local zIndex = props.ZIndex or 1
	local anchorPoint = props.AnchorPoint or Vector2.new(0, 0)

	return React.createElement("Frame", {
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = anchorPoint,
		BackgroundTransparency = 1,
		ClipsDescendants = false, -- Essential for offset DropShadows to not clip
		ZIndex = zIndex,
	}, {
		-- Heavy Drop Shadow (Dark depth)
		Shadow = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(0, 0, 0),
			TextTransparency = shadowTransparency,
			TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = textXAlignment,
			ZIndex = zIndex,
		}),

		-- Main Face
		Main = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			TextColor3 = textColor,
			TextTransparency = textTransparency,
			TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = textXAlignment,
			ZIndex = zIndex + 1,
		}),
	})
end

return MenuStyledText
