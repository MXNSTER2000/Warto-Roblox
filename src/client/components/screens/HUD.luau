local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local UserInputService = game:GetService("UserInputService")
local FlashlightController = require(script.Parent.Parent.Parent.controllers.FlashlightController)
local CameraModeController = require(script.Parent.Parent.Parent.controllers.CameraModeController)
local InventoryScreen = require(script.Parent.Parent.ui.Inventory.InventoryScreen)

-- Mobile Controls Layout
local MobileControlsLayout = {
	ClusterPosition = UDim2.fromScale(1.1, 1),
	ClusterSize = UDim2.fromOffset(250, 250),

	InteractButton = {
		Position = UDim2.fromScale(0.3, 0.4),
		Size = UDim2.fromOffset(60, 60),
	},

	FlashlightButton = {
		Position = UDim2.fromScale(0.1, 0.7),
		Size = UDim2.fromOffset(60, 60),
	},

	CameraButton = {
		Position = UDim2.fromScale(0.55, 0.08),
		Size = UDim2.fromOffset(52, 52),
	},

	InventoryButton = {
		Position = UDim2.fromScale(0.75, 0.35),
		Size = UDim2.fromOffset(52, 52),
	},
}

local function HUD()
	local player = Players.LocalPlayer

	-- Mock State
	local health = 1 -- 100%
	local stamina = 1.0 -- 100%
	local battery = 0.85 -- 85%
	local objective = "Find the fuse for the generator."
	local showCrosshair = true

	-- UI State
	local isInventoryOpen, setIsInventoryOpen = React.useState(false)

	-- Mobile Detection State
	local isMobile, setIsMobile = React.useState(false)
	local isFirstPerson, setIsFirstPerson = React.useState(player.CameraMode == Enum.CameraMode.LockFirstPerson)

	React.useEffect(function()
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			setIsMobile(true)
		end
	end, {})

	React.useEffect(function()
		local connection = player:GetPropertyChangedSignal("CameraMode"):Connect(function()
			setIsFirstPerson(player.CameraMode == Enum.CameraMode.LockFirstPerson)
		end)

		return function()
			connection:Disconnect()
		end
	end, {})

	-- PC Input Binding (I/O Sink & Inventory Toggle)
	React.useEffect(function()
		local function handleInput(actionName, inputState, _inputObject)
			if actionName == "ToggleInventory" and inputState == Enum.UserInputState.Begin then
				setIsInventoryOpen(function(prev)
					return not prev
				end)
				return Enum.ContextActionResult.Sink
			elseif actionName == "DisableZoom" then
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end

		-- Bind 'I' for Inventory (Sinks Zoom In)
		ContextActionService:BindAction("ToggleInventory", handleInput, false, Enum.KeyCode.I)
		-- Bind 'O' just to Sink Zoom Out
		ContextActionService:BindAction("DisableZoom", handleInput, false, Enum.KeyCode.O)

		return function()
			ContextActionService:UnbindAction("ToggleInventory")
			ContextActionService:UnbindAction("DisableZoom")
		end
	end, {})

	local function toggleCameraMode()
		CameraModeController.Toggle()
		setIsFirstPerson(function(v)
			return not v
		end)
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, {
		-- Dynamic Vignette (Health Indication)
		DamageOverlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1.2, 1.2), -- Scale up to ensure full coverage
			Position = UDim2.fromScale(-0.1, -0.1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0), -- Black base for vignette
			BackgroundTransparency = 1,
			Visible = health < 1,
			ZIndex = 0,
		}, {
			-- Vignette Image (Simulated with Gradient for now, better with ImageLabel)
			VignetteImage = React.createElement("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = "rbxassetid://0", -- Placeholder for actual vignette texture
				ImageColor3 = Color3.fromRGB(255, 0, 0),
				ImageTransparency = 0.5 + (health * 0.5), -- Fades out as health increases
			}, {
				-- Fallback Gradient if image fails or is empty
				UIGradient = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.2, 0.5), -- Dark corners
						NumberSequenceKeypoint.new(1, 0), -- Clear center? Inverted...
						-- Actually vignette needs dark corners.
						-- Gradient on ImageColor3 affects visibility.
						-- Let's stick to a Frame with a hole punch if possible, but UIGradient is easier.
						-- Radial gradient: Center (1 transparency) -> Edges (0 transparency)
					}),
					Rotation = 90, -- Rotate to try and cover corners better if linear
				}),
			}),

			-- Red Pulse Overlay
			Pulse = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(150, 0, 0),
				BackgroundTransparency = 0.8 + (health * 0.2),
				BorderSizePixel = 0,
			}),
		}),

		-- Objective UI (Top Right - Scaled for Mobile)
		ObjectivePanel = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = isMobile and UDim2.fromScale(0.95, 0.08) or UDim2.fromScale(0.98, 0.04),
			Size = isMobile and UDim2.fromScale(0.4, 0.1) or UDim2.fromScale(0.25, 0.08),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen,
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

		-- Player Status (Unified for Mobile & PC - Bottom Left)
		StatusPanel = React.createElement("Frame", {
			Position = isMobile and UDim2.fromScale(0.05, 0.05) or UDim2.fromScale(0.02, 0.92), -- Top-Left on Mobile (Clears Thumb), Bottom-Left on PC
			Size = isMobile and UDim2.fromScale(0.25, 0.08) or UDim2.fromScale(0.15, 0.05),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = isMobile and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom,
			}),

			-- Health Bar
			HealthContainer = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, isMobile and 12 or 6), -- Thicker on mobile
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
				Size = UDim2.new(0.8, 0, 0, isMobile and 8 or 4), -- Thicker on mobile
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

		-- PC Only Tools Panel (Bottom Right)
		ToolsPanel = (not isMobile and not isInventoryOpen) and React.createElement("Frame", {
			Position = UDim2.fromScale(0.82, 0.80), -- Moved up slightly to fit more
			Size = UDim2.fromScale(0.16, 0.18), -- Increased height
			BackgroundTransparency = 1,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 5),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
			}),

			-- Row 1: Flashlight
			FlashlightRow = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.25),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
			}, {
				Label = React.createElement("TextLabel", {
					Text = "FLASHLIGHT",
					Size = UDim2.fromScale(0.4, 1),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(150, 150, 150),
					TextScaled = true,
					Font = Enum.Font.Oswald,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Bar = React.createElement("Frame", {
					Size = UDim2.fromScale(0.5, 0.6),
					Position = UDim2.fromScale(0.5, 0.2),
					BackgroundColor3 = Color3.fromRGB(30, 30, 30),
					BorderSizePixel = 1,
					BorderColor3 = Color3.fromRGB(80, 80, 80),
				}, {
					Fill = React.createElement("Frame", {
						Size = UDim2.fromScale(battery, 1),
						BackgroundColor3 = Color3.fromRGB(255, 230, 150),
						BorderSizePixel = 0,
					}),
				}),
			}),

			-- Row 2: Camera
			CameraRow = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.25),
				BackgroundTransparency = 1,
				LayoutOrder = 2,
			}, {
				Label = React.createElement("TextLabel", {
					Text = "CAMERA",
					Size = UDim2.fromScale(0.4, 1),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(150, 150, 150),
					TextScaled = true,
					Font = Enum.Font.Oswald,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Button = React.createElement("TextButton", {
					Text = isFirstPerson and "FIRST PERSON [V]" or "NORMAL [V]",
					Size = UDim2.fromScale(0.5, 0.9),
					Position = UDim2.fromScale(0.5, 0.05),
					BackgroundColor3 = isFirstPerson and Color3.fromRGB(120, 20, 20) or Color3.fromRGB(25, 25, 25),
					BorderColor3 = Color3.fromRGB(60, 60, 60),
					TextColor3 = isFirstPerson and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					AutoButtonColor = false,
					[React.Event.Activated] = function()
						toggleCameraMode()
					end,
				}),
			}),

			-- Row 3: Inventory
			InventoryRow = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.25),
				BackgroundTransparency = 1,
				LayoutOrder = 3,
			}, {
				Label = React.createElement("TextLabel", {
					Text = "BAG",
					Size = UDim2.fromScale(0.4, 1),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(150, 150, 150),
					TextScaled = true,
					Font = Enum.Font.Oswald,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Button = React.createElement("TextButton", {
					Text = "OPEN [I]",
					Size = UDim2.fromScale(0.5, 0.9),
					Position = UDim2.fromScale(0.5, 0.05),
					BackgroundColor3 = Color3.fromRGB(25, 25, 25),
					BorderColor3 = Color3.fromRGB(60, 60, 60),
					TextColor3 = Color3.fromRGB(180, 180, 180),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					AutoButtonColor = false,
					[React.Event.Activated] = function()
						setIsInventoryOpen(true)
					end,
				}),
			}),
		}),

		-- Mobile Controls Container (Right Side / MOBA Style)
		MobileControls = (isMobile and not isInventoryOpen) and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			-- Control Cluster (Bottom Right)
			Cluster = React.createElement("Frame", {
				Size = MobileControlsLayout.ClusterSize,
				Position = MobileControlsLayout.ClusterPosition,
				AnchorPoint = Vector2.new(1, 1),
				BackgroundTransparency = 1,
			}, {

				-- Main Action Button (Interact) - The "Attack" button equivalent
				InteractBtn = React.createElement("TextButton", {
					Text = "✋",
					Size = MobileControlsLayout.InteractButton.Size,
					Position = MobileControlsLayout.InteractButton.Position, -- Center of the cluster relative to thumb
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextSize = 32,
					Font = Enum.Font.GothamBold,
					AutoButtonColor = true,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.5,
						Thickness = 3,
					}),
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),

				-- Flashlight Toggle - Satellite Button 1
				FlashlightBtn = React.createElement("TextButton", {
					Text = "🔦",
					Size = MobileControlsLayout.FlashlightButton.Size,
					Position = MobileControlsLayout.FlashlightButton.Position, -- Bottom Left of interact
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 230, 150),
					TextSize = 24,
					Font = Enum.Font.GothamBold,
					[React.Event.Activated] = function()
						FlashlightController.Toggle()
					end,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(255, 230, 150),
						Transparency = 0.5,
						Thickness = 2,
					}),
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),

					-- Battery Indicator (Mini Ring)
					BatteryRing = React.createElement("Frame", {
						Size = UDim2.fromScale(1.1, 1.1),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						BackgroundTransparency = 1,
					}, {
						UIStroke = React.createElement("UIStroke", {
							Color = Color3.fromRGB(255, 230, 150),
							Transparency = 0,
							Thickness = 2,
						}),
						UIGradient = React.createElement("UIGradient", {
							Rotation = 90,
							Transparency = NumberSequence.new({
								NumberSequenceKeypoint.new(0, 0),
								NumberSequenceKeypoint.new(battery, 0),
								NumberSequenceKeypoint.new(math.min(battery + 0.01, 1), 1),
								NumberSequenceKeypoint.new(1, 1),
							}),
						}),
						UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
					}),
				}),

				CameraBtn = React.createElement("TextButton", {
					Text = "👁",
					Size = MobileControlsLayout.CameraButton.Size,
					Position = MobileControlsLayout.CameraButton.Position,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = isFirstPerson and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180),
					TextSize = 24,
					Font = Enum.Font.GothamBold,
					[React.Event.Activated] = function()
						toggleCameraMode()
					end,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = isFirstPerson and Color3.fromRGB(180, 40, 40) or Color3.fromRGB(120, 120, 120),
						Transparency = 0.35,
						Thickness = 2,
					}),
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),

				InventoryBtn = React.createElement("TextButton", {
					Text = "🎒",
					Size = MobileControlsLayout.InventoryButton.Size,
					Position = MobileControlsLayout.InventoryButton.Position,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextSize = 24,
					Font = Enum.Font.GothamBold,
					[React.Event.Activated] = function()
						setIsInventoryOpen(true)
					end,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.35,
						Thickness = 2,
					}),
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),
			}),
		}),

		-- Crosshair
		Crosshair = (showCrosshair and not isInventoryOpen) and React.createElement("Frame", {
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
		InteractionPrompt = (not isMobile and not isInventoryOpen) and React.createElement("Frame", {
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

		-- Inventory Overlay
		Inventory = isInventoryOpen and React.createElement(InventoryScreen, {
			onClose = function()
				setIsInventoryOpen(false)
			end,
		}),
	})
end

return HUD
