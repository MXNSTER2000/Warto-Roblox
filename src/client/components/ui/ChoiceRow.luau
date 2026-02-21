local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local StepperButton = require(script.Parent.StepperButton)

local function ChoiceRow(props)
	return React.createElement("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
	}, {
		Label = React.createElement("TextLabel", {
			Text = props.Label,
			Size = UDim2.new(0.5, -10, 1, 0),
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
			Prev = React.createElement(StepperButton, {
				Text = "<",
				Position = UDim2.new(0, 10, 0.5, 0), -- Added left margin
				AnchorPoint = Vector2.new(0, 0.5),
				OnClick = props.OnPrev,
			}),

			ValueBox = React.createElement("Frame", {
				Size = UDim2.new(1, -120, 0, 28), -- Adjusted width for more spacing
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(15, 15, 15),
				BorderColor3 = Color3.fromRGB(60, 60, 60),
			}, {
				Value = React.createElement("TextLabel", {
					Text = props.Value,
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(220, 220, 220),
					TextSize = 15,
					Font = Enum.Font.Bodoni,
				}),
			}),

			Next = React.createElement(StepperButton, {
				Text = ">",
				Position = UDim2.new(1, -10, 0.5, 0), -- Added right margin
				AnchorPoint = Vector2.new(1, 0.5),
				OnClick = props.OnNext,
			}),
		}),
	})
end

return ChoiceRow
