local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local MenuButton = require(script.Parent.Parent.ui.MenuButton)
local MenuStyledText = require(script.Parent.Parent.ui.MenuStyledText)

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
				TextXAlignment = Enum.TextXAlignment.Right,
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

				ManageSaves = React.createElement(MenuButton, {
					Text = "SAVE MANAGEMENT",
					LayoutOrder = 3,
					OnClick = props.onManageSaves,
				}),

				Quit = React.createElement(MenuButton, {
					Text = "EXIT TO MENU",
					LayoutOrder = 4,
					OnClick = function()
						if props.onQuit then
							props.onQuit()
						elseif props.onEpisodeSelect then -- Fallback if onQuit not passed but onEpisodeSelect is (based on MainMenu logic)
							props.onEpisodeSelect()
						end
					end,
				}),
			}),
		}),
	})
end

return PauseMenu
