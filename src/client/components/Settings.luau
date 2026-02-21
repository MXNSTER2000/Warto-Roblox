local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local MenuButton = require(script.Parent.MenuButton)

local function clamp(value, minValue, maxValue)
	return math.max(minValue, math.min(maxValue, value))
end

-- // Helper Components //

local function StepperButton(props)
	local isHovered, setHovered = React.useState(false)

	return React.createElement("TextButton", {
		Text = props.Text,
		Size = UDim2.fromOffset(32, 32),
		Position = props.Position,
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0.5),
		BackgroundColor3 = isHovered and Color3.fromRGB(40, 40, 40) or Color3.fromRGB(20, 20, 20),
		BorderColor3 = isHovered and Color3.fromRGB(160, 20, 20) or Color3.fromRGB(60, 60, 60),
		TextColor3 = isHovered and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180),
		TextSize = 18,
		Font = Enum.Font.Bodoni,
		AutoButtonColor = false,
		[React.Event.MouseEnter] = function()
			setHovered(true)
		end,
		[React.Event.MouseLeave] = function()
			setHovered(false)
		end,
		[React.Event.Activated] = props.OnClick,
	})
end

local function SectionTitle(props)
	return React.createElement("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
	}, {
		Label = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.new(1, 0, 0, 30),
			Position = UDim2.new(0, 10, 0.5, 0), -- Added left padding
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(180, 30, 30),
			TextSize = 22,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Line = React.createElement("Frame", {
			Size = UDim2.new(1, -20, 0, 1),
			Position = UDim2.new(0.5, 0, 1, -2),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromRGB(60, 10, 10),
			BorderSizePixel = 0,
		}),
	})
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

local function ToggleRow(props)
	local isHovered, setHovered = React.useState(false)

	return React.createElement("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
	}, {
		Label = React.createElement("TextLabel", {
			Text = props.Label,
			Size = UDim2.new(0.5, -10, 1, 0), -- Standardized width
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
			-- Centered Toggle Button
			ToggleBtn = React.createElement("TextButton", {
				Text = props.Value and "ENABLED" or "DISABLED",
				Size = UDim2.fromOffset(120, 32), -- Slightly narrower width for compactness
				Position = UDim2.fromScale(0.5, 0.5), -- PERFECT CENTER
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = props.Value and Color3.fromRGB(120, 20, 20) or Color3.fromRGB(25, 25, 25),
				BorderColor3 = isHovered and Color3.fromRGB(180, 50, 50) or Color3.fromRGB(60, 60, 60),
				TextColor3 = props.Value and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(120, 120, 120),
				TextSize = 14,
				Font = Enum.Font.Bodoni,
				AutoButtonColor = false,
				[React.Event.MouseEnter] = function()
					setHovered(true)
				end,
				[React.Event.MouseLeave] = function()
					setHovered(false)
				end,
				[React.Event.Activated] = props.OnToggle,
			}),
		}),
	})
end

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

-- // Main Component //

