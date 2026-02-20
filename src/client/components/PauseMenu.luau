local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local MenuButton = require(script.Parent.MenuButton)

local function MenuStyledText(props)
	local textColor = props.TextColor3 or Color3.fromRGB(180, 180, 180)
	local textXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left

	return React.createElement("Frame", {
		Size = props.Size,
		Position = props.Position,
		BackgroundTransparency = 1,
		ZIndex = props.ZIndex or 2,
	}, {
		Shadow = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(0, 0, 0),
			TextTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = textXAlignment,
			ZIndex = props.ZIndex or 2,
		}),
		Main = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			TextColor3 = textColor,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = textXAlignment,
			ZIndex = (props.ZIndex or 2) + 1,
		}),
	})
end

local function PauseMenu(props)
	-- Effect: Add Blur to Lighting when mounted
	React.useEffect(function()
		local blurEffect = Instance.new("BlurEffect")
		blurEffect.Size = 20
		blurEffect.Parent = game:GetService("Lighting")

		return function()
			blurEffect:Destroy()
		end
	end, {})

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 10,
	}, {
		-- Dark Overlay (Background)
		Overlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.5,
			ZIndex = 1,
		}),

		-- Content Container (Foreground)
		Content = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			-- Header Line
			HeaderLine = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, 2),
				Position = UDim2.fromScale(0, 0.15),
				BackgroundColor3 = Color3.fromRGB(150, 0, 0),
				BorderSizePixel = 0,
			}),

			Title = React.createElement(MenuStyledText, {
				Text = "PAUSED",
				Size = UDim2.fromScale(0.4, 0.1),
				Position = UDim2.fromScale(0.05, 0.03),
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			-- Menu Options List (Reusing MenuButton for consistency)
			ButtonList = React.createElement("Frame", {
				Size = UDim2.fromScale(0.3, 0.5),
				Position = UDim2.fromScale(0.1, 0.4),
				BackgroundTransparency = 1,
			}, {
				UIListLayout = React.createElement("UIListLayout", {
					Padding = UDim.new(0, 15),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				Resume = React.createElement(MenuButton, {
					Text = "RESUME",
					LayoutOrder = 1,
					OnClick = props.onResume,
				}),

				Settings = React.createElement(MenuButton, {
					Text = "OPTIONS",
					LayoutOrder = 2,
					OnClick = props.onSettings,
				}),

				Quit = React.createElement(MenuButton, {
					Text = "EXIT TO MENU",
					LayoutOrder = 3,
					OnClick = function()
						if props.onQuit then
							props.onQuit()
						elseif props.onEpisodeSelect then -- Fallback if onQuit not passed but onEpisodeSelect is (based on MainMenu logic)
							props.onEpisodeSelect()
						end
					end,
				}),
			}),
		})
	})
end

return PauseMenu
