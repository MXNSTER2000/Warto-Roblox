local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function Credits(props)
	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BorderSizePixel = 0,
	}, {
		-- Header Line
		HeaderLine = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.fromScale(0, 0.15),
			BackgroundColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
		}),

		Title = React.createElement("TextLabel", {
			Text = "STAFF",
			Size = UDim2.fromScale(0.4, 0.1),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.95, 0.03),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),

		Content = React.createElement("Frame", {
			Size = UDim2.fromScale(0.6, 0.7),
			Position = UDim2.fromScale(0.2, 0.2),
			BackgroundTransparency = 1,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 30),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),

			Developer = React.createElement("TextLabel", {
				Text = "DEVELOPER\nMalik Mauludie",
				Size = UDim2.new(1, 0, 0, 80),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(180, 180, 180),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				RichText = true,
			}),
			GameDesigner = React.createElement("TextLabel", {
				Text = "GAME DESIGNER\nIrfan Nugraha",
				Size = UDim2.new(1, 0, 0, 80),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(180, 180, 180),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				RichText = true,
			}),
			SoundDesigner = React.createElement("TextLabel", {
				Text = "SOUND DESIGNER\nRendi",
				Size = UDim2.new(1, 0, 0, 80),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(180, 180, 180),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				RichText = true,
			}),
		}),

		BackButton = React.createElement("TextButton", {
			Text = "BACK",
			Size = UDim2.fromScale(0.15, 0.08),
			Position = UDim2.fromScale(0.05, 0.9),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(150, 150, 150),
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
			[React.Event.Activated] = props.onClose,
		}),
	})
end

return Credits