local function Settings(props)
	local masterVolume, setMasterVolume = React.useState(70)
	local musicVolume, setMusicVolume = React.useState(65)
	local sfxVolume, setSfxVolume = React.useState(80)
	local voiceVolume, setVoiceVolume = React.useState(70)
	local voiceChat, setVoiceChat = React.useState(false)

	local graphicsQuality, setGraphicsQuality = React.useState(7)
	local brightness, setBrightness = React.useState(55)
	local fieldOfView, setFieldOfView = React.useState(75)
	local uiScale, setUiScale = React.useState(100)
	local showFps, setShowFps = React.useState(false)
	local showPing, setShowPing = React.useState(true)

	local mouseSensitivity, setMouseSensitivity = React.useState(50)
	local controllerSensitivity, setControllerSensitivity = React.useState(45)
	local invertY, setInvertY = React.useState(false)
	local holdToSprint, setHoldToSprint = React.useState(true)
	local toggleCrouch, setToggleCrouch = React.useState(false)

	local subtitles, setSubtitles = React.useState(true)
	local cinematicEffects, setCinematicEffects = React.useState(true)
	local cameraShake, setCameraShake = React.useState(true)
	local colorblindIndex, setColorblindIndex = React.useState(1)
	local languageIndex, setLanguageIndex = React.useState(1)

	local colorblindModes = { "OFF", "PROTANOPIA", "DEUTERANOPIA", "TRITANOPIA" }
	local languages = { "ENGLISH", "INDONESIAN", "JAPANESE" }

	local function cycleIndex(current, size, dir)
		local nextIndex = current + dir
		if nextIndex < 1 then
			return size
		end
		if nextIndex > size then
			return 1
		end
		return nextIndex
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BorderSizePixel = 0,
	}, {
		-- Vignette/Dark overlay for atmosphere
		Atmosphere = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = "rbxassetid://6008336687", -- Subtle vignette gradient texture
			ImageColor3 = Color3.new(0, 0, 0),
			ImageTransparency = 0.4,
			ZIndex = 0,
		}),

		Header = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 80),
			BackgroundTransparency = 1,
		}, {
			Line = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, 2),
				Position = UDim2.fromScale(0, 1),
				BackgroundColor3 = Color3.fromRGB(140, 0, 0),
				BorderSizePixel = 0,
			}, {
				Glow = React.createElement("Frame", {
					Size = UDim2.new(1, 0, 0, 4),
					Position = UDim2.new(0, 0, 0.5, -2),
					BackgroundColor3 = Color3.fromRGB(200, 20, 20),
					BackgroundTransparency = 0.5,
					BorderSizePixel = 0,
				}),
			}),

			Title = React.createElement("TextLabel", {
				Text = "OPTIONS",
				Size = UDim2.new(0, 300, 1, 0),
				Position = UDim2.new(1, -40, 0, 0),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 42,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
		}),

		ScrollingFrame = React.createElement("ScrollingFrame", {
			Size = UDim2.fromScale(0.9, 0.75),
			Position = UDim2.fromScale(0.05, 0.15),
			BackgroundTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, 1200),
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			AudioSection = React.createElement(SectionTitle, { Text = "AUDIO", LayoutOrder = 1 }),
			MasterVolume = React.createElement(SliderRow, {
				Label = "Master Volume",
				Value = masterVolume,
				Min = 0,
				Max = 100,
				Suffix = "%",
				LayoutOrder = 2,
				OnDec = function()
					setMasterVolume(function(v)
						return clamp(v - 5, 0, 100)
					end)
				end,
				OnInc = function()
					setMasterVolume(function(v)
						return clamp(v + 5, 0, 100)
					end)
				end,
			}),
			MusicVolume = React.createElement(SliderRow, {
				Label = "Music Volume",
				Value = musicVolume,
				Min = 0,
				Max = 100,
				Suffix = "%",
				LayoutOrder = 3,
				OnDec = function()
					setMusicVolume(function(v)
						return clamp(v - 5, 0, 100)
					end)
				end,
				OnInc = function()
					setMusicVolume(function(v)
						return clamp(v + 5, 0, 100)
					end)
				end,
			}),
			SfxVolume = React.createElement(SliderRow, {
				Label = "SFX Volume",
				Value = sfxVolume,
				Min = 0,
				Max = 100,
				Suffix = "%",
				LayoutOrder = 4,
				OnDec = function()
					setSfxVolume(function(v)
						return clamp(v - 5, 0, 100)
					end)
				end,
				OnInc = function()
					setSfxVolume(function(v)
						return clamp(v + 5, 0, 100)
					end)
				end,
			}),
			VoiceVolume = React.createElement(SliderRow, {
				Label = "Voice Volume",
				Value = voiceVolume,
				Min = 0,
				Max = 100,
				Suffix = "%",
				LayoutOrder = 5,
				OnDec = function()
					setVoiceVolume(function(v)
						return clamp(v - 5, 0, 100)
					end)
				end,
				OnInc = function()
					setVoiceVolume(function(v)
						return clamp(v + 5, 0, 100)
					end)
				end,
			}),
			VoiceChat = React.createElement(ToggleRow, {
				Label = "Voice Chat",
				Value = voiceChat,
				LayoutOrder = 6,
				OnToggle = function()
					setVoiceChat(function(v)
						return not v
					end)
				end,
			}),

			DisplaySection = React.createElement(SectionTitle, { Text = "DISPLAY", LayoutOrder = 7 }),
			GraphicsQuality = React.createElement(SliderRow, {
				Label = "Graphics Quality",
				Value = graphicsQuality,
				Min = 1,
				Max = 10,
				LayoutOrder = 8,
				OnDec = function()
					setGraphicsQuality(function(v)
						return clamp(v - 1, 1, 10)
					end)
				end,
				OnInc = function()
					setGraphicsQuality(function(v)
						return clamp(v + 1, 1, 10)
					end)
				end,
			}),
			Brightness = React.createElement(SliderRow, {
				Label = "Brightness",
				Value = brightness,
				Min = 0,
				Max = 100,
				Suffix = "%",
				LayoutOrder = 9,
				OnDec = function()
					setBrightness(function(v)
						return clamp(v - 5, 0, 100)
					end)
				end,
				OnInc = function()
					setBrightness(function(v)
						return clamp(v + 5, 0, 100)
					end)
				end,
			}),
			FieldOfView = React.createElement(SliderRow, {
				Label = "Field of View",
				Value = fieldOfView,
				Min = 70,
				Max = 100,
				LayoutOrder = 10,
				OnDec = function()
					setFieldOfView(function(v)
						return clamp(v - 1, 70, 100)
					end)
				end,
				OnInc = function()
					setFieldOfView(function(v)
						return clamp(v + 1, 70, 100)
					end)
				end,
			}),
			UiScale = React.createElement(SliderRow, {
				Label = "UI Scale",
				Value = uiScale,
				Min = 80,
				Max = 130,
				Suffix = "%",
				LayoutOrder = 11,
				OnDec = function()
					setUiScale(function(v)
						return clamp(v - 5, 80, 130)
					end)
				end,
				OnInc = function()
					setUiScale(function(v)
						return clamp(v + 5, 80, 130)
					end)
				end,
			}),
			ShowFps = React.createElement(ToggleRow, {
				Label = "Show FPS",
				Value = showFps,
				LayoutOrder = 12,
				OnToggle = function()
					setShowFps(function(v)
						return not v
					end)
				end,
			}),
			ShowPing = React.createElement(ToggleRow, {
				Label = "Show Ping",
				Value = showPing,
				LayoutOrder = 13,
				OnToggle = function()
					setShowPing(function(v)
						return not v
					end)
				end,
			}),

			ControlsSection = React.createElement(SectionTitle, { Text = "CONTROLS", LayoutOrder = 14 }),
			MouseSensitivity = React.createElement(SliderRow, {
				Label = "Mouse Sensitivity",
				Value = mouseSensitivity,
				Min = 1,
				Max = 100,
				LayoutOrder = 15,
				OnDec = function()
					setMouseSensitivity(function(v)
						return clamp(v - 2, 1, 100)
					end)
				end,
				OnInc = function()
					setMouseSensitivity(function(v)
						return clamp(v + 2, 1, 100)
					end)
				end,
			}),
			ControllerSensitivity = React.createElement(SliderRow, {
				Label = "Controller Sensitivity",
				Value = controllerSensitivity,
				Min = 1,
				Max = 100,
				LayoutOrder = 16,
				OnDec = function()
					setControllerSensitivity(function(v)
						return clamp(v - 2, 1, 100)
					end)
				end,
				OnInc = function()
					setControllerSensitivity(function(v)
						return clamp(v + 2, 1, 100)
					end)
				end,
			}),
			InvertY = React.createElement(ToggleRow, {
				Label = "Invert Y-Axis",
				Value = invertY,
				LayoutOrder = 17,
				OnToggle = function()
					setInvertY(function(v)
						return not v
					end)
				end,
			}),
			HoldToSprint = React.createElement(ToggleRow, {
				Label = "Hold to Sprint",
				Value = holdToSprint,
				LayoutOrder = 18,
				OnToggle = function()
					setHoldToSprint(function(v)
						return not v
					end)
				end,
			}),
			ToggleCrouch = React.createElement(ToggleRow, {
				Label = "Toggle Crouch",
				Value = toggleCrouch,
				LayoutOrder = 19,
				OnToggle = function()
					setToggleCrouch(function(v)
						return not v
					end)
				end,
			}),

			AccessibilitySection = React.createElement(SectionTitle, {
				Text = "ACCESSIBILITY",
				LayoutOrder = 20,
			}),
			Subtitles = React.createElement(ToggleRow, {
				Label = "Subtitles",
				Value = subtitles,
				LayoutOrder = 21,
				OnToggle = function()
					setSubtitles(function(v)
						return not v
					end)
				end,
			}),
			CinematicEffects = React.createElement(ToggleRow, {
				Label = "Cinematic Effects",
				Value = cinematicEffects,
				LayoutOrder = 22,
				OnToggle = function()
					setCinematicEffects(function(v)
						return not v
					end)
				end,
			}),
			CameraShake = React.createElement(ToggleRow, {
				Label = "Camera Shake",
				Value = cameraShake,
				LayoutOrder = 23,
				OnToggle = function()
					setCameraShake(function(v)
						return not v
					end)
				end,
			}),
			ColorblindMode = React.createElement(ChoiceRow, {
				Label = "Colorblind Mode",
				Value = colorblindModes[colorblindIndex],
				LayoutOrder = 24,
				OnPrev = function()
					setColorblindIndex(function(v)
						return cycleIndex(v, #colorblindModes, -1)
					end)
				end,
				OnNext = function()
					setColorblindIndex(function(v)
						return cycleIndex(v, #colorblindModes, 1)
					end)
				end,
			}),
			Language = React.createElement(ChoiceRow, {
				Label = "Language",
				Value = languages[languageIndex],
				LayoutOrder = 25,
				OnPrev = function()
					setLanguageIndex(function(v)
						return cycleIndex(v, #languages, -1)
					end)
				end,
				OnNext = function()
					setLanguageIndex(function(v)
						return cycleIndex(v, #languages, 1)
					end)
				end,
			}),
		}),

		BackButton = React.createElement(MenuButton, {
			Text = "BACK",
			Size = props.Size,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0.05, 0.95),
			OnClick = props.onClose,
		}),
	})
end

return Settings
