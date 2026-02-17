local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local Credits = require(script.Parent.Credits)
local Settings = require(script.Parent.Settings)
local PauseMenu = require(script.Parent.PauseMenu)
local MenuButton = require(script.Parent.MenuButton)

local function MainMenu()
	local currentPage, setCurrentPage = React.useState("Menu")
	local isPlaying, setIsPlaying = React.useState(false)
	local inGamePage, setInGamePage = React.useState("None") -- "None", "Paused", "Settings"

	-- Handle Input for Pausing
	React.useEffect(function()
		if not isPlaying then
			return
		end

		local connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if input.KeyCode == Enum.KeyCode.P then
				setInGamePage(function(prev)
					if prev == "None" then
						return "Paused"
					elseif prev == "Paused" then
						return "None"
					end
					return prev
				end)
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { isPlaying })

	-- Handle Mouse Behavior based on UI state
	React.useEffect(function()
		if isPlaying then
			if inGamePage == "None" then
				UserInputService.MouseIconEnabled = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			else
				UserInputService.MouseIconEnabled = true
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		else
			UserInputService.MouseIconEnabled = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end, { isPlaying, inGamePage })

	if isPlaying then
		return React.createElement("ScreenGui", {
			IgnoreGuiInset = true,
			ResetOnSpawn = false,
			DisplayOrder = 10,
		}, {
			PauseMenu = (inGamePage == "Paused") and React.createElement(PauseMenu, {
				onResume = function()
					setInGamePage("None")
				end,
				onSettings = function()
					setInGamePage("Settings")
				end,
				onQuit = function()
					setIsPlaying(false)
					setInGamePage("None")
					setCurrentPage("Menu")
				end,
			}),

			Settings = (inGamePage == "Settings") and React.createElement(Settings, {
				onClose = function()
					setInGamePage("Paused")
				end,
			}),
		})
	end

	return React.createElement("ScreenGui", {
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
	}, {
		Menu = (currentPage == "Menu") and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(5, 5, 5), -- Deep black/grey
			BorderSizePixel = 0,
		}, {
			-- Vignette Effect (Top/Bottom gradient simulation)
			VignetteTop = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0.2, 0),
				Position = UDim2.fromScale(0, 0),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				ZIndex = 0,
			}),
			VignetteBottom = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0.2, 0),
				Position = UDim2.fromScale(0, 0.8),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				ZIndex = 0,
			}),

			-- Title Area
			Title = React.createElement("TextLabel", {
				Text = "Warto",
				Size = UDim2.fromScale(0.4, 0.15),
				Position = UDim2.fromScale(0.08, 0.1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(180, 0, 0), -- Blood Red
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			Subtitle = React.createElement("TextLabel", {
				Text = "An Episodic Horror Experience",
				Size = UDim2.fromScale(0.4, 0.04),
				Position = UDim2.fromScale(0.08, 0.23),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(140, 0, 0), -- Slightly darker red
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			-- Menu Options List
			ButtonList = React.createElement("Frame", {
				Size = UDim2.fromScale(0.3, 0.5),
				Position = UDim2.fromScale(0.1, 0.4),
				BackgroundTransparency = 1,
			}, {
				UIListLayout = React.createElement("UIListLayout", {
					Padding = UDim.new(0, 15),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				StartGame = React.createElement(MenuButton, {
					Text = "NEW GAME",
					LayoutOrder = 1,
					OnClick = function()
						setIsPlaying(true)
					end,
				}),

				LoadGame = React.createElement(MenuButton, {
					Text = "LOAD GAME",
					LayoutOrder = 2,
					OnClick = function()
						print("Load Game clicked")
					end,
				}),

				Settings = React.createElement(MenuButton, {
					Text = "OPTIONS",
					LayoutOrder = 3,
					OnClick = function()
						setCurrentPage("Settings")
					end,
				}),

				Credits = React.createElement(MenuButton, {
					Text = "CREDITS",
					LayoutOrder = 4,
					OnClick = function()
						setCurrentPage("Credits")
					end,
				}),

				Quit = React.createElement(MenuButton, {
					Text = "QUIT GAME",
					LayoutOrder = 5,
					OnClick = function()
						game:Shutdown()
					end,
				}),
			}),

			-- Footer text
			Version = React.createElement("TextLabel", {
				Text = "v0.1.0 ALPHA BUILD",
				Size = UDim2.fromScale(0.2, 0.05),
				Position = UDim2.fromScale(0.95, 0.95),
				AnchorPoint = Vector2.new(1, 1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(100, 100, 100),
				TextScaled = true,
				Font = Enum.Font.RobotoMono,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
		}),

		Settings = (currentPage == "Settings") and React.createElement(Settings, {
			onClose = function()
				setCurrentPage("Menu")
			end,
		}),

		Credits = (currentPage == "Credits") and React.createElement(Credits, {
			onClose = function()
				setCurrentPage("Menu")
			end,
		}),
	})
end

return MainMenu
