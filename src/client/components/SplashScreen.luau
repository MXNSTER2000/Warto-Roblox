local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local RunService = game:GetService("RunService")

-- Utility for smoother easing
local function easeOutExpo(x: number): number
	return x == 1 and 1 or 1 - math.pow(2, -10 * x)
end

local function easeInQuad(x: number): number
	return x * x
end

local function SplashScreen(props)
	-- Bindings for high-performance animation
	local mainTransparency, setMainTransparency = React.useBinding(1)
	local aberrationTransparency, setAberrationTransparency = React.useBinding(1)
	local scale, setScale = React.useBinding(1)

	-- We will animate Position directly instead of UIPadding for stability
	local redPos, setRedPos = React.useBinding(UDim2.fromScale(0.5, 0.45))
	local bluePos, setBluePos = React.useBinding(UDim2.fromScale(0.5, 0.45))

	-- Subtext positions
	local redSubPos, setRedSubPos = React.useBinding(UDim2.fromScale(0.5, 0.6))
	local blueSubPos, setBlueSubPos = React.useBinding(UDim2.fromScale(0.5, 0.6))

	-- Cryptic Text Logic
	local mainText, setMainText = React.useState("GAMERHUB STUDIOS")
	local subText, setSubText = React.useState("PRESENTS")

	React.useEffect(function()
		local connection
		local startTime = os.clock()

		-- Animation Configuration
		local DELAY = 0.5
		local FADE_IN_DUR = 2.0
		local HOLD_DUR = 2.5
		local FADE_OUT_DUR = 1.0

		-- Base positions
		local TEXT_BASE = UDim2.fromScale(0.5, 0.45)
		local SUB_BASE = UDim2.fromScale(0.5, 0.6)

		-- Runes for cryptic text
		local runes = {
			"0x4F",
			"†",
			"‡",
			"UNKNOWN",
			"///",
			"ERROR",
			"SECTOR 7",
			"99.9%",
			"👁",
			"null",
			"void",
			":::",
			"ø",
			"G...A...M...E",
			"SYSTEM_FAIL",
			"CORRUPTED",
		}

		local mainTextRunes = {
			"G4M3RHUB",
			"G-M-R-H-U-B",
			"0xGAMER",
			"HUB_ERROR",
			"G.A.M.E.R",
			"UNKNOWN_SOURCE",
		}

		local lastGlitchTime = 0

		connection = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			local elapsed = now - startTime

			-- Cryptic Text Glitching
			if elapsed > DELAY and elapsed < (DELAY + FADE_IN_DUR + HOLD_DUR) then
				if now - lastGlitchTime > math.random(0.05, 0.2) then
					lastGlitchTime = now

					-- 20% chance to glitch main text
					if math.random() > 0.5 then
						setMainText(mainTextRunes[math.random(1, #mainTextRunes)])
					else
						setMainText("GAMERHUB STUDIOS")
					end

					-- 30% chance to glitch sub text
					if math.random() > 0.7 then
						setSubText(runes[math.random(1, #runes)])
					else
						setSubText("PRESENTS")
					end
				end
			else
				setMainText("GAMERHUB STUDIOS")
				setSubText("PRESENTS")
			end

			-- 1. Initial Delay
			if elapsed < DELAY then
				setMainTransparency(1)
				setAberrationTransparency(1)
				setScale(0.9)
				return
			end

			local animTime = elapsed - DELAY

			-- 2. Fade In + Zoom In
			if animTime < FADE_IN_DUR then
				local alpha = animTime / FADE_IN_DUR
				local easedAlpha = easeOutExpo(alpha)

				setMainTransparency(1 - easedAlpha)
				setAberrationTransparency(1 - easedAlpha * 0.5)
				setScale(0.9 + (0.1 * easedAlpha))

				-- Drift
				local drift = 2 * (1 - easedAlpha)
				setRedPos(TEXT_BASE + UDim2.fromOffset(-drift, 0))
				setBluePos(TEXT_BASE + UDim2.fromOffset(drift, 0))

				setRedSubPos(SUB_BASE + UDim2.fromOffset(-drift, 0))
				setBlueSubPos(SUB_BASE + UDim2.fromOffset(drift, 0))

			-- 3. Hold + Subtle Float
			elseif animTime < (FADE_IN_DUR + HOLD_DUR) then
				local holdTime = animTime - FADE_IN_DUR
				local holdAlpha = holdTime / HOLD_DUR

				setMainTransparency(0)

				-- Slow continuous zoom
				setScale(1.0 + (0.05 * holdAlpha))

				-- Jitter/Glitch effect
				if math.random() > 0.9 then
					local jitter = 5
					local jX = math.random(-jitter, jitter)
					local jY = math.random(-jitter / 2, jitter / 2)

					setRedPos(TEXT_BASE + UDim2.fromOffset(jX, jY))
					setBluePos(TEXT_BASE + UDim2.fromOffset(jX, jY))

					setRedSubPos(SUB_BASE + UDim2.fromOffset(jX, jY))
					setBlueSubPos(SUB_BASE + UDim2.fromOffset(jX, jY))

					setAberrationTransparency(0.2)
				else
					-- Drift
					local drift = math.sin(now * 5) * 3
					setRedPos(TEXT_BASE + UDim2.fromOffset(drift, 0))
					setBluePos(TEXT_BASE + UDim2.fromOffset(-drift, 0))

					setRedSubPos(SUB_BASE + UDim2.fromOffset(drift, 0))
					setBlueSubPos(SUB_BASE + UDim2.fromOffset(-drift, 0))

					setAberrationTransparency(0.6)
				end

			-- 4. Fade Out + Zoom Out Fast
			elseif animTime < (FADE_IN_DUR + HOLD_DUR + FADE_OUT_DUR) then
				local fadeOutTime = animTime - (FADE_IN_DUR + HOLD_DUR)
				local alpha = fadeOutTime / FADE_OUT_DUR
				local easedAlpha = easeInQuad(alpha)

				setMainTransparency(easedAlpha)
				setAberrationTransparency(easedAlpha)
				setScale(1.05 + (0.1 * easedAlpha))

				-- Separate channels dramatically
				local sep = 20 * easedAlpha
				setRedPos(TEXT_BASE + UDim2.fromOffset(-sep, 0))
				setBluePos(TEXT_BASE + UDim2.fromOffset(sep, 0))

				setRedSubPos(SUB_BASE + UDim2.fromOffset(-sep, 0))
				setBlueSubPos(SUB_BASE + UDim2.fromOffset(sep, 0))
			else
				-- Finished
				if connection then
					connection:Disconnect()
					connection = nil
				end
				if props.onFinished then
					props.onFinished()
				end
			end
		end)

		return function()
			if connection then
				connection:Disconnect()
			end
		end
	end, {})

	-- Helper to create text layers
	local function CreateTextLayer(text, color, posBinding, transparency, zIndex)
		return React.createElement("TextLabel", {
			Text = text,
			Size = UDim2.fromScale(1, 0.2),
			Position = posBinding,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			TextColor3 = color,
			TextTransparency = transparency,
			Font = Enum.Font.Bodoni,
			TextScaled = true,
			ZIndex = zIndex,
		})
	end

	local function CreateSubTextLayer(text, color, posBinding, transparency, zIndex)
		return React.createElement("TextLabel", {
			Text = text,
			Size = UDim2.fromScale(1, 0.05),
			Position = posBinding,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			TextColor3 = color,
			TextTransparency = transparency,
			Font = Enum.Font.RobotoMono,
			TextScaled = true,
			ZIndex = zIndex,
		})
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		ZIndex = 100, -- Top layer
		BorderSizePixel = 0,
	}, {
		Container = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, {
			Scale = React.createElement("UIScale", {
				Scale = scale,
			}),

			-- Chromatic Aberration Layers
			RedLayer = CreateTextLayer(mainText, Color3.fromRGB(255, 0, 0), redPos, aberrationTransparency, 1),
			BlueLayer = CreateTextLayer(mainText, Color3.fromRGB(0, 255, 255), bluePos, aberrationTransparency, 1),

			RedSubLayer = CreateSubTextLayer(subText, Color3.fromRGB(255, 0, 0), redSubPos, aberrationTransparency, 1),
			BlueSubLayer = CreateSubTextLayer(
				subText,
				Color3.fromRGB(0, 255, 255),
				blueSubPos,
				aberrationTransparency,
				1
			),

			-- Main White Layer (Static Position base)
			MainText = React.createElement("TextLabel", {
				Text = mainText,
				Size = UDim2.fromScale(1, 0.2),
				Position = UDim2.fromScale(0.5, 0.45),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(240, 240, 240),
				TextTransparency = mainTransparency,
				Font = Enum.Font.Bodoni,
				TextScaled = true,
				ZIndex = 2,
			}, {
				Shadow = React.createElement("UIStroke", {
					Color = Color3.fromRGB(0, 0, 0),
					Thickness = 2,
					Transparency = mainTransparency,
				}),
			}),

			SubText = React.createElement("TextLabel", {
				Text = subText,
				Size = UDim2.fromScale(1, 0.05),
				Position = UDim2.fromScale(0.5, 0.6),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(180, 0, 0), -- Blood Red
				TextTransparency = mainTransparency,
				Font = Enum.Font.RobotoMono,
				TextScaled = true,
				ZIndex = 2,
			}),
		}),
	})
end

return SplashScreen
