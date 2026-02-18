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
	
	-- Position bindings
	local redPos, setRedPos = React.useBinding(UDim2.fromScale(0.5, 0.45))
	local bluePos, setBluePos = React.useBinding(UDim2.fromScale(0.5, 0.45))
	
	local redSubPos, setRedSubPos = React.useBinding(UDim2.fromScale(0.5, 0.6))
	local blueSubPos, setBlueSubPos = React.useBinding(UDim2.fromScale(0.5, 0.6))
	
	-- Text Bindings
	local mainText, setMainText = React.useBinding("")
	local subText, setSubText = React.useBinding("")

	React.useEffect(function()
		local connection
		local startTime = os.clock()
		
		-- Animation Configuration
		local DELAY = 0.5
		local FADE_IN_DUR = 2.0
		local HOLD_DUR = 3.5 
		local FADE_OUT_DUR = 1.0
		
		local TARGET_MAIN = "GAMERHUB STUDIOS"
		local TARGET_SUB = "PRESENTS"
		
		-- Glitch Strings (Whole word replacement style, like LoadingScreen)
		local GLITCH_PHRASES = {
			"G4M3RHUB_ERR",
			"SYSTEM_FAIL",
			"0xGAMERHUB",
			"G A M E R H U B",
			"UNKNOWN_STUDIO",
			"CONNECTION_LOST",
			"G@M#RHUB",
			"/////",
			"FATAL_ERROR",
			"DON'T LOOK",
		}

		local SUB_GLITCH_PHRASES = {
			"P R E S E N T S",
			"UNKNOWN",
			"LOADING...",
			"ERROR",
			"0x00",
		}
		
		-- Glitch State
		local isGlitching = false
		local glitchEndTime = 0
		local nextGlitchTime = startTime + DELAY + FADE_IN_DUR + 0.5 -- Start glitches after reveal

		connection = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			local elapsed = now - startTime
			local animTime = elapsed - DELAY
			
			local currentMainText = ""
			local currentSubText = ""
			
			-- === Text Logic ===
			
			-- 1. Decrypt Phase (Reveal)
			if animTime < (FADE_IN_DUR + 0.5) then
				-- Fast Matrix Reveal
				local progress = math.clamp(animTime / FADE_IN_DUR, 0, 1)
				local solvedMain = math.floor(progress * #TARGET_MAIN)
				
				for i = 1, #TARGET_MAIN do
					if i <= solvedMain then
						currentMainText = currentMainText .. string.sub(TARGET_MAIN, i, i)
					else
						-- Random rune
						local r = math.random(33, 126) -- ASCII printable
						currentMainText = currentMainText .. string.char(r)
					end
				end
				
				-- Delayed Subtext
				local subProgress = math.clamp((progress - 0.2) / 0.8, 0, 1)
				local solvedSub = math.floor(subProgress * #TARGET_SUB)
				
				for i = 1, #TARGET_SUB do
					if i <= solvedSub then
						currentSubText = currentSubText .. string.sub(TARGET_SUB, i, i)
					else
						local r = math.random(33, 126)
						currentSubText = currentSubText .. string.char(r)
					end
				end
				
			-- 2. Hold Phase (With Whole-Word Glitch)
			elseif animTime < (FADE_IN_DUR + HOLD_DUR) then
				
				if isGlitching then
					if now > glitchEndTime then
						isGlitching = false
						nextGlitchTime = now + math.random(0.8, 2.5) -- Random interval
					else
						-- === GLITCH ACTIVE ===
						-- Hold a random phrase instead of flickering every frame
						-- We use math.floor(now * X) as a seed to hold the phrase for a few frames
						
						local seed = math.floor(now * 5) -- Change glitch phrase 5 times a second (slower flicker)
						local rng = Random.new(seed)
						
						currentMainText = GLITCH_PHRASES[rng:NextInteger(1, #GLITCH_PHRASES)]
						currentSubText = SUB_GLITCH_PHRASES[rng:NextInteger(1, #SUB_GLITCH_PHRASES)]
						
						-- Heavy Shake
						local jitter = 6
						local jX = math.random(-jitter, jitter)
						local jY = math.random(-jitter, jitter)
						setRedPos(UDim2.fromScale(0.5, 0.45) + UDim2.fromOffset(jX, jY))
						setBluePos(UDim2.fromScale(0.5, 0.45) + UDim2.fromOffset(-jX, -jY))
						
						setAberrationTransparency(0.4)
					end
				else
					-- Normal State
					currentMainText = TARGET_MAIN
					currentSubText = TARGET_SUB
					
					if now > nextGlitchTime then
						isGlitching = true
						glitchEndTime = now + math.random(0.1, 0.3) -- Glitch lasts 0.1 - 0.3s
					end
					
					-- Reset Aberration
					setAberrationTransparency(0.8)
					
					-- Smooth Drift (Visual logic handled below overrides positions anyway)
				end
			else
				-- Fade Out
				currentMainText = TARGET_MAIN
				currentSubText = TARGET_SUB
			end
			
			setMainText(currentMainText)
			setSubText(currentSubText)

			
			-- === Visual Animation Logic ===
			
			local TEXT_BASE = UDim2.fromScale(0.5, 0.45)
			local SUB_BASE = UDim2.fromScale(0.5, 0.6)
			
			-- 1. Initial Delay
			if elapsed < DELAY then
				setMainTransparency(1)
				setAberrationTransparency(1)
				setScale(0.9)
				return
			end
			
			-- 2. Fade In + Zoom In
			if animTime < FADE_IN_DUR then
				local alpha = animTime / FADE_IN_DUR
				local easedAlpha = easeOutExpo(alpha)
				
				setMainTransparency(1 - easedAlpha)
				-- Aberration fades out
				if not isGlitching then
					setAberrationTransparency(1 - easedAlpha * 0.5)
				end
				setScale(0.9 + (0.1 * easedAlpha))
				
				local drift = 2 * (1 - easedAlpha)
				setRedPos(TEXT_BASE + UDim2.fromOffset(-drift, 0))
				setBluePos(TEXT_BASE + UDim2.fromOffset(drift, 0))
				setRedSubPos(SUB_BASE + UDim2.fromOffset(-drift, 0))
				setBlueSubPos(SUB_BASE + UDim2.fromOffset(drift, 0))
				
			-- 3. Hold
			elseif animTime < (FADE_IN_DUR + HOLD_DUR) then
				local holdTime = animTime - FADE_IN_DUR
				local holdAlpha = holdTime / HOLD_DUR
				
				setMainTransparency(0)
				setScale(1.0 + (0.05 * holdAlpha))
				
				if not isGlitching then
					-- Smooth subtle drift
					local drift = math.sin(now * 2) * 2
					setRedPos(TEXT_BASE + UDim2.fromOffset(drift, 0))
					setBluePos(TEXT_BASE + UDim2.fromOffset(-drift, 0))
					
					setRedSubPos(SUB_BASE + UDim2.fromOffset(drift, 0))
					setBlueSubPos(SUB_BASE + UDim2.fromOffset(-drift, 0))
				end
				
			-- 4. Fade Out
			elseif animTime < (FADE_IN_DUR + HOLD_DUR + FADE_OUT_DUR) then
				local fadeOutTime = animTime - (FADE_IN_DUR + HOLD_DUR)
				local alpha = fadeOutTime / FADE_OUT_DUR
				local easedAlpha = easeInQuad(alpha)
				
				setMainTransparency(easedAlpha)
				setAberrationTransparency(easedAlpha)
				setScale(1.05 + (0.1 * easedAlpha))
				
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
	local function CreateTextLayer(textBinding, color, posBinding, transparency, zIndex)
		return React.createElement("TextLabel", {
			Text = textBinding,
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

    local function CreateSubTextLayer(textBinding, color, posBinding, transparency, zIndex)
		return React.createElement("TextLabel", {
			Text = textBinding,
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
			BlueSubLayer = CreateSubTextLayer(subText, Color3.fromRGB(0, 255, 255), blueSubPos, aberrationTransparency, 1),

			-- Main White Layer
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
				})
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
		})
	})
end

return SplashScreen
