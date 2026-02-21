local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function ToggleRow(props)
	local isHovered, setHovered = React.useState(false)

	return React.createElement("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
	}, {
		Label = React.createElement("TextLabel", {
			Text = props.Label,
			Size = UDim2.new(0.5, -10, 1, 0), -- Standardized width
			Position = UDim2.fromOffset(10, 0),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			TextSize = 16,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Control = React.createElement("Frame", {
			Size = UDim2.new(0.5, -20, 1, 0),
			Position = UDim2.new(0.5, 10, 0, 0),
			BackgroundTransparency = 1,
		}, {
			-- Centered Toggle Button
			ToggleBtn = React.createElement("TextButton", {
				Text = props.Value and "ENABLED" or "DISABLED",
				Size = UDim2.fromOffset(120, 32), -- Slightly narrower width for compactness
				Position = UDim2.fromScale(0.5, 0.5), -- PERFECT CENTER
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = props.Value and Color3.fromRGB(120, 20, 20) or Color3.fromRGB(25, 25, 25),
				BorderColor3 = isHovered and Color3.fromRGB(180, 50, 50) or Color3.fromRGB(60, 60, 60),
				TextColor3 = props.Value and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(120, 120, 120),
				TextSize = 14,
				Font = Enum.Font.Bodoni,
				AutoButtonColor = false,
				[React.Event.MouseEnter] = function()
					setHovered(true)
				end,
				[React.Event.MouseLeave] = function()
					setHovered(false)
				end,
				[React.Event.Activated] = props.OnToggle,
			}),
		}),
	})
end

return ToggleRow
