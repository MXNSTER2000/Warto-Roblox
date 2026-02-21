local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local ReactRoblox = require(Packages["react-roblox"])

local InventoryItem = require(script.Parent.InventoryItem)

-- ═══════════════════════════════════════════════════════
-- MOCK DATA — Various item configurations to preview
-- ═══════════════════════════════════════════════════════
local MOCK_GRID_CONFIG = {
	GridWidth = 10,
	GridHeight = 7,
	SlotSize = 60,
}

return {
	react = React,
	reactRoblox = ReactRoblox,
	controls = {},
	story = function(_props)
		-- All items shown side-by-side in different states
		return React.createElement("Frame", {
			Size = UDim2.fromOffset(700, 500),
			BackgroundColor3 = Color3.fromRGB(20, 22, 20),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
		}, {
			-- ══════════ ROW 1: Normal State ══════════
			NormalLabel = React.createElement("TextLabel", {
				Position = UDim2.fromOffset(10, 5),
				Size = UDim2.fromOffset(200, 20),
				BackgroundTransparency = 1,
				Text = "NORMAL",
				TextColor3 = Color3.fromRGB(180, 180, 180),
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			-- 1x1
			Normal_1x1 = React.createElement(InventoryItem, {
				Item = {
					Id = "herb",
					Name = "Herb",
					Description = "",
					Image = "",
					Size = { Width = 1, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				PositionOverride = UDim2.fromOffset(10, 30),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			-- 2x1
			Normal_2x1 = React.createElement(InventoryItem, {
				Item = {
					Id = "pistol",
					Name = "Pistol",
					Description = "",
					Image = "",
					Size = { Width = 2, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				PositionOverride = UDim2.fromOffset(80, 30),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			-- 2x2
			Normal_2x2 = React.createElement(InventoryItem, {
				Item = {
					Id = "medkit",
					Name = "First Aid",
					Description = "",
					Image = "",
					Size = { Width = 2, Height = 2 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				PositionOverride = UDim2.fromOffset(210, 30),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			-- 3x1
			Normal_3x1 = React.createElement(InventoryItem, {
				Item = {
					Id = "shotgun",
					Name = "Shotgun",
					Description = "",
					Image = "",
					Size = { Width = 3, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				PositionOverride = UDim2.fromOffset(350, 30),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),

			-- ══════════ ROW 2: Selected State ══════════
			SelectedLabel = React.createElement("TextLabel", {
				Position = UDim2.fromOffset(10, 165),
				Size = UDim2.fromOffset(200, 20),
				BackgroundTransparency = 1,
				Text = "SELECTED",
				TextColor3 = Color3.fromRGB(255, 255, 100),
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Selected_1x1 = React.createElement(InventoryItem, {
				Item = {
					Id = "herb_s",
					Name = "Herb",
					Description = "",
					Image = "",
					Size = { Width = 1, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = true,
				PositionOverride = UDim2.fromOffset(10, 190),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			Selected_2x1 = React.createElement(InventoryItem, {
				Item = {
					Id = "pistol_s",
					Name = "Pistol",
					Description = "",
					Image = "",
					Size = { Width = 2, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = true,
				PositionOverride = UDim2.fromOffset(80, 190),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			Selected_2x2 = React.createElement(InventoryItem, {
				Item = {
					Id = "medkit_s",
					Name = "First Aid",
					Description = "",
					Image = "",
					Size = { Width = 2, Height = 2 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = true,
				PositionOverride = UDim2.fromOffset(210, 190),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),

			-- ══════════ ROW 3: Ghost / Dragging State ══════════
			GhostLabel = React.createElement("TextLabel", {
				Position = UDim2.fromOffset(10, 325),
				Size = UDim2.fromOffset(200, 20),
				BackgroundTransparency = 1,
				Text = "GHOST (DRAGGING)",
				TextColor3 = Color3.fromRGB(100, 200, 255),
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Ghost_Valid = React.createElement(InventoryItem, {
				Item = {
					Id = "pistol_g",
					Name = "Pistol",
					Description = "",
					Image = "",
					Size = { Width = 2, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				IsGhost = true,
				IsValidPlacement = true,
				PositionOverride = UDim2.fromOffset(10, 350),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			Ghost_Invalid = React.createElement(InventoryItem, {
				Item = {
					Id = "pistol_gi",
					Name = "Pistol",
					Description = "",
					Image = "",
					Size = { Width = 2, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 0,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				IsGhost = true,
				IsValidPlacement = false,
				PositionOverride = UDim2.fromOffset(160, 350),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),
			Ghost_Rotated = React.createElement(InventoryItem, {
				Item = {
					Id = "shotgun_gr",
					Name = "Shotgun",
					Description = "",
					Image = "",
					Size = { Width = 3, Height = 1 },
					Position = { X = 1, Y = 1 },
					Rotation = 90,
				},
				GridConfig = MOCK_GRID_CONFIG,
				IsSelected = false,
				IsGhost = true,
				IsValidPlacement = true,
				PositionOverride = UDim2.fromOffset(310, 350),
				OnClick = function() end,
				OnContextMenu = function() end,
			}),

			-- ══════════ Labels for Ghost sub-states ══════════
			ValidLabel = React.createElement("TextLabel", {
				Position = UDim2.fromOffset(10, 415),
				Size = UDim2.fromOffset(120, 16),
				BackgroundTransparency = 1,
				Text = "Valid Placement",
				TextColor3 = Color3.fromRGB(100, 255, 100),
				TextSize = 11,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			InvalidLabel = React.createElement("TextLabel", {
				Position = UDim2.fromOffset(160, 415),
				Size = UDim2.fromOffset(120, 16),
				BackgroundTransparency = 1,
				Text = "Invalid Placement",
				TextColor3 = Color3.fromRGB(255, 80, 80),
				TextSize = 11,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			RotatedLabel = React.createElement("TextLabel", {
				Position = UDim2.fromOffset(310, 415),
				Size = UDim2.fromOffset(120, 16),
				BackgroundTransparency = 1,
				Text = "Rotated 90°",
				TextColor3 = Color3.fromRGB(180, 180, 255),
				TextSize = 11,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		})
	end,
}
