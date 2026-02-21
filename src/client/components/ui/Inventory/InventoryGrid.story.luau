local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local ReactRoblox = require(Packages["react-roblox"])

local InventoryGrid = require(script.Parent.InventoryGrid)

-- ═══════════════════════════════════════════════════════
-- MOCK DATA — Full grid with multiple items
-- ═══════════════════════════════════════════════════════
local MOCK_GRID_CONFIG = {
	GridWidth = 10,
	GridHeight = 7,
	SlotSize = 60,
}

local MOCK_ITEMS = {
	-- Row 1-2
	{
		Id = "pistol",
		Name = "M19 Pistol",
		Description = "A standard sidearm.",
		Image = "",
		Size = { Width = 3, Height = 2 },
		Position = { X = 1, Y = 1 },
		Rotation = 0,
	},
	{
		Id = "herb_green",
		Name = "Green Herb",
		Description = "Restores health.",
		Image = "",
		Size = { Width = 2, Height = 2 },
		Position = { X = 4, Y = 1 },
		Rotation = 0,
	},
	{
		Id = "herb_red",
		Name = "Red Herb",
		Description = "Combine with Green Herb.",
		Image = "",
		Size = { Width = 2, Height = 2 },
		Position = { X = 6, Y = 1 },
		Rotation = 0,
	},
	{
		Id = "flashlight",
		Name = "Flashlight",
		Description = "Illuminates dark areas.",
		Image = "",
		Size = { Width = 3, Height = 2 },
		Position = { X = 8, Y = 1 },
		Rotation = 0,
	},
	-- Row 3-4
	{
		Id = "shotgun",
		Name = "Shotgun",
		Description = "Pump-action shotgun.",
		Image = "",
		Size = { Width = 4, Height = 2 },
		Position = { X = 1, Y = 3 },
		Rotation = 0,
	},
	{
		Id = "ammo_handgun",
		Name = "Handgun Ammo",
		Description = "9mm rounds.",
		Image = "",
		Size = { Width = 2, Height = 2 },
		Position = { X = 5, Y = 3 },
		Rotation = 0,
	},
	{
		Id = "knife",
		Name = "Survival Knife",
		Description = "A sturdy knife.",
		Image = "",
		Size = { Width = 3, Height = 2 },
		Position = { X = 7, Y = 3 },
		Rotation = 0,
	},
	-- Row 5-6
	{
		Id = "first_aid",
		Name = "First Aid Kit",
		Description = "Full medical kit.",
		Image = "",
		Size = { Width = 2, Height = 2 },
		Position = { X = 1, Y = 5 },
		Rotation = 0,
	},
	{
		Id = "key_item",
		Name = "Rusty Key",
		Description = "An old key.",
		Image = "",
		Size = { Width = 2, Height = 2 },
		Position = { X = 3, Y = 5 },
		Rotation = 0,
	},
}

return {
	react = React,
	reactRoblox = ReactRoblox,
	controls = {},
	story = function(_props)
		return React.createElement("Frame", {
			Size = UDim2.fromOffset(
				MOCK_GRID_CONFIG.GridWidth * MOCK_GRID_CONFIG.SlotSize + 40,
				MOCK_GRID_CONFIG.GridHeight * MOCK_GRID_CONFIG.SlotSize + 40
			),
			BackgroundColor3 = Color3.fromRGB(15, 18, 15), -- Very dark background
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
		}, {
			Padding = React.createElement("UIPadding", {
				PaddingTop = UDim.new(0, 20),
				PaddingLeft = UDim.new(0, 20),
			}),
			Grid = React.createElement(InventoryGrid, {
				Items = MOCK_ITEMS,
				GridConfig = MOCK_GRID_CONFIG,
				OnSelectItem = function(itemId)
					print("[Story] Selected:", itemId)
				end,
				OnMoveItem = function(itemId, newX, newY)
					print("[Story] Move:", itemId, "to", newX, newY)
				end,
				OnRotateItem = function(itemId)
					print("[Story] Rotate:", itemId)
				end,
			}),
		})
	end,
}
