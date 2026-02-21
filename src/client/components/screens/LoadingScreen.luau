local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local RunService = game:GetService("RunService")

local function LoadingScreen(props)
	local progress, setProgress = React.useState(0)
	local rotation, setRotation = React.useState(0)
	local pulse, setPulse = React.useState(0)

	-- Glitch/Cryptic Text State (Top Right)
	local crypticText, setCrypticText = React.useState("INITIALIZING")
	local glitchOffset, setGlitchOffset = React.useState(UDim2.new())
	local textTransparency, setTextTransparency = React.useState(0.5)

	-- Loading Text Glitch State (Now above progress bar)
	local loadingText, setLoadingText = React.useState("LOADING")
	local loadingGlitchOffset, setLoadingGlitchOffset = React.useState(UDim2.new())

	-- Mock Loading Progress & Animation Loop
	React.useEffect(function()
		local connection
		local currentProgress = 0
		local time = 0
		local lastGlitchTime = 0
		local lastLoadingGlitchTime = 0
		local uiUpdateAccumulator = 0
		local uiUpdateStep = 1 / 30

		-- Pool of cryptic strings
		local runes = {
			"0x4F",
			"SYSTEM_FAIL",
			"†",
			"‡",
			"UNKNOWN",
			"WAKE UP",
			"...",
			"///",
			"RUN",
			"DON'T LOOK",
			"ERROR 404",
			"CORRUPTED",
			"SECTOR 7",
			"99.9%",
			"👁",
			"null",
			"void",
			":::",
			"ø",
		}

		local loadingRunes = {
			"LØADING",
			"L0AD1NG",
			"L...O...A...D",
			"WAITING",
			"PREPARING",
			"DON'T TURN OFF",
			"...",
			"SYSTEM_WAIT",
			"HIDING",
			"RUNNING",
			"L O A D I N G",
		}

		connection = RunService.Heartbeat:Connect(function(dt)
			time = time + dt
			uiUpdateAccumulator = uiUpdateAccumulator + dt

			-- Progress Logic
			if currentProgress < 1 then
				local increment = math.random() * 0.5 * dt
				if currentProgress > 0.8 then
					increment = increment * 0.2
				end
				currentProgress = math.min(currentProgress + increment, 1)

				if currentProgress >= 1 then
					setProgress(1)
					if props.onFinished then
						task.defer(props.onFinished)
					end
					connection:Disconnect()
					return
				end
			end

			if uiUpdateAccumulator < uiUpdateStep then
				return
			end

			uiUpdateAccumulator = uiUpdateAccumulator - uiUpdateStep

			-- Animation Logic
			setProgress(currentProgress)
			setRotation(time * 45)
			setPulse(math.sin(time * 2) * 0.5 + 0.5)

			-- Top Right Cryptic Text Glitch Logic
			if time - lastGlitchTime > math.random(0.1, 0.5) then
				lastGlitchTime = time
				if math.random() > 0.7 then
					setCrypticText(runes[math.random(1, #runes)])
				end
				local jitter = 2
				setGlitchOffset(UDim2.fromOffset(math.random(-jitter, jitter), math.random(-jitter, jitter)))
				setTextTransparency(math.random(3, 8) / 10)
			else
				if math.random() > 0.9 then
					setGlitchOffset(UDim2.new())
				end
			end

			-- Main Loading Text Glitch Logic
			if time - lastLoadingGlitchTime > math.random(0.2, 0.8) then
				lastLoadingGlitchTime = time
				if math.random() > 0.85 then -- Less frequent glitch for main text
					setLoadingText(loadingRunes[math.random(1, #loadingRunes)])
					local jitter = 3
					setLoadingGlitchOffset(UDim2.fromOffset(math.random(-jitter, jitter), math.random(-jitter, jitter)))
				else
					setLoadingText("LOADING")
					setLoadingGlitchOffset(UDim2.new())
				end
			end
		end)

		return function()
			if connection then
				connection:Disconnect()
			end
		end
	end, {})

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0), -- Pure Black Background
	}, {
		-- Dynamic Vignette / Pulse Overlay
		Vignette = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1.5, 1.5),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = "rbxassetid://0", -- Placeholder
			ImageColor3 = Color3.fromRGB(50, 0, 0),
			ImageTransparency = 0.8 + (pulse * 0.1),
		}, {
			Gradient = React.createElement("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 0, 0)),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 1),
					NumberSequenceKeypoint.new(1, 0.5),
				}),
				Rotation = 90,
			}),
		}),

		-- Top Right Cryptic Text
		CrypticContainer = React.createElement("Frame", {
			Size = UDim2.fromScale(0.2, 0.1),
			Position = UDim2.fromScale(0.95, 0.05) + glitchOffset,
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1,
		}, {
			GlitchText = React.createElement("TextLabel", {
				Text = crypticText,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(150, 0, 0), -- Dark Red
				TextScaled = true,
				Font = Enum.Font.RobotoMono,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTransparency = textTransparency,
			}),
		}),

		-- Central Animated Artifact
		ArtifactContainer = React.createElement("Frame", {
			Size = UDim2.fromScale(0.2, 0.2),
			Position = UDim2.fromScale(0.5, 0.45),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
		}, {
			Outer = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(150, 0, 0),
				BackgroundTransparency = 0.8,
				Rotation = rotation,
				BorderSizePixel = 0,
			}, {
				UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0.2, 0) }),
				Stroke = React.createElement("UIStroke", {
					Color = Color3.fromRGB(200, 50, 50),
					Thickness = 2,
					Transparency = 0.5,
				}),
			}),

			Middle = React.createElement("Frame", {
				Size = UDim2.fromScale(0.7, 0.7),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				Rotation = -rotation * 1.5,
				BorderSizePixel = 0,
			}, {
				UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 4) }),
				Stroke = React.createElement("UIStroke", {
					Color = Color3.fromRGB(255, 255, 255),
					Thickness = 1,
					Transparency = 0.7,
				}),
			}),

			Core = React.createElement("Frame", {
				Size = UDim2.fromScale(0.3, 0.3),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(255, 0, 0),
				BackgroundTransparency = 0.2,
				Rotation = rotation * 0.5,
			}, {
				UICorner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Scale = React.createElement("UIScale", {
					Scale = 0.8 + (pulse * 0.4),
				}),
			}),
		}),

		-- Bottom Bar Container
		BottomContainer = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			-- Loading Title (Glitching, moved back to original position)
			Title = React.createElement("TextLabel", {
				Text = loadingText,
				Size = UDim2.fromScale(0.2, 0.05),
				Position = UDim2.fromScale(0.85, 0.85) + loadingGlitchOffset,
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),

			-- Progress Percentage
			Percentage = React.createElement("TextLabel", {
				Text = string.format("%d%%", math.floor(progress * 100)),
				Size = UDim2.fromScale(0.1, 0.05),
				Position = UDim2.fromScale(0.95, 0.85),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(150, 0, 0), -- Blood Red Accent
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),

			-- Progress Bar Background
			ProgressBarBg = React.createElement("Frame", {
				Size = UDim2.fromScale(0.3, 0.005), -- Thin, sleek line
				Position = UDim2.fromScale(0.65, 0.91),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
			}, {
				-- Progress Bar Fill
				Fill = React.createElement("Frame", {
					Size = UDim2.fromScale(progress, 1),
					BackgroundColor3 = Color3.fromRGB(150, 0, 0), -- Blood Red
					BorderSizePixel = 0,
				}),
			}),

			-- Optional: Random Flavor Text / Tip
			Tip = React.createElement("TextLabel", {
				Text = "TIP: Sound is key. Listen for footsteps.",
				Size = UDim2.fromScale(0.5, 0.03),
				Position = UDim2.fromScale(0.5, 0.95),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(80, 80, 80),
				TextScaled = true,
				Font = Enum.Font.SourceSansItalic,
				TextTransparency = 0.5,
			}),
		}),
	})
end

return LoadingScreen
