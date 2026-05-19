local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local UserInputService = game:GetService("UserInputService")
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local FlashlightController = require(script.Parent.Parent.Parent.controllers.FlashlightController)
local CameraModeController = require(script.Parent.Parent.Parent.controllers.CameraModeController)
local InteractionController = require(script.Parent.Parent.Parent.controllers.InteractionController)
local RuntimeStateController = require(script.Parent.Parent.Parent.controllers.RuntimeStateController)
local SaveSlotsController = require(script.Parent.Parent.Parent.controllers.SaveSlotsController)
local ToastController = require(script.Parent.Parent.Parent.controllers.ToastController)
local WeaponController = require(script.Parent.Parent.Parent.controllers.WeaponController)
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
	local toasts, setToasts = React.useState({})
	local isDead = runtimeState.IsDead == true
	local hasEscaped = runtimeState.Flags and runtimeState.Flags.SliceCompleted == true
	local weaponLabel = runtimeState.EquippedWeaponId and "HANDGUN" or "UNARMED"
	local ammoText = if runtimeState.EquippedWeaponId
		then `{runtimeState.AmmoInMagazine}/{runtimeState.ReserveAmmo}`
		else "--/--"
	local weaponStatus = if runtimeState.IsReloading
		then "RELOADING"
		elseif runtimeState.EquippedWeaponId and runtimeState.AmmoInMagazine <= 0
		then "EMPTY"
		elseif runtimeState.EquippedWeaponId
		then "READY"
		else "UNARMED"
	local toastElements = {}
	local requestRetryRemote = Remotes.GetRemoteEvent(RemoteNames.RequestRetry)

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
		return ToastController.Subscribe(function(toast)
			local toastId = tostring(os.clock()) .. tostring(math.random(1000, 9999))
			setToasts(function(prev)
				local nextToasts = table.clone(prev)
				table.insert(nextToasts, {
					Id = toastId,
					Message = toast.Message or "Notification",
					Variant = toast.Variant or "info",
				})
				return nextToasts
			end)

			task.delay(2.5, function()
				setToasts(function(prev)
					local nextToasts = {}
					for _, entry in ipairs(prev) do
						if entry.Id ~= toastId then
							table.insert(nextToasts, entry)
						end
					end
					return nextToasts
				end)
			end)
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
				if isDead then
					return Enum.ContextActionResult.Sink
				end
				setIsInventoryOpen(function(prev)
					return not prev
				end)
				return Enum.ContextActionResult.Sink
			elseif actionName == "RetryRun" and inputState == Enum.UserInputState.Begin then
				if not isDead then
					return Enum.ContextActionResult.Pass
				end
				if runtimeState.CanRetry == true then
					requestRetryRemote:FireServer()
				else
					SaveSlotsController.OpenManager()
				end
				return Enum.ContextActionResult.Sink
			elseif actionName == "DisableZoom" then
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end

		ContextActionService:BindAction("ToggleInventory", handleInput, false, Enum.KeyCode.B)
		ContextActionService:BindAction("RetryRun", handleInput, false, Enum.KeyCode.R)
		ContextActionService:BindAction("DisableZoom", handleInput, false, Enum.KeyCode.O)

		return function()
			ContextActionService:UnbindAction("ToggleInventory")
			ContextActionService:UnbindAction("RetryRun")
			ContextActionService:UnbindAction("DisableZoom")
		end
	end, { isDead, runtimeState.CanRetry })

	local function toggleCameraMode()
		CameraModeController.Toggle()
		setIsFirstPerson(function(v)
			return not v
		end)
	end

	for index, toast in ipairs(toasts) do
		local accentColor = if toast.Variant == "success"
			then Color3.fromRGB(130, 210, 140)
			elseif toast.Variant == "warning"
			then Color3.fromRGB(255, 190, 90)
			else Color3.fromRGB(180, 180, 180)

		toastElements[`Toast_{index}`] = React.createElement("Frame", {
			Size = UDim2.fromOffset(280, 42),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			LayoutOrder = index,
		}, {
			UICorner = React.createElement("UICorner", {
				CornerRadius = UDim.new(0, 6),
			}),
			Stroke = React.createElement("UIStroke", {
				Color = accentColor,
				Thickness = 1,
				Transparency = 0.15,
			}),
			Accent = React.createElement("Frame", {
				Size = UDim2.new(0, 5, 1, 0),
				BackgroundColor3 = accentColor,
				BorderSizePixel = 0,
			}, {
				UICorner = React.createElement("UICorner", {
					CornerRadius = UDim.new(0, 6),
				}),
			}),
			Text = React.createElement("TextLabel", {
				Size = UDim2.new(1, -18, 1, 0),
				Position = UDim2.fromOffset(14, 0),
				BackgroundTransparency = 1,
				Text = string.upper(toast.Message),
				TextColor3 = Color3.fromRGB(235, 235, 235),
				TextStrokeTransparency = 0.7,
				Font = Enum.Font.Bodoni,
				TextSize = 18,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		})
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
			Visible = not isInventoryOpen and not hasEscaped and not isDead,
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

		ToastStack = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.98, 0.16),
			Size = UDim2.fromOffset(280, 180),
			BackgroundTransparency = 1,
			Visible = #toasts > 0 and not isInventoryOpen and not isDead,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Toasts = React.createElement(React.Fragment, nil, toastElements),
		}),

		-- Status Cluster (Bottom Center - PUBG Style)
		StatusCluster = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.95),
			Size = isMobile and UDim2.fromOffset(300, 50) or UDim2.fromOffset(400, 60),
			BackgroundTransparency = 1,
			Visible = not isInventoryOpen and not hasEscaped and not isDead,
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
					Text = "B",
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
			Visible = not isInventoryOpen and not hasEscaped and not isDead,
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

		WeaponReadout = React.createElement("Frame", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(0.82, 0.95),
			Size = UDim2.fromOffset(160, 76),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Visible = not isInventoryOpen and not hasEscaped and not isDead,
		}, {
			UICorner = React.createElement("UICorner", {
				CornerRadius = UDim.new(0, 6),
			}),
			Stroke = React.createElement("UIStroke", {
				Color = Color3.fromRGB(170, 170, 170),
				Transparency = 0.65,
				Thickness = 1,
			}),
			WeaponName = React.createElement("TextLabel", {
				Size = UDim2.new(1, -16, 0, 24),
				Position = UDim2.fromOffset(8, 8),
				BackgroundTransparency = 1,
				Text = weaponLabel,
				TextColor3 = Color3.fromRGB(210, 210, 210),
				Font = Enum.Font.Bodoni,
				TextSize = 18,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Ammo = React.createElement("TextLabel", {
				Size = UDim2.new(1, -16, 0, 28),
				Position = UDim2.fromOffset(8, 28),
				BackgroundTransparency = 1,
				Text = ammoText,
				TextColor3 = Color3.fromRGB(245, 235, 210),
				Font = Enum.Font.Bodoni,
				TextSize = 28,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			ReloadHint = React.createElement("TextLabel", {
				Size = UDim2.new(1, -16, 0, 18),
				Position = UDim2.fromOffset(8, 54),
				BackgroundTransparency = 1,
				Text = weaponStatus,
				TextColor3 = runtimeState.IsReloading and Color3.fromRGB(255, 190, 120)
					or (weaponStatus == "EMPTY" and Color3.fromRGB(255, 150, 120) or Color3.fromRGB(145, 145, 145)),
				Font = Enum.Font.Bodoni,
				TextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			ControlsHint = React.createElement("TextLabel", {
				Size = UDim2.new(1, -16, 0, 16),
				Position = UDim2.fromOffset(8, 60),
				BackgroundTransparency = 1,
				Text = "LMB FIRE   R RELOAD",
				TextColor3 = Color3.fromRGB(120, 120, 120),
				Font = Enum.Font.Bodoni,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		}),

		-- Mobile Controls Container (Reduced to just Interact/Attack)
		MobileControls = (isMobile and not isInventoryOpen and not isDead) and React.createElement("Frame", {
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
					[React.Event.Activated] = function()
						InteractionController.TryInteract()
					end,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(200, 200, 200),
						Transparency = 0.5,
						Thickness = 3,
					}),
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),
				AttackBtn = React.createElement("TextButton", {
					Text = "✦",
					Size = UDim2.fromOffset(72, 72),
					Position = UDim2.fromScale(0.65, 0.68),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(35, 18, 18),
					BackgroundTransparency = 0.35,
					TextColor3 = Color3.fromRGB(255, 230, 210),
					TextSize = 34,
					Font = Enum.Font.Bodoni,
					AutoButtonColor = true,
					[React.Event.Activated] = function()
						WeaponController.Fire()
					end,
				}, {
					UIStroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(230, 180, 150),
						Transparency = 0.4,
						Thickness = 3,
					}),
					UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),
			}),
		}),

		-- Crosshair
		Crosshair = (showCrosshair and not isInventoryOpen and not isDead) and React.createElement("Frame", {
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
		InteractionPrompt = (not isMobile and not isInventoryOpen and not isDead) and React.createElement("Frame", {
			Size = UDim2.fromScale(0.3, 0.05),
			Position = UDim2.fromScale(0.5, 0.65),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Visible = false,
		}, {
			Text = React.createElement("TextLabel", {
				Text = "",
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

		DeathOverlay = isDead and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.25,
			ZIndex = 50,
		}, {
			Content = React.createElement("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(560, 220),
				BackgroundColor3 = Color3.fromRGB(8, 8, 8),
				BackgroundTransparency = 0.12,
				BorderSizePixel = 0,
				ZIndex = 51,
			}, {
				UICorner = React.createElement("UICorner", {
					CornerRadius = UDim.new(0, 10),
				}),
				Stroke = React.createElement("UIStroke", {
					Color = Color3.fromRGB(165, 65, 65),
					Thickness = 1,
					Transparency = 0.05,
				}),
				Title = React.createElement("TextLabel", {
					Size = UDim2.new(1, -40, 0, 60),
					Position = UDim2.fromOffset(20, 24),
					BackgroundTransparency = 1,
					Text = "YOU DIED",
					TextColor3 = Color3.fromRGB(240, 225, 225),
					TextStrokeTransparency = 0.7,
					Font = Enum.Font.Bodoni,
					TextSize = 44,
					ZIndex = 52,
				}),
				Body = React.createElement("TextLabel", {
					Size = UDim2.new(1, -40, 0, 44),
					Position = UDim2.fromOffset(20, 92),
					BackgroundTransparency = 1,
					Text = runtimeState.DeathReason == "ThreatKill"
						and "The threat caught up with you before you secured a safe route."
						or "Your run ended before you could reach safety.",
					TextColor3 = Color3.fromRGB(205, 205, 205),
					TextStrokeTransparency = 0.82,
					Font = Enum.Font.Bodoni,
					TextSize = 24,
					TextWrapped = true,
					ZIndex = 52,
				}),
				Hint = React.createElement("TextLabel", {
					Size = UDim2.new(1, -40, 0, 26),
					Position = UDim2.fromOffset(20, 144),
					BackgroundTransparency = 1,
					Text = runtimeState.CanRetry == true
						and "Press R to retry from the last checkpoint."
						or "Retry unavailable. Open save management to load a slot.",
					TextColor3 = Color3.fromRGB(150, 150, 150),
					Font = Enum.Font.Bodoni,
					TextSize = 18,
					ZIndex = 52,
				}),
				ManageButton = runtimeState.CanRetry ~= true and React.createElement("TextButton", {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromScale(0.5, 0.92),
					Size = UDim2.fromOffset(220, 42),
					BackgroundColor3 = Color3.fromRGB(28, 20, 20),
					BorderSizePixel = 0,
					Text = "SAVE MANAGEMENT",
					TextColor3 = Color3.fromRGB(232, 232, 232),
					TextSize = 20,
					Font = Enum.Font.Bodoni,
					ZIndex = 52,
					[React.Event.Activated] = function()
						SaveSlotsController.OpenManager()
					end,
				}, {
					UICorner = React.createElement("UICorner", {
						CornerRadius = UDim.new(0, 6),
					}),
					Stroke = React.createElement("UIStroke", {
						Color = Color3.fromRGB(155, 90, 90),
						Thickness = 1,
						Transparency = 0.2,
					}),
				}),
			}),
		}),

		EscapeOverlay = hasEscaped and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.2,
			ZIndex = 50,
		}, {
			Content = React.createElement("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(520, 180),
				BackgroundColor3 = Color3.fromRGB(8, 8, 8),
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				ZIndex = 51,
			}, {
				UICorner = React.createElement("UICorner", {
					CornerRadius = UDim.new(0, 10),
				}),
				Stroke = React.createElement("UIStroke", {
					Color = Color3.fromRGB(140, 210, 150),
					Thickness = 1,
					Transparency = 0.1,
				}),
				Title = React.createElement("TextLabel", {
					Size = UDim2.new(1, -40, 0, 60),
					Position = UDim2.fromOffset(20, 24),
					BackgroundTransparency = 1,
					Text = "YOU ESCAPED",
					TextColor3 = Color3.fromRGB(235, 245, 235),
					TextStrokeTransparency = 0.65,
					Font = Enum.Font.Bodoni,
					TextSize = 44,
					ZIndex = 52,
				}),
				Body = React.createElement("TextLabel", {
					Size = UDim2.new(1, -40, 0, 40),
					Position = UDim2.fromOffset(20, 92),
					BackgroundTransparency = 1,
					Text = "The vertical slice objective chain is complete.",
					TextColor3 = Color3.fromRGB(210, 210, 210),
					TextStrokeTransparency = 0.8,
					Font = Enum.Font.Bodoni,
					TextSize = 24,
					ZIndex = 52,
				}),
				Hint = React.createElement("TextLabel", {
					Size = UDim2.new(1, -40, 0, 26),
					Position = UDim2.fromOffset(20, 136),
					BackgroundTransparency = 1,
					Text = "Press P for pause or return to menu manually.",
					TextColor3 = Color3.fromRGB(150, 150, 150),
					Font = Enum.Font.Bodoni,
					TextSize = 18,
					ZIndex = 52,
				}),
			}),
		}),
	})
end

return HUD
