local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local UserInputService = game:GetService("UserInputService")
local FlashlightController = require(script.Parent.Parent.Parent.controllers.FlashlightController)
local CameraModeController = require(script.Parent.Parent.Parent.controllers.CameraModeController)
local RuntimeStateController = require(script.Parent.Parent.Parent.controllers.RuntimeStateController)
local InventoryScreen = require(script.Parent.Parent.ui.Inventory.InventoryScreen)

-- Mobile Controls Layout
local MobileControlsLayout = {
	ClusterPosition = UDim2.fromScale(1.1, 1),
	ClusterSize = UDim2.fromOffset(250, 250),

	InteractButton = {
		Position = UDim2.fromScale(0.3, 0.4),
		Size = UDim2.fromOffset(60, 60),
	},
}

local function HUD()
	local player = Players.LocalPlayer

	local runtimeState, setRuntimeState = React.useState(RuntimeStateController.GetState())
	local health = runtimeState.Health / 100
	local stamina = runtimeState.Stamina / 100
	local battery = runtimeState.Battery / 100
	local objective = runtimeState.CurrentObjectiveText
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
		return RuntimeStateController.Subscribe(function(nextState)
			setRuntimeState(nextState)
		end)
	end, {})

	React.useEffect(function()
		local connection = player:GetPropertyChangedSignal("CameraMode"):Connect(function()
			setIsFirstPerson(player.CameraMode == Enum.CameraMode.LockFirstPerson)
		end)

		return function()
			connection:Disconnect()
		end
	end, {})

	-- Debug Stats Hook
	local debugText, setDebugText = React.useState("Debug Info")
	React.useEffect(function()
		local connection = RunService.Heartbeat:Connect(function()
			local character = player.Character
			if character then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				local rootPart = character:FindFirstChild("HumanoidRootPart")
				local lowerTorso = character:FindFirstChild("LowerTorso")

				if humanoid and rootPart then
					local speed = string.format("%.2f", humanoid.WalkSpeed)
					local vel = string.format("%.2f", rootPart.AssemblyLinearVelocity.Magnitude)
					local rotX = string.format("%.1f", rootPart.Orientation.X)
					local rotY = string.format("%.1f", rootPart.Orientation.Y)
					local rotZ = string.format("%.1f", rootPart.Orientation.Z)

					local debugStr = `WalkSpeed: {speed}\nVelocity: {vel}\nRoot Rot: {rotX}, {rotY}, {rotZ}`

					if lowerTorso then
						local hipX = string.format("%.1f", lowerTorso.Orientation.X)
						local hipY = string.format("%.1f", lowerTorso.Orientation.Y)
						local hipZ = string.format("%.1f", lowerTorso.Orientation.Z)
						debugStr ..= `\nHip Rot: {hipX}, {hipY}, {hipZ}`
					end

					setDebugText(debugStr)
				end
			end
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
			VignetteImage = React.createElement("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = "rbxassetid://0",
				ImageColor3 = Color3.fromRGB(255, 0, 0),
				ImageTransparency = 0.5 + (health * 0.5),
			}, {
				UIGradient = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.2, 0.5),
						NumberSequenceKeypoint.new(1, 0),
					}),
					Rotation = 90,
				}),
			}),
			Pulse = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(150, 0, 0),
				BackgroundTransparency = 0.8 + (health * 0.2),
				BorderSizePixel = 0,
			}),
		}),

		-- Debug Stats Overlay (Top Left)
		DebugOverlay = React.createElement("TextLabel", {
			Size = UDim2.fromOffset(200, 100),
			Position = UDim2.fromOffset(10, 60), -- Moved down to avoid Roblox HUD
			BackgroundTransparency = 1,
			Text = debugText,
			TextColor3 = Color3.fromRGB(0, 255, 0),
			TextSize = 14,
			Font = Enum.Font.Code,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextStrokeTransparency = 0.5,
		}),

		-- Compass Strip (Top Center - PUBG Style)
		Compass = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.02),
			Size = UDim2.fromOffset(400, 25),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen,
		}, {
			Background = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
			}, {
				Gradient = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.1, 0),
						NumberSequenceKeypoint.new(0.9, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			}),
			-- Static directions for visual layout
			N = React.createElement("TextLabel", {
				Text = "N",
				Size = UDim2.fromScale(0.1, 1),
				Position = UDim2.fromScale(0.45, 0),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				Font = Enum.Font.Bodoni,
				TextSize = 14,
			}),
			NE = React.createElement("TextLabel", {
				Text = "NE",
				Size = UDim2.fromScale(0.1, 1),
				Position = UDim2.fromScale(0.7, 0),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(200, 200, 200),
				Font = Enum.Font.Bodoni,
				TextSize = 12,
			}),
			NW = React.createElement("TextLabel", {
				Text = "NW",
				Size = UDim2.fromScale(0.1, 1),
				Position = UDim2.fromScale(0.2, 0),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(200, 200, 200),
				Font = Enum.Font.Bodoni,
				TextSize = 12,
			}),
			Ticks = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.2),
				Position = UDim2.fromScale(0, 1),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
			}),
		}),

		-- Objective UI (Top Right)
		ObjectivePanel = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = isMobile and UDim2.fromScale(0.98, 0.08) or UDim2.fromScale(0.98, 0.06),
			Size = UDim2.fromOffset(300, 60),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen,
		}, {
			Header = React.createElement("TextLabel", {
				Text = "MISSION",
				Size = UDim2.fromScale(1, 0.3),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(255, 200, 0), -- PUBG Yellow-ish
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
			Content = React.createElement("TextLabel", {
				Text = objective,
				Size = UDim2.fromScale(1, 0.5),
				Position = UDim2.fromScale(0, 0.4),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(240, 240, 240),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextStrokeTransparency = 0.5,
			}),
		}),

		-- Status Cluster (Bottom Center - PUBG Style)
		StatusCluster = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.95),
			Size = isMobile and UDim2.fromOffset(300, 50) or UDim2.fromOffset(400, 60),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen,
		}, {
			-- Backpack Icon (Left of Health)
			BackpackContainer = React.createElement("TextButton", {
				Size = UDim2.fromScale(0.15, 1),
				Position = UDim2.fromScale(-0.2, 0),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				Text = "🎒",
				TextSize = 24,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				AutoButtonColor = true,
				[React.Event.Activated] = function()
					setIsInventoryOpen(true)
				end,
			}, {
				UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 4) }),
				Keybind = not isMobile and React.createElement("TextLabel", {
					Text = "I",
					Size = UDim2.fromScale(0.4, 0.4),
					Position = UDim2.fromScale(0.8, 0),
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					TextColor3 = Color3.fromRGB(0, 0, 0),
					Font = Enum.Font.Bodoni,
					TextScaled = true,
				}, {
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 2) }),
				}),
			}),

			-- Health Bar (Center Big)
			HealthBar = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.6), -- Tall bar
				Position = UDim2.fromScale(0, 0.4),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
			}, {
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(health, 1),
					BackgroundColor3 = Color3.fromRGB(255, 255, 255), -- PUBG uses white for full health, turns red when low
					BorderSizePixel = 0,
				}, {
					Gradient = React.createElement("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
							ColorSequenceKeypoint.new(
								1,
								health > 0.3 and Color3.fromRGB(200, 200, 200) or Color3.fromRGB(255, 50, 50)
							),
						}),
					}),
				}),
				Icon = React.createElement("TextLabel", {
					Text = "✚",
					Size = UDim2.fromScale(0.1, 1),
					Position = UDim2.fromScale(0.02, 0),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(0, 0, 0),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					ZIndex = 2,
				}),
			}),

			-- Stamina/Boost Bar (Thin Top)
			StaminaBar = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.15),
				Position = UDim2.fromScale(0, 0.2), -- Above health
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
			}, {
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(stamina, 1),
					BackgroundColor3 = Color3.fromRGB(255, 160, 0), -- Orange Boost Color
					BorderSizePixel = 0,
				}),
			}),
		}),

		-- Equipment/Weapon Cluster (Bottom Right - PUBG Style)
		EquipmentCluster = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(0.98, 0.95),
			Size = UDim2.fromOffset(250, 100),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				Padding = UDim.new(0, 8),
			}),

			-- Slot 1: Flashlight (Weapon 1 style)
			FlashlightSlot = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.45),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.6,
			}, {
				-- Active Indicator Border
				Stroke = React.createElement("UIStroke", {
					Color = Color3.fromRGB(255, 255, 255),
					Transparency = 0.8,
					Thickness = 1,
				}),

				Icon = React.createElement("TextLabel", {
					Text = "🔦",
					Size = UDim2.fromScale(0.2, 1),
					BackgroundTransparency = 1,
					TextSize = 20,
				}),

				Name = React.createElement("TextLabel", {
					Text = "FLASHLIGHT",
					Size = UDim2.fromScale(0.5, 0.6),
					Position = UDim2.fromScale(0.25, 0.2),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(200, 200, 200),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),

				-- Battery "Ammo" Gauge
				Ammo = React.createElement("Frame", {
					Size = UDim2.fromScale(0.02, 0.8),
					Position = UDim2.fromScale(0.95, 0.1),
					BackgroundColor3 = Color3.fromRGB(50, 50, 50),
					BorderSizePixel = 0,
				}, {
					Fill = React.createElement("Frame", {
						Size = UDim2.fromScale(1, battery),
						Position = UDim2.fromScale(0, 1 - battery),
						BackgroundColor3 = Color3.fromRGB(255, 230, 150),
						BorderSizePixel = 0,
					}),
				}),

				Trigger = isMobile and React.createElement("TextButton", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = "",
					[React.Event.Activated] = function()
						FlashlightController.Toggle()
					end,
				}),
			}),

			-- Slot 2: Camera (Weapon 2 style)
			CameraSlot = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.45),
				BackgroundColor3 = isFirstPerson and Color3.fromRGB(50, 20, 20) or Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.6,
			}, {
				Icon = React.createElement("TextLabel", {
					Text = "📷",
					Size = UDim2.fromScale(0.2, 1),
					BackgroundTransparency = 1,
					TextSize = 20,
				}),

				Name = React.createElement("TextLabel", {
					Text = "CAMERA",
					Size = UDim2.fromScale(0.5, 0.6),
					Position = UDim2.fromScale(0.25, 0.2),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(200, 200, 200),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),

				Mode = React.createElement("TextLabel", {
					Text = isFirstPerson and "FPV" or "TPP",
					Size = UDim2.fromScale(0.2, 0.6),
					Position = UDim2.fromScale(0.75, 0.2),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(150, 150, 150),
					TextScaled = true,
					Font = Enum.Font.Bodoni,
				}),

				Trigger = React.createElement("TextButton", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = "",
					[React.Event.Activated] = function()
						toggleCameraMode()
					end,
				}),
			}),
		}),

		-- Mobile Controls Container (Reduced to just Interact/Attack)
		MobileControls = (isMobile and not isInventoryOpen) and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			Cluster = React.createElement("Frame", {
				Size = MobileControlsLayout.ClusterSize,
				Position = MobileControlsLayout.ClusterPosition,
				AnchorPoint = Vector2.new(1, 1),
				BackgroundTransparency = 1,
			}, {
				InteractBtn = React.createElement("TextButton", {
					Text = "✋",
					Size = MobileControlsLayout.InteractButton.Size,
					Position = MobileControlsLayout.InteractButton.Position,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.5,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextSize = 32,
					Font = Enum.Font.Bodoni,
					AutoButtonColor = true,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.5,
						Thickness = 3,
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
			Visible = runtimeState.CurrentPrompt ~= nil,
		}, {
			Text = React.createElement("TextLabel", {
				Text = runtimeState.CurrentPrompt and `[E] {string.upper(runtimeState.CurrentPrompt.Text)}` or "",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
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
