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
local InventoryScreen = require(script.Parent.Parent.ui.Inventory.InventoryScreen)
local MenuButton = require(script.Parent.Parent.ui.MenuButton)
local MenuStyledText = require(script.Parent.Parent.ui.MenuStyledText)
local UISignals = require(script.Parent.Parent.Parent.utils.Signals.UISignals)

local function MainMenu(props)
	local localPlayer = Players.LocalPlayer
	-- DEV: Skip menu for fast testing (revert "Splash" / false for production)
	local currentPage, setCurrentPage = React.useState("Menu")
	local isPlaying, setIsPlaying = React.useState(true)
	local isLoading, setIsLoading = React.useState(false) -- Loading State
	local inGamePage, setInGamePage = React.useState("None") -- "None", "Paused", "Settings", "Inventory"
	local selectedEpisode, setSelectedEpisode = React.useState("EPISODE 1: THE ARRIVAL")
	local isFirstPerson, setIsFirstPerson = React.useState(localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson)
	local gameTitle = "Fear of the Flesh"
	local gameSubtitle = "An Episodic Horror Experience"
	-- Signal App Loaded
	React.useEffect(function()
		if props.onAppLoaded then
			props.onAppLoaded()
		end
	end, {})

	-- Handle Input for Pausing and Inventory
	React.useEffect(function()
		if not isPlaying then
			return
		end

		local connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			-- Allow B even if game processed so the inventory toggle stays deterministic.
			if gameProcessed and input.KeyCode ~= Enum.KeyCode.B then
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
			elseif input.KeyCode == Enum.KeyCode.B then
				setInGamePage(function(prev)
					if prev == "None" then
						return "Inventory"
					elseif prev == "Inventory" then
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

	React.useEffect(function()
		local connection = UISignals.OpenSaveManager:Connect(function()
			if isPlaying then
				setInGamePage("SaveManagement")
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
				onManageSaves = function()
					setInGamePage("SaveManagement")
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

			InventoryScreen = (inGamePage == "Inventory") and React.createElement(InventoryScreen, {
				onClose = function()
					setInGamePage("None")
				end,
			}),

			SaveManagement = (inGamePage == "SaveManagement") and React.createElement(LoadGame, {
				mode = "MANAGE",
				onClose = function()
					setInGamePage("None")
				end,
				onLoadComplete = function()
					setInGamePage("None")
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
				Text = gameTitle,
				Size = UDim2.fromScale(0.4, 0.15),
				Position = UDim2.fromScale(0.08, 0.1),
				TextColor3 = Color3.fromRGB(180, 0, 0), -- Blood Red
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			SubtitleContainer = React.createElement("Frame", {
				Size = UDim2.fromScale(0.4, 0.04),
				Position = UDim2.fromScale(0.08, 0.23),
				BackgroundTransparency = 1,
			}, {
				Text = React.createElement(MenuStyledText, {
					Text = gameSubtitle,
					Size = UDim2.fromScale(1, 1),
					TextColor3 = Color3.fromRGB(150, 0, 0), -- Adjusted closer to screenshot
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 1,
				}),

				-- Horizontal Scanlines ("garisnya") overlapping the text
				Lines = React.createElement("Frame", {
					Size = UDim2.fromScale(0.8, 1), -- Span across the text area
					Position = UDim2.fromOffset(0, 0),
					BackgroundTransparency = 1,
					ZIndex = 3, -- Placed on top of the subtitle text
				}, {
					UIListLayout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0.15, 0), -- Distribute the lines evenly across the height
					}),
					Line1 = React.createElement("Frame", {
						Size = UDim2.new(1, 0, 0, 1),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BorderSizePixel = 0,
						BackgroundTransparency = 0.3,
					}),
					Line2 = React.createElement("Frame", {
						Size = UDim2.new(1, 0, 0, 1),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BorderSizePixel = 0,
						BackgroundTransparency = 0.3,
					}),
					Line3 = React.createElement("Frame", {
						Size = UDim2.new(1, 0, 0, 1),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BorderSizePixel = 0,
						BackgroundTransparency = 0.3,
					}),
					Line4 = React.createElement("Frame", {
						Size = UDim2.new(1, 0, 0, 1),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BorderSizePixel = 0,
						BackgroundTransparency = 0.3,
					}),
					Line5 = React.createElement("Frame", {
						Size = UDim2.new(1, 0, 0, 1),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BorderSizePixel = 0,
						BackgroundTransparency = 0.3,
					}),
				}),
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

				ManageSaves = React.createElement(MenuButton, {
					Text = "MANAGE SAVES",
					LayoutOrder = 3,
					OnClick = function()
						setCurrentPage("ManageSaves")
					end,
				}),

				EpisodeSelect = React.createElement(MenuButton, {
					Text = "EPISODE",
					LayoutOrder = 4,
					OnClick = function()
						setCurrentPage("EpisodeSelect")
					end,
				}),

				Settings = React.createElement(MenuButton, {
					Text = "SETTINGS",
					LayoutOrder = 5,
					OnClick = function()
						setCurrentPage("Settings")
					end,
				}),

				Credits = React.createElement(MenuButton, {
					Text = "CREDITS",
					LayoutOrder = 6,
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
			mode = "LOAD",
			onClose = function()
				setCurrentPage("Menu")
			end,
			onLoadComplete = function()
				setCurrentPage("Menu")
				setIsPlaying(true)
			end,
		}),

		ManageSaves = (currentPage == "ManageSaves") and React.createElement(LoadGame, {
			mode = "MANAGE",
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
