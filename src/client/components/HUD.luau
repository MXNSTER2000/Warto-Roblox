local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local UserInputService = game:GetService("UserInputService")
local FlashlightController = require(script.Parent.Parent.controllers.FlashlightController)

local function HUD()
	-- Mock State
	local health = 0.75 -- 75%
	local stamina = 1.0 -- 100%
	local battery = 0.85 -- 85%
	local objective = "Find the fuse for the generator."
	local showCrosshair = false

	-- Mobile Detection State
	local isMobile, setIsMobile = React.useState(false)

	React.useEffect(function()
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			setIsMobile(true)
		end
	end, {})

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, {
		-- Dynamic Vignette (Health Indication)
		DamageOverlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(50, 0, 0),
			BackgroundTransparency = 0.8 + (health * 0.2),
			Visible = health < 1,
			ZIndex = 0,
		}, {
			UIGradient = React.createElement("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.4, 1),
					NumberSequenceKeypoint.new(0.6, 1),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}),
		}),

		-- Objective UI (Top Right - Scaled for Mobile)
		ObjectivePanel = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = isMobile and UDim2.fromScale(0.95, 0.08) or UDim2.fromScale(0.98, 0.04),
			Size = isMobile and UDim2.fromScale(0.4, 0.1) or UDim2.fromScale(0.25, 0.08),
			BackgroundTransparency = 1,
		}, {
			Header = React.createElement("TextLabel", {
				Text = "CURRENT OBJECTIVE",
				Size = UDim2.fromScale(1, 0.3),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(200, 50, 50),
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

		-- Player Status (Top Left for Mobile to clear thumb area, Bottom Left for PC)
		StatusPanel = React.createElement("Frame", {
			Position = isMobile and UDim2.fromScale(0.05, 0.08) or UDim2.fromScale(0.02, 0.92),
			Size = isMobile and UDim2.fromScale(0.25, 0.08) or UDim2.fromScale(0.15, 0.05),
			BackgroundTransparency = 1,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = isMobile and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom,
			}),

			-- Health Bar
			HealthContainer = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, isMobile and 10 or 6), -- Thicker on mobile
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

			-- Stamina Bar
			StaminaContainer = React.createElement("Frame", {
				Size = UDim2.new(0.8, 0, 0, isMobile and 6 or 4), -- Thicker on mobile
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

		-- Tools / Battery (PC Only: Bottom Right)
		-- On mobile, battery will be near the toggle button
		ToolsPanel = not isMobile and React.createElement("Frame", {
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
		
		-- Mobile Controls Container
		MobileControls = isMobile and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			-- Visual Analog Stick (Left Thumb)
			JoystickArea = React.createElement("Frame", {
				Size = UDim2.fromScale(0.2, 0.35), -- Roughly 1/5th screen width
				Position = UDim2.fromScale(0.1, 0.6),
				BackgroundTransparency = 1,
			}, {
				OuterRing = React.createElement("Frame", {
					Size = UDim2.fromOffset(120, 120),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.6,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.5,
						Thickness = 2,
					}),
					-- Inner Knob (Visual only, centered)
					Knob = React.createElement("Frame", {
						Size = UDim2.fromScale(0.4, 0.4),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						BackgroundTransparency = 0.5,
					}, {
						UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) })
					})
				})
			}),

			-- Action Buttons Area (Right Thumb)
			ActionButtons = React.createElement("Frame", {
				Size = UDim2.fromScale(0.3, 0.4),
				Position = UDim2.fromScale(0.65, 0.55),
				BackgroundTransparency = 1,
			}, {
				-- Interact Button (Big, Primary action)
				InteractBtn = React.createElement("TextButton", {
					Text = "E", -- Icon placeholder
					Size = UDim2.fromOffset(80, 80),
					Position = UDim2.fromScale(0.1, 0.3),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextScaled = true,
					Font = Enum.Font.Oswald,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.3,
						Thickness = 2,
					}),
					Label = React.createElement("TextLabel", {
						Text = "INTERACT",
						Size = UDim2.fromScale(1, 0.3),
						Position = UDim2.fromScale(0, -0.4),
						BackgroundTransparency = 1,
						TextColor3 = Color3.fromRGB(200, 200, 200),
						TextScaled = true,
						Font = Enum.Font.RobotoMono,
					})
				}),

				-- Jump Button (Bottom Right)
				JumpBtn = React.createElement("TextButton", {
					Text = "▲", -- Jump icon placeholder
					Size = UDim2.fromOffset(70, 70),
					Position = UDim2.fromScale(0.6, 0.5), -- Offset to the right/down
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextScaled = true,
					Font = Enum.Font.Oswald,
					[React.Event.Activated] = function()
						local player = game.Players.LocalPlayer
						if player and player.Character then
							local humanoid = player.Character:FindFirstChild("Humanoid")
							if humanoid then
								humanoid.Jump = true
							end
						end
					end,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.3,
						Thickness = 2,
					})
				}),

				-- Flashlight Toggle (Top Center relative to thumb arc)
				FlashlightBtn = React.createElement("TextButton", {
					Text = "🔦", -- Flashlight icon placeholder
					Size = UDim2.fromOffset(50, 50),
					Position = UDim2.fromScale(0.5, -0.1), -- Above jump/interact
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 230, 150),
					TextScaled = true,
					Font = Enum.Font.Oswald,
					[React.Event.Activated] = function()
						FlashlightController.Toggle()
					end,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(255, 230, 150),
						Transparency = 0.3,
						Thickness = 2,
					}),
					-- Battery Indicator (Mini)
					BatteryLevel = React.createElement("Frame", {
						Size = UDim2.fromScale(0.8, 0.1),
						Position = UDim2.fromScale(0.1, 1.1),
						BackgroundColor3 = Color3.fromRGB(50, 50, 50),
						BorderSizePixel = 0,
					}, {
						Fill = React.createElement("Frame", {
							Size = UDim2.fromScale(battery, 1),
							BackgroundColor3 = Color3.fromRGB(255, 230, 150),
							BorderSizePixel = 0,
						})
					})
				})
			})
		}),

		-- Crosshair (Visible on both if enabled)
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

		-- PC Interaction Prompt (PC Only)
		InteractionPrompt = not isMobile and React.createElement("Frame", {
			Size = UDim2.fromScale(0.3, 0.05),
			Position = UDim2.fromScale(0.5, 0.65),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Visible = false,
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
