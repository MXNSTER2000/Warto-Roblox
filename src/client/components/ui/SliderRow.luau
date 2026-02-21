local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local StepperButton = require(script.Parent.StepperButton)

local function clamp(value, minValue, maxValue)
	return math.max(minValue, math.min(maxValue, value))
end

local function SliderRow(props)
	local fillAlpha = clamp((props.Value - props.Min) / (props.Max - props.Min), 0, 1)
	local valueText = tostring(props.Value) .. (props.Suffix or "")

	return React.createElement("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
	}, {
		Label = React.createElement("TextLabel", {
			Text = props.Label,
			Size = UDim2.new(0.5, -10, 1, 0), -- Width 50%
			Position = UDim2.fromOffset(10, 0), -- Padding Left
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			TextSize = 16,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Control = React.createElement("Frame", {
			Size = UDim2.new(0.5, -20, 1, 0), -- Width 50% minus padding
			Position = UDim2.new(0.5, 10, 0, 0), -- Start at 50%
			BackgroundTransparency = 1,
		}, {
			Minus = React.createElement(StepperButton, {
				Text = "-",
				Position = UDim2.new(0, 10, 0.5, 0), -- Added left margin
				AnchorPoint = Vector2.new(0, 0.5),
				OnClick = props.OnDec,
			}),

			ValueBox = React.createElement("Frame", {
				Size = UDim2.new(1, -120, 0, 28), -- Adjusted width for more spacing
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(12, 12, 12),
				BorderColor3 = Color3.fromRGB(50, 50, 50),
			}, {
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(fillAlpha, 1),
					BackgroundColor3 = Color3.fromRGB(140, 20, 20),
					BorderSizePixel = 0,
				}, {
					Gradient = React.createElement("UIGradient", {
						Rotation = 90,
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
							ColorSequenceKeypoint.new(1, Color3.new(0.7, 0.7, 0.7)),
						}),
					}),
				}),
				Value = React.createElement("TextLabel", {
					Text = valueText,
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextSize = 14,
					Font = Enum.Font.Bodoni,
					ZIndex = 2,
					TextStrokeTransparency = 0.5,
				}),
			}),

			Plus = React.createElement(StepperButton, {
				Text = "+",
				Position = UDim2.new(1, -10, 0.5, 0), -- Added right margin
				AnchorPoint = Vector2.new(1, 0.5),
				OnClick = props.OnInc,
			}),
		}),
	})
end

return SliderRow
