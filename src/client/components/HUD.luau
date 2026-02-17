local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function HUD()
	-- Mock State (In a real game, these would come from props or a controller store)
	local health = 0.75 -- 75%
	local stamina = 1.0 -- 100%
	local battery = 0.85 -- 85%
	local objective = "Find the fuse for the generator."
	local showCrosshair = false

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, {
		-- Dynamic Vignette (Health Indication)
		DamageOverlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(50, 0, 0),
			BackgroundTransparency = 0.8 + (health * 0.2), -- Fades out as health increases
			Visible = health < 1,
			ZIndex = 0,
		}, {
			-- Optional: Gradient to make it a vignette
			UIGradient = React.createElement("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.4, 1),
					NumberSequenceKeypoint.new(0.6, 1),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}),
		}),

		-- Objective UI (Top Right)
		ObjectivePanel = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.98, 0.04),
			Size = UDim2.fromScale(0.25, 0.08),
			BackgroundTransparency = 1,
		}, {
			Header = React.createElement("TextLabel", {
				Text = "CURRENT OBJECTIVE",
				Size = UDim2.fromScale(1, 0.3),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(200, 50, 50), -- Dull Red
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
			Content = React.createElement("TextLabel", {
				Text = objective,
				Size = UDim2.fromScale(1, 0.5),
				Position = UDim2.fromScale(0, 0.35),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextScaled = true,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTransparency = 0.1,
			}),
		}),

		-- Player Status (Bottom Left)
		StatusPanel = React.createElement("Frame", {
			Position = UDim2.fromScale(0.02, 0.92),
			Size = UDim2.fromScale(0.15, 0.05),
			BackgroundTransparency = 1,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
			}),

			-- Health Bar
			HealthContainer = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, 6),
				BackgroundColor3 = Color3.fromRGB(20, 0, 0),
				BorderSizePixel = 0,
				LayoutOrder = 1,
			}, {
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(health, 1),
					BackgroundColor3 = Color3.fromRGB(160, 20, 20),
					BorderSizePixel = 0,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 2) }),
				}),
				UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 2) }),
			}),

			-- Stamina Bar (Visible only if not full, for demo we show it slightly transparent)
			StaminaContainer = React.createElement("Frame", {
				Size = UDim2.new(0.8, 0, 0, 4),
				BackgroundColor3 = Color3.fromRGB(20, 20, 20),
				BorderSizePixel = 0,
				BackgroundTransparency = 0.2,
				LayoutOrder = 2,
			}, {
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(stamina, 1),
					BackgroundColor3 = Color3.fromRGB(200, 200, 200),
					BorderSizePixel = 0,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 2) }),
				}),
				UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 2) }),
			}),
		}),

		-- Tools / Battery (Bottom Right)
		ToolsPanel = React.createElement("Frame", {
			Position = UDim2.fromScale(0.85, 0.9),
			Size = UDim2.fromScale(0.13, 0.07),
			BackgroundTransparency = 1,
		}, {
			BatteryLabel = React.createElement("TextLabel", {
				Text = "FLASHLIGHT",
				Size = UDim2.fromScale(1, 0.3),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(150, 150, 150),
				TextScaled = true,
				Font = Enum.Font.Oswald,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),

			BatteryBar = React.createElement("Frame", {
				Size = UDim2.fromScale(0.4, 0.15),
				Position = UDim2.fromScale(0.6, 0.4),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 1,
				BorderColor3 = Color3.fromRGB(80, 80, 80),
			}, {
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(battery, 1),
					BackgroundColor3 = Color3.fromRGB(255, 230, 150), -- Pale yellow light color
					BorderSizePixel = 0,
				}),
			}),
		}),

		-- Crosshair
		Crosshair = showCrosshair and React.createElement("Frame", {
			Size = UDim2.fromOffset(4, 4),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
		}, {
			UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		}),

		-- Interaction Prompt (Hidden by default, but defined structure)
		InteractionPrompt = React.createElement("Frame", {
			Size = UDim2.fromScale(0.3, 0.05),
			Position = UDim2.fromScale(0.5, 0.65),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Visible = false, -- Logic to show this would be added later
		}, {
			Text = React.createElement("TextLabel", {
				Text = "[E] OPEN DOOR",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				Font = Enum.Font.Gotham,
				TextStrokeTransparency = 0.5,
			}),
		}),
	})
end

return HUD
