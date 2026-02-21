local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local Credits = require(script.Parent.Credits)
local Settings = require(script.Parent.Settings)
local LoadGame = require(script.Parent.LoadGame)
local EpisodeSelect = require(script.Parent.EpisodeSelect)
local LoadingScreen = require(script.Parent.LoadingScreen)
local SplashScreen = require(script.Parent.SplashScreen)
local HUD = require(script.Parent.HUD)
local PauseMenu = require(script.Parent.PauseMenu)
local MenuButton = require(script.Parent.MenuButton)

local function MenuStyledText(props)
	local textColor = props.TextColor3 or Color3.fromRGB(180, 180, 180)
	local textTransparency = props.TextTransparency or 0
	local textXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local shadowTransparency = props.ShadowTransparency or 0.5
	local zIndex = props.ZIndex or 1
	local anchorPoint = props.AnchorPoint or Vector2.new(0, 0)

	return React.createElement("Frame", {
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = anchorPoint,
		BackgroundTransparency = 1,
		ZIndex = zIndex,
	}, {
		Shadow = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(0, 0, 0),
			TextTransparency = shadowTransparency,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = textXAlignment,
			ZIndex = zIndex,
		}),
		Main = React.createElement("TextLabel", {
			Text = props.Text,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			TextColor3 = textColor,
			TextTransparency = textTransparency,
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = textXAlignment,
			ZIndex = zIndex + 1,
		}),
	})
end

local function MainMenu()
	local localPlayer = Players.LocalPlayer
	local currentPage, setCurrentPage = React.useState("Splash")
	local isPlaying, setIsPlaying = React.useState(false)
	local isLoading, setIsLoading = React.useState(false) -- Loading State
	local inGamePage, setInGamePage = React.useState("None") -- "None", "Paused", "Settings"
	local selectedEpisode, setSelectedEpisode = React.useState("EPISODE 1: THE ARRIVAL")
	local isFirstPerson, setIsFirstPerson = React.useState(localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson)

	-- Handle Input for Pausing
	React.useEffect(function()
		if not isPlaying then
			return
		end

		local connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then
				return
			end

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

	React.useEffect(function()
		local connection = localPlayer:GetPropertyChangedSignal("CameraMode"):Connect(function()
			setIsFirstPerson(localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson)
		end)

		return function()
			connection:Disconnect()
		end
	end, {})

	-- Handle Mouse Behavior based on UI state
	React.useEffect(function()
		if isPlaying then
			if inGamePage == "None" then
				if isFirstPerson then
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
		else
			UserInputService.MouseIconEnabled = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end, { isPlaying, inGamePage, isFirstPerson })

	if isLoading then
		return React.createElement("ScreenGui", {
			IgnoreGuiInset = true,
			ResetOnSpawn = false,
			DisplayOrder = 100, -- Ensure it's on top
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		}, {
			LoadingScreen = React.createElement(LoadingScreen, {
				onFinished = function()
					setIsLoading(false)
					setIsPlaying(true)
				end,
			}),
		})
	end

	if isPlaying then
		return React.createElement("ScreenGui", {
			IgnoreGuiInset = true,
			ResetOnSpawn = false,
			DisplayOrder = 10,
		}, {
			HUD = (inGamePage == "None") and React.createElement(HUD),

			PauseMenu = (inGamePage == "Paused") and React.createElement(PauseMenu, {
				onResume = function()
					setInGamePage("None")
				end,
				onSettings = function()
					setInGamePage("Settings")
				end,
				onEpisodeSelect = function()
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
		DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		Menu = (currentPage == "Menu") and React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(5, 5, 5), -- Deep black/grey
			BorderSizePixel = 0,
		}, {
			-- Vignette Effect (Top/Bottom gradient simulation)
			VignetteTop = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.2),
				Position = UDim2.fromScale(0, 0),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				ZIndex = 0,
			}),
			VignetteBottom = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.2),
				Position = UDim2.fromScale(0, 0.8),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				ZIndex = 0,
			}),

			-- Title Area
			Title = React.createElement(MenuStyledText, {
				Text = "Warto",
				Size = UDim2.fromScale(0.4, 0.15),
				Position = UDim2.fromScale(0.08, 0.1),
				TextColor3 = Color3.fromRGB(180, 0, 0), -- Blood Red
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			Subtitle = React.createElement(MenuStyledText, {
				Text = "An Episodic Horror Experience",
				Size = UDim2.fromScale(0.4, 0.04),
				Position = UDim2.fromScale(0.08, 0.23),
				TextColor3 = Color3.fromRGB(140, 0, 0), -- Slightly darker red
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
						setIsLoading(true)
					end,
				}),

				LoadGame = React.createElement(MenuButton, {
					Text = "LOAD GAME",
					LayoutOrder = 2,
					OnClick = function()
						setCurrentPage("LoadGame")
					end,
				}),

				EpisodeSelect = React.createElement(MenuButton, {
					Text = "EPISODE",
					LayoutOrder = 3,
					OnClick = function()
						setCurrentPage("EpisodeSelect")
					end,
				}),

				Settings = React.createElement(MenuButton, {
					Text = "SETTINGS",
					LayoutOrder = 4,
					OnClick = function()
						setCurrentPage("Settings")
					end,
				}),

				Credits = React.createElement(MenuButton, {
					Text = "CREDITS",
					LayoutOrder = 5,
					OnClick = function()
						setCurrentPage("Credits")
					end,
				}),
			}),

			-- Footer text
			Version = React.createElement(MenuStyledText, {
				Text = "v0.1.0 ALPHA BUILD",
				Size = UDim2.fromScale(0.2, 0.05),
				Position = UDim2.fromScale(0.95, 0.95),
				AnchorPoint = Vector2.new(1, 1),
				TextColor3 = Color3.fromRGB(100, 100, 100),
				TextXAlignment = Enum.TextXAlignment.Right,
			}),

			-- Selected Episode Display
			SelectedEpisode = React.createElement(MenuStyledText, {
				Text = "SELECTED: " .. selectedEpisode,
				Size = UDim2.fromScale(0.3, 0.04),
				Position = UDim2.fromScale(0.95, 0.9),
				AnchorPoint = Vector2.new(1, 1),
				TextColor3 = Color3.fromRGB(150, 0, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
		}),

		Settings = (currentPage == "Settings") and React.createElement(Settings, {
			onClose = function()
				setCurrentPage("Menu")
			end,
		}),

		LoadGame = (currentPage == "LoadGame") and React.createElement(LoadGame, {
			onClose = function()
				setCurrentPage("Menu")
			end,
		}),

		EpisodeSelect = (currentPage == "EpisodeSelect") and React.createElement(EpisodeSelect, {
			onClose = function()
				setCurrentPage("Menu")
			end,
			onSelectEpisode = function(episodeTitle)
				setSelectedEpisode(episodeTitle)
				setCurrentPage("Menu")
			end,
		}),

		Credits = (currentPage == "Credits") and React.createElement(Credits, {
			onClose = function()
				setCurrentPage("Menu")
			end,
		}),

		SplashScreen = (currentPage == "Splash") and React.createElement(SplashScreen, {
			onFinished = function()
				setCurrentPage("Menu")
			end,
		}),
	})
end

return MainMenu
