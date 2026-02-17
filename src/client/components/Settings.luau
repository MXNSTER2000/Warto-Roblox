local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function Settings(props)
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
			Text = "OPTIONS",
			Size = UDim2.fromScale(0.4, 0.1),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.95, 0.03),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),

		ScrollingFrame = React.createElement("ScrollingFrame", {
			Size = UDim2.fromScale(0.9, 0.7),
			Position = UDim2.fromScale(0.05, 0.2),
			BackgroundTransparency = 1,
			CanvasSize = UDim2.fromScale(0, 1.5),
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 20),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			-- Volume Setting
			VolumeSetting = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, 60),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
			}, {
				Label = React.createElement("TextLabel", {
					Text = "MASTER VOLUME",
					Size = UDim2.fromScale(0.4, 0.5),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(180, 180, 180),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),

				-- Simple visual slider representation
				SliderTrack = React.createElement("Frame", {
					Size = UDim2.fromScale(0.5, 0.1),
					Position = UDim2.fromScale(0.45, 0.25),
					BackgroundColor3 = Color3.fromRGB(50, 50, 50),
					BorderSizePixel = 0,
				}, {
					Fill = React.createElement("Frame", {
						Size = UDim2.fromScale(0.7, 1), -- 70% volume
						BackgroundColor3 = Color3.fromRGB(150, 0, 0),
						BorderSizePixel = 0,
					}),
				}),
			}),

			-- Graphics Setting
			GraphicsSetting = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, 60),
				BackgroundTransparency = 1,
				LayoutOrder = 2,
			}, {
				Label = React.createElement("TextLabel", {
					Text = "SHADOW QUALITY",
					Size = UDim2.fromScale(0.4, 0.5),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(180, 180, 180),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),

				Toggle = React.createElement("TextButton", {
					Text = "HIGH",
					Size = UDim2.fromScale(0.2, 0.6),
					Position = UDim2.fromScale(0.45, 0),
					BackgroundColor3 = Color3.fromRGB(20, 20, 20),
					BorderColor3 = Color3.fromRGB(100, 100, 100),
					TextColor3 = Color3.fromRGB(200, 200, 200),
					Font = Enum.Font.SourceSans,
					TextScaled = true,
				}),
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

return Settings
