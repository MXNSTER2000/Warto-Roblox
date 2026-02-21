local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function SectionTitle(props)
	return React.createElement("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
	}, {
		Label = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.new(1, 0, 0, 30),
			Position = UDim2.new(0, 10, 0.5, 0), -- Added left padding
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(180, 30, 30),
			TextSize = 22,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Line = React.createElement("Frame", {
			Size = UDim2.new(1, -20, 0, 1),
			Position = UDim2.new(0.5, 0, 1, -2),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromRGB(60, 10, 10),
			BorderSizePixel = 0,
		}),
	})
end

return SectionTitle
