local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local InventoryTypes = require(ReplicatedStorage.Shared.types.InventoryTypes)
local InventoryGrid = require(script.Parent.InventoryGrid)
local MenuButton = require(script.Parent.Parent.MenuButton)

type Props = {
	onClose: () -> (),
}

local function InventoryScreen(_props: Props)
	local gridConfig = {
		GridWidth = 10,
		GridHeight = 8,
		SlotSize = 40,
	}

	local items, setItems = React.useState({
		{
			Id = "handgun",
			Name = "LEMI Handgun",
			Description = "Standard issue handgun.",
			Image = "rbxassetid://6079455646",
			Size = { Width = 2, Height = 1 },
			Position = { X = 1, Y = 1 },
			Rotation = 0,
		},
		{
			Id = "ammo_handgun",
			Name = "Handgun Ammo",
			Description = "9mm rounds.",
			Image = "rbxassetid://6079455646",
			Size = { Width = 1, Height = 1 },
			Position = { X = 3, Y = 1 },
			Rotation = 0,
		},
		{
			Id = "herb_green",
			Name = "Green Herb",
			Description = "Restores a small amount of health.",
			Image = "rbxassetid://6079455646",
			Size = { Width = 1, Height = 1 },
			Position = { X = 1, Y = 2 },
			Rotation = 0,
		},
		-- Tetris Pack (Placeholders)
		{
			Id = "block_i",
			Name = "Block I",
			Description = "A straight Tetris block.",
			Image = "rbxassetid://130548239651753",
			Size = { Width = 4, Height = 1 },
			Position = { X = 5, Y = 1 },
			Rotation = 0,
		},
		{
			Id = "block_o",
			Name = "Block O",
			Description = "A square Tetris block.",
			Image = "rbxassetid://133014662741235",
			Size = { Width = 2, Height = 2 },
			Position = { X = 3, Y = 2 },
			Rotation = 0,
		},
		{
			Id = "block_t",
			Name = "Block T",
			Description = "A T-shaped Tetris block.",
			Image = "rbxassetid://126074344077179",
			Size = { Width = 3, Height = 2 },
			Position = { X = 6, Y = 2 },
			Rotation = 0,
		},
		{
			Id = "block_j",
			Name = "Block J",
			Description = "A J-shaped Tetris block.",
			Image = "rbxassetid://136874251086133",
			Size = { Width = 3, Height = 2 },
			Position = { X = 1, Y = 4 },
			Rotation = 0,
		},
		{
			Id = "block_l",
			Name = "Block L",
			Description = "An L-shaped Tetris block.",
			Image = "rbxassetid://112643159117945",
			Size = { Width = 3, Height = 2 },
			Position = { X = 5, Y = 4 },
			Rotation = 0,
		},
		{
			Id = "block_s",
			Name = "Block S",
			Description = "An S-shaped Tetris block.",
			Image = "rbxassetid://130307563873573",
			Size = { Width = 3, Height = 2 },
			Position = { X = 1, Y = 7 },
			Rotation = 0,
		},
		{
			Id = "block_z",
			Name = "Block Z",
			Description = "A Z-shaped Tetris block.",
			Image = "rbxassetid://101342692545664",
			Size = { Width = 3, Height = 2 },
			Position = { X = 5, Y = 7 },
			Rotation = 0,
		},
	})

	local selectedItem, setSelectedItem = React.useState(nil :: InventoryTypes.InventoryItem?)

	local handleSelectItem = function(itemId: string)
		local item = nil
		for _, i in ipairs(items) do
			if i.Id == itemId then
				item = i
				break
			end
		end
		setSelectedItem(item)
	end

	-- Function to rotate item
	local function handleRotateItem(itemId: string)
		setItems(function(prevItems)
			local newItems = {}
			for _, item in ipairs(prevItems) do
				if item.Id == itemId then
					local newItem = table.clone(item)
					newItem.Rotation = (item.Rotation + 90) % 360
					table.insert(newItems, newItem)
				else
					table.insert(newItems, item)
				end
			end
			return newItems
		end)
	end

	-- Helper to check collision
	local function checkCollision(targetItem, targetX, targetY, targetRotation, allItems)
		-- Check Bounds
		local width = (targetRotation == 90 or targetRotation == 270) and targetItem.Size.Height
			or targetItem.Size.Width
		local height = (targetRotation == 90 or targetRotation == 270) and targetItem.Size.Width
			or targetItem.Size.Height

		if
			targetX < 1
			or targetY < 1
			or (targetX + width - 1) > gridConfig.GridWidth
			or (targetY + height - 1) > gridConfig.GridHeight
		then
			return true -- Out of bounds
		end

		-- Check overlap with other items
		for _, other in ipairs(allItems) do
			if other.Id == targetItem.Id then
				continue
			end -- Skip self

			local otherWidth = (other.Rotation == 90 or other.Rotation == 270) and other.Size.Height or other.Size.Width
			local otherHeight = (other.Rotation == 90 or other.Rotation == 270) and other.Size.Width
				or other.Size.Height

			-- Standard AABB Collision
			local left1 = targetX
			local right1 = targetX + width - 1
			local top1 = targetY
			local bottom1 = targetY + height - 1

			local left2 = other.Position.X
			local right2 = other.Position.X + otherWidth - 1
			local top2 = other.Position.Y
			local bottom2 = other.Position.Y + otherHeight - 1

			if left1 <= right2 and right1 >= left2 and top1 <= bottom2 and bottom1 >= top2 then
				return true -- Collision detected
			end
		end

		return false
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, -- Invisible root container
		ZIndex = 10,
	}, {
		-- Simulated Blur Overlay (Darken)
		Overlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.7, -- Light dim
			ZIndex = 0,
		}),

		-- Main Container
		Container = React.createElement("Frame", {
			Size = UDim2.fromScale(0.9, 0.85),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			-- Top Tabs (Centered)
			TabsContainer = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.1),
				Position = UDim2.fromScale(0, 0),
				BackgroundTransparency = 1,
			}, {
				UIListLayout = React.createElement("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 60),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				TabInventory = React.createElement("TextLabel", {
					Text = "INVENTORY",
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextSize = 22,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					LayoutOrder = 1,
					Size = UDim2.fromOffset(140, 50),
				}, {
					-- Active Indicator
					Indicator = React.createElement("Frame", {
						Size = UDim2.fromScale(1, 0.05),
						Position = UDim2.fromScale(0, 1),
						BackgroundColor3 = Color3.fromRGB(200, 0, 0), -- RE Red Accent
						BorderSizePixel = 0,
					}),
				}),

				TabMap = React.createElement("TextLabel", {
					Text = "MAP",
					TextColor3 = Color3.fromRGB(100, 100, 100),
					TextSize = 22,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					LayoutOrder = 2,
					Size = UDim2.fromOffset(100, 50),
				}),

				TabFiles = React.createElement("TextLabel", {
					Text = "FILES",
					TextColor3 = Color3.fromRGB(100, 100, 100),
					TextSize = 22,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					LayoutOrder = 3,
					Size = UDim2.fromOffset(100, 50),
				}),
			}),

			-- Content Area
			Content = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.8),
				Position = UDim2.fromScale(0, 0.12),
				BackgroundTransparency = 1,
			}, {
				-- Left: Grid
				GridWrapper = React.createElement("Frame", {
					Size = UDim2.fromScale(0.65, 1),
					BackgroundTransparency = 1,
				}, {
					Grid = React.createElement(InventoryGrid, {
						Items = items,
						GridConfig = gridConfig,
						OnSelectItem = handleSelectItem,
						OnRotateItem = handleRotateItem,
						CheckCollision = function(targetItem, targetX, targetY)
							return checkCollision(targetItem, targetX, targetY, targetItem.Rotation, items)
						end,
						OnMoveItem = function(itemId, newX, newY)
							setItems(function(prevItems)
								local itemToMove
								for _, item in ipairs(prevItems) do
									if item.Id == itemId then
										itemToMove = item
										break
									end
								end

								if not itemToMove then
									return prevItems
								end

								if not checkCollision(itemToMove, newX, newY, itemToMove.Rotation, prevItems) then
									local newItems = {}
									for _, item in ipairs(prevItems) do
										if item.Id == itemId then
											local newItem = table.clone(item)
											newItem.Position = { X = newX, Y = newY }
											table.insert(newItems, newItem)
										else
											table.insert(newItems, item)
										end
									end
									return newItems
								else
									return prevItems
								end
							end)
						end,
					}),
				}),

				-- Divider
				Divider = React.createElement("Frame", {
					Position = UDim2.fromScale(0.67, 0.05),
					Size = UDim2.fromScale(0.002, 0.9), -- Relative width
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 0.8,
					BorderSizePixel = 0,
				}),

				-- Right: Details
				DetailsWrapper = React.createElement("Frame", {
					Size = UDim2.fromScale(0.3, 1),
					Position = UDim2.fromScale(0.7, 0),
					BackgroundTransparency = 1,
				}, {
					-- Item Preview
					PreviewBox = React.createElement("Frame", {
						Size = UDim2.fromScale(1, 0.4),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BackgroundTransparency = 0.6,
					}, {
						Image = React.createElement("ImageLabel", {
							Size = UDim2.fromScale(0.9, 0.9),
							Position = UDim2.fromScale(0.05, 0.05),
							BackgroundTransparency = 1,
							Image = selectedItem and selectedItem.Image or "",
							ImageColor3 = Color3.fromRGB(255, 255, 255),
							ScaleType = Enum.ScaleType.Fit,
						}),
					}),

					-- Item Info
					InfoBox = React.createElement("Frame", {
						Size = UDim2.fromScale(1, 0.55),
						Position = UDim2.fromScale(0, 0.45),
						BackgroundTransparency = 1,
					}, {
						UIListLayout = React.createElement("UIListLayout", {
							Padding = UDim.new(0, 10),
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),

						Name = React.createElement("TextLabel", {
							Text = selectedItem and string.upper(selectedItem.Name) or "",
							TextColor3 = Color3.fromRGB(255, 255, 255),
							TextSize = 32, -- Larger
							Font = Enum.Font.GothamBlack, -- Boler
							TextXAlignment = Enum.TextXAlignment.Left,
							Size = UDim2.fromScale(1, 0.15),
							BackgroundTransparency = 1,
							LayoutOrder = 1,
						}),

						Description = React.createElement("TextLabel", {
							Text = selectedItem and selectedItem.Description or "",
							TextColor3 = Color3.fromRGB(180, 180, 180),
							TextSize = 18,
							Font = Enum.Font.Gotham,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							TextWrapped = true,
							Size = UDim2.fromScale(1, 0.4),
							BackgroundTransparency = 1,
							LayoutOrder = 2,
						}),

						-- Actions Container
						Actions = selectedItem and React.createElement("Frame", {
							Size = UDim2.fromScale(1, 0.3),
							BackgroundTransparency = 1,
							LayoutOrder = 3,
						}, {
							UIListLayout = React.createElement("UIListLayout", {
								FillDirection = Enum.FillDirection.Horizontal,
								Padding = UDim.new(0, 10),
								SortOrder = Enum.SortOrder.LayoutOrder,
							}),

							UseBtn = React.createElement(MenuButton, {
								Text = "USE",
								Size = UDim2.fromScale(0.45, 1),
								LayoutOrder = 1,
								OnClick = function()
									print("Use", selectedItem.Name)
								end,
							}),

							DiscardBtn = React.createElement(MenuButton, {
								Text = "DISCARD",
								Size = UDim2.fromScale(0.45, 1),
								LayoutOrder = 2,
								OnClick = function()
									print("Discard", selectedItem.Name)
								end,
							}),
						}),
					}),
				}),
			}),

			-- Footer (Controls)
			Footer = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 0.05),
				Position = UDim2.fromScale(0, 0.95),
				BackgroundTransparency = 1,
			}, {
				Layout = React.createElement("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					Padding = UDim.new(0, 30),
				}),

				Control1 = React.createElement("TextLabel", {
					Text = "[LMB] SELECT",
					TextColor3 = Color3.fromRGB(200, 200, 200),
					TextSize = 16,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(120, 30),
				}),

				Control2 = React.createElement("TextLabel", {
					Text = "[RMB] ROTATE",
					TextColor3 = Color3.fromRGB(200, 200, 200),
					TextSize = 16,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(120, 30),
				}),

				Control3 = React.createElement("TextLabel", {
					Text = "[DRAG] MOVE",
					TextColor3 = Color3.fromRGB(200, 200, 200),
					TextSize = 16,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(120, 30),
				}),

				ControlClose = React.createElement("TextLabel", {
					Text = "[TAB] CLOSE",
					TextColor3 = Color3.fromRGB(200, 200, 200),
					TextSize = 16,
					Font = Enum.Font.GothamBold,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(120, 30),
				}),
			}),
		}),
	})
end

return InventoryScreen
