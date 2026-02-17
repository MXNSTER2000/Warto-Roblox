local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function PauseMenu(props)
	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 10,
	}, {
		-- Dark Overlay (Background)
		Overlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.5,
			ZIndex = 1,
		}),

		-- Menu Container (Foreground)
		Container = React.createElement("Frame", {
			Size = UDim2.fromScale(0.4, 0.6),
			Position = UDim2.fromScale(0.3, 0.2),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10), -- Darker gray/black
			BorderColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 2,
			ZIndex = 2,
		}, {
			Title = React.createElement("TextLabel", {
				Text = "PAUSED",
				Size = UDim2.fromScale(1, 0.2),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(200, 0, 0),
				TextScaled = true,
				Font = Enum.Font.Bodoni, -- Updated font
				ZIndex = 3,
			}),

			ResumeButton = React.createElement("TextButton", {
				Text = "RESUME",
				Size = UDim2.fromScale(0.6, 0.15),
				Position = UDim2.fromScale(0.2, 0.35),
				BackgroundColor3 = Color3.fromRGB(80, 0, 0), -- Darker red
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextScaled = true,
				Font = Enum.Font.Bodoni, -- Updated font
				ZIndex = 3,
				[React.Event.Activated] = props.onResume,
			}, {
				UICorner = React.createElement("UICorner", {
					CornerRadius = UDim.new(0, 0) -- Sharp corners for RE style
				})
			}),

			SettingsButton = React.createElement("TextButton", {
				Text = "OPTIONS", -- Changed to OPTIONS
				Size = UDim2.fromScale(0.6, 0.15),
				Position = UDim2.fromScale(0.2, 0.55),
				BackgroundColor3 = Color3.fromRGB(80, 0, 0),
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextScaled = true,
				Font = Enum.Font.Bodoni, -- Updated font
				ZIndex = 3,
				[React.Event.Activated] = props.onSettings,
			}, {
				UICorner = React.createElement("UICorner", {
					CornerRadius = UDim.new(0, 0)
				})
			}),

			QuitButton = React.createElement("TextButton", {
				Text = "EXIT TO MENU", -- Changed to EXIT
				Size = UDim2.fromScale(0.6, 0.15),
				Position = UDim2.fromScale(0.2, 0.75),
				BackgroundColor3 = Color3.fromRGB(80, 0, 0),
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextScaled = true,
				Font = Enum.Font.Bodoni, -- Updated font
				ZIndex = 3,
				[React.Event.Activated] = props.onQuit,
			}, {
				UICorner = React.createElement("UICorner", {
					CornerRadius = UDim.new(0, 0)
				})
			}),
		})
	})
end

return PauseMenu
