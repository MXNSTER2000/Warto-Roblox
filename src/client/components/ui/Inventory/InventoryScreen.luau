local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local InventoryTypes = require(ReplicatedStorage.Shared.types.InventoryTypes)
local RuntimeStateController = require(script.Parent.Parent.Parent.controllers.RuntimeStateController)
local InventoryGrid = require(script.Parent.InventoryGrid)
local MenuButton = require(script.Parent.Parent.MenuButton)

type Props = {
	onClose: () -> (),
}

local function InventoryScreen(_props: Props)
	local runtimeState, setRuntimeState = React.useState(RuntimeStateController.GetState())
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
	local activeTab, setActiveTab = React.useState("INVENTORY") -- "INVENTORY" | "MAP" | "FILES"

	React.useEffect(function()
		return RuntimeStateController.Subscribe(function(nextState)
			setRuntimeState(nextState)
		end)
	end, {})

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

	-- Helper to check collision (defined before handleRotateItem so it can be used there)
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

	-- Function to rotate item (always allowed — revert happens on failed drop)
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

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, -- Invisible root container
		ZIndex = 10,
	}, {
		-- Simulated Blur Overlay (Darken)
		Overlay = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.35, -- Darker, more atmospheric
			ZIndex = 0,
		}),

		-- Objective Placeholder (Top Left)
		ObjectiveContainer = React.createElement("Frame", {
			Size = UDim2.fromOffset(300, 40),
			Position = UDim2.fromOffset(40, 40),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Icon = React.createElement("TextLabel", {
				Text = "▶",
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				Size = UDim2.fromOffset(20, 40),
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 0),
			}),
			Text = React.createElement("TextLabel", {
				Text = runtimeState.CurrentObjectiveText,
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 18,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.fromOffset(270, 40),
				Position = UDim2.fromOffset(30, 0),
				BackgroundTransparency = 1,
			}),
			-- Small line under objective like in RE7
			Line = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, 1),
				Position = UDim2.fromScale(0, 1),
				BackgroundColor3 = Color3.fromRGB(200, 200, 200),
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
			}),
		}),

		-- Right Side Content Layout
		RightPanel = React.createElement("Frame", {
			Size = UDim2.new(0, 480, 1, 0), -- Wider to accommodate more padding
			Position = UDim2.fromScale(1, 0),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0), -- Recombined background
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 1, -- Base background index
		}, {
			-- Vertical Line separating inventory from game world
			VerticalDivider = React.createElement("Frame", {
				Size = UDim2.new(0, 1, 1, 0),
				Position = UDim2.fromScale(0, 0),
				BackgroundColor3 = Color3.fromRGB(200, 200, 200),
				BackgroundTransparency = 0.7,
				BorderSizePixel = 0,
				ZIndex = 2,
			}),

			-- Inner Content — top-aligned so tabs don't shift between tab switches
			CenterContent = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.fromScale(0, 0),
				BackgroundTransparency = 1,
			}, {
				UIListLayout = React.createElement("UIListLayout", {
					FillDirection = Enum.FillDirection.Vertical,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				Padding = React.createElement("UIPadding", {
					PaddingTop = UDim.new(0, 40),
					PaddingLeft = UDim.new(0, 40),
					PaddingRight = UDim.new(0, 40),
				}),

				-- Tabs
				TabsContainer = React.createElement("Frame", {
					Size = UDim2.new(1, 0, 0, 50),
					BackgroundTransparency = 1,
					LayoutOrder = 1,
				}, {
					UIListLayout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						Padding = UDim.new(0, 30),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),

					TabInventory = React.createElement("TextButton", {
						Text = "INVENTORY",
						TextColor3 = activeTab == "INVENTORY" and Color3.fromRGB(255, 255, 255)
							or Color3.fromRGB(120, 120, 120),
						TextSize = 20,
						Font = Enum.Font.Bodoni,
						BackgroundTransparency = 1,
						LayoutOrder = 1,
						Size = UDim2.fromOffset(120, 50),
						ZIndex = 2,
						[React.Event.MouseButton1Click] = function()
							setActiveTab("INVENTORY")
						end,
					}, {
						Indicator = activeTab == "INVENTORY" and React.createElement("Frame", {
							Size = UDim2.fromScale(1, 0.05),
							Position = UDim2.fromScale(0, 1),
							BackgroundColor3 = Color3.fromRGB(180, 20, 20),
							BorderSizePixel = 0,
							ZIndex = 2,
						}) or nil,
					}),

					TabMap = React.createElement("TextButton", {
						Text = "MAP",
						TextColor3 = activeTab == "MAP" and Color3.fromRGB(255, 255, 255)
							or Color3.fromRGB(120, 120, 120),
						TextSize = 20,
						Font = Enum.Font.Bodoni,
						BackgroundTransparency = 1,
						LayoutOrder = 2,
						Size = UDim2.fromOffset(80, 50),
						ZIndex = 2,
						[React.Event.MouseButton1Click] = function()
							setActiveTab("MAP")
						end,
					}, {
						Indicator = activeTab == "MAP" and React.createElement("Frame", {
							Size = UDim2.fromScale(1, 0.05),
							Position = UDim2.fromScale(0, 1),
							BackgroundColor3 = Color3.fromRGB(180, 20, 20),
							BorderSizePixel = 0,
							ZIndex = 2,
						}) or nil,
					}),

					TabFiles = React.createElement("TextButton", {
						Text = "FILES",
						TextColor3 = activeTab == "FILES" and Color3.fromRGB(255, 255, 255)
							or Color3.fromRGB(120, 120, 120),
						TextSize = 20,
						Font = Enum.Font.Bodoni,
						BackgroundTransparency = 1,
						LayoutOrder = 3,
						Size = UDim2.fromOffset(80, 50),
						ZIndex = 2,
						[React.Event.MouseButton1Click] = function()
							setActiveTab("FILES")
						end,
					}, {
						Indicator = activeTab == "FILES" and React.createElement("Frame", {
							Size = UDim2.fromScale(1, 0.05),
							Position = UDim2.fromScale(0, 1),
							BackgroundColor3 = Color3.fromRGB(180, 20, 20),
							BorderSizePixel = 0,
							ZIndex = 2,
						}) or nil,
					}),
				}),

				Spacer1 = React.createElement(
					"Frame",
					{ Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, LayoutOrder = 2 }
				),

				-- ═══════════ TAB CONTENT ═══════════
				-- INVENTORY TAB
				GridWrapper = activeTab == "INVENTORY"
						and React.createElement("Frame", {
							Size = UDim2.fromOffset(400, 320),
							BackgroundTransparency = 1,
							LayoutOrder = 3,
						}, {
							Grid = React.createElement(InventoryGrid, {
								Items = items,
								GridConfig = gridConfig,
								ZIndexOverride = 2,
								OnSelectItem = handleSelectItem,
								OnRotateItem = handleRotateItem,
								CheckCollision = function(targetItem, targetX, targetY)
									return checkCollision(targetItem, targetX, targetY, targetItem.Rotation, items)
								end,
								OnMoveItem = function(itemId, newX, newY, originalRotation)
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

										if
											not checkCollision(itemToMove, newX, newY, itemToMove.Rotation, prevItems)
										then
											-- Valid placement: update position, keep current rotation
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
											-- Failed placement: revert BOTH position and rotation
											if originalRotation ~= nil and originalRotation ~= itemToMove.Rotation then
												local newItems = {}
												for _, item in ipairs(prevItems) do
													if item.Id == itemId then
														local newItem = table.clone(item)
														newItem.Rotation = originalRotation
														table.insert(newItems, newItem)
													else
														table.insert(newItems, item)
													end
												end
												return newItems
											end
											return prevItems
										end
									end)
								end,
							}),
						})
					or nil,

				-- Inventory Info (only when INVENTORY tab is active)
				Spacer2 = activeTab == "INVENTORY" and React.createElement(
					"Frame",
					{ Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, LayoutOrder = 4 }
				) or nil,

				HorizontalDivider = activeTab == "INVENTORY" and React.createElement("Frame", {
					Size = UDim2.new(1, 0, 0, 1),
					BackgroundColor3 = Color3.fromRGB(200, 200, 200),
					BackgroundTransparency = 0.7,
					BorderSizePixel = 0,
					LayoutOrder = 5,
					ZIndex = 2,
				}) or nil,

				Spacer3 = activeTab == "INVENTORY" and React.createElement(
					"Frame",
					{ Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1, LayoutOrder = 6 }
				) or nil,

				InfoArea = activeTab == "INVENTORY" and React.createElement("Frame", {
					Size = UDim2.new(1, 0, 0, 120),
					BackgroundTransparency = 1,
					LayoutOrder = 7,
				}, {
					UIListLayout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, 10),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),

					Name = React.createElement("TextLabel", {
						Text = selectedItem and string.upper(selectedItem.Name) or "",
						TextColor3 = Color3.fromRGB(255, 255, 255),
						TextSize = 28,
						Font = Enum.Font.Bodoni,
						TextXAlignment = Enum.TextXAlignment.Left,
						Size = UDim2.new(1, 0, 0, 30),
						BackgroundTransparency = 1,
						LayoutOrder = 1,
						ZIndex = 2,
					}),

					Description = React.createElement("TextLabel", {
						Text = selectedItem and selectedItem.Description or "",
						TextColor3 = Color3.fromRGB(200, 200, 200),
						TextSize = 16,
						Font = Enum.Font.Bodoni,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						Size = UDim2.new(1, 0, 0, 80),
						TextWrapped = true,
						BackgroundTransparency = 1,
						LayoutOrder = 2,
						ZIndex = 2,
					}),
				}) or nil,

				HorizontalDivider2 = activeTab == "INVENTORY" and React.createElement("Frame", {
					Size = UDim2.new(1, 0, 0, 1),
					BackgroundColor3 = Color3.fromRGB(200, 200, 200),
					BackgroundTransparency = 0.7,
					BorderSizePixel = 0,
					LayoutOrder = 8,
					ZIndex = 2,
				}) or nil,

				Spacer4 = activeTab == "INVENTORY" and React.createElement(
					"Frame",
					{ Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1, LayoutOrder = 9 }
				) or nil,

				Actions = activeTab == "INVENTORY" and React.createElement("Frame", {
					Size = UDim2.new(1, 0, 0, 35),
					BackgroundTransparency = 1,
					LayoutOrder = 10,
					ZIndex = 2,
				}, {
					UIListLayout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = UDim.new(0, 50),
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					}),

					UseBtn = selectedItem and React.createElement(MenuButton, {
						Text = "USE",
						Size = UDim2.fromOffset(80, 35),
						LayoutOrder = 1,
						ZIndex = 2,
						OnClick = function()
							print("Use", selectedItem.Name)
						end,
					}),

					DiscardBtn = selectedItem and React.createElement(MenuButton, {
						Text = "DISCARD",
						Size = UDim2.fromOffset(130, 35),
						LayoutOrder = 2,
						ZIndex = 2,
						OnClick = function()
							print("Discard", selectedItem.Name)
						end,
					}),

					InspectBtn = selectedItem and React.createElement(MenuButton, {
						Text = "INSPECT",
						Size = UDim2.fromOffset(130, 35),
						LayoutOrder = 3,
						ZIndex = 2,
						OnClick = function()
							print("Inspect", selectedItem.Name)
						end,
					}),
				}) or nil,

				-- ═══════════ MAP TAB ═══════════
				MapContent = activeTab == "MAP"
						and React.createElement("Frame", {
							Size = UDim2.new(1, 0, 0, 400),
							BackgroundTransparency = 1,
							LayoutOrder = 3,
						}, {
							-- Map border frame
							MapFrame = React.createElement("Frame", {
								Size = UDim2.fromScale(1, 1),
								BackgroundColor3 = Color3.fromRGB(20, 22, 18),
								BackgroundTransparency = 0.3,
								BorderSizePixel = 0,
								ZIndex = 2,
							}, {
								Border = React.createElement("UIStroke", {
									Color = Color3.fromRGB(100, 100, 100),
									Thickness = 1,
									Transparency = 0.5,
								}),
								-- Floor label
								FloorLabel = React.createElement("TextLabel", {
									Text = "1F — MAIN HALL",
									TextColor3 = Color3.fromRGB(200, 200, 200),
									TextSize = 14,
									Font = Enum.Font.Bodoni,
									TextXAlignment = Enum.TextXAlignment.Left,
									Size = UDim2.new(1, -20, 0, 25),
									Position = UDim2.fromOffset(10, 5),
									BackgroundTransparency = 1,
									ZIndex = 3,
								}),
								-- Placeholder center text
								Placeholder = React.createElement("TextLabel", {
									Text = "[ MAP DATA UNAVAILABLE ]",
									TextColor3 = Color3.fromRGB(80, 80, 80),
									TextSize = 18,
									Font = Enum.Font.Bodoni,
									Size = UDim2.fromScale(1, 1),
									BackgroundTransparency = 1,
									ZIndex = 3,
								}),
								-- Crosshair vertical
								CrossV = React.createElement("Frame", {
									Size = UDim2.fromOffset(1, 30),
									Position = UDim2.fromScale(0.5, 0.5),
									AnchorPoint = Vector2.new(0.5, 0.5),
									BackgroundColor3 = Color3.fromRGB(180, 20, 20),
									BackgroundTransparency = 0.5,
									BorderSizePixel = 0,
									ZIndex = 3,
								}),
								-- Crosshair horizontal
								CrossH = React.createElement("Frame", {
									Size = UDim2.fromOffset(30, 1),
									Position = UDim2.fromScale(0.5, 0.5),
									AnchorPoint = Vector2.new(0.5, 0.5),
									BackgroundColor3 = Color3.fromRGB(180, 20, 20),
									BackgroundTransparency = 0.5,
									BorderSizePixel = 0,
									ZIndex = 3,
								}),
								-- Legend
								Legend = React.createElement("TextLabel", {
									Text = "● You are here",
									TextColor3 = Color3.fromRGB(180, 20, 20),
									TextSize = 12,
									Font = Enum.Font.Gotham,
									TextXAlignment = Enum.TextXAlignment.Left,
									Size = UDim2.fromOffset(120, 20),
									Position = UDim2.new(0, 10, 1, -25),
									BackgroundTransparency = 1,
									ZIndex = 3,
								}),
							}),
						})
					or nil,

				-- ═══════════ FILES TAB ═══════════
				FilesContent = activeTab == "FILES"
						and React.createElement("ScrollingFrame", {
							Size = UDim2.new(1, 0, 0, 400),
							BackgroundTransparency = 1,
							BorderSizePixel = 0,
							CanvasSize = UDim2.fromOffset(0, 500),
							ScrollBarThickness = 3,
							ScrollBarImageColor3 = Color3.fromRGB(150, 150, 150),
							LayoutOrder = 3,
							ZIndex = 2,
						}, {
							UIListLayout = React.createElement("UIListLayout", {
								FillDirection = Enum.FillDirection.Vertical,
								Padding = UDim.new(0, 5),
								SortOrder = Enum.SortOrder.LayoutOrder,
							}),

							-- File entries (placeholder)
							File1 = React.createElement("TextButton", {
								Text = "  Mia's Letter",
								TextColor3 = Color3.fromRGB(200, 200, 200),
								TextSize = 16,
								Font = Enum.Font.Bodoni,
								TextXAlignment = Enum.TextXAlignment.Left,
								Size = UDim2.new(1, 0, 0, 40),
								BackgroundColor3 = Color3.fromRGB(40, 42, 38),
								BackgroundTransparency = 0.5,
								BorderSizePixel = 0,
								LayoutOrder = 1,
								AutoButtonColor = false,
								ZIndex = 2,
							}, {
								Border = React.createElement("UIStroke", {
									Color = Color3.fromRGB(80, 80, 80),
									Thickness = 1,
									Transparency = 0.6,
								}),
								Tag = React.createElement("TextLabel", {
									Text = "NEW",
									TextColor3 = Color3.fromRGB(180, 20, 20),
									TextSize = 11,
									Font = Enum.Font.GothamBold,
									Size = UDim2.fromOffset(35, 20),
									Position = UDim2.new(1, -45, 0.5, 0),
									AnchorPoint = Vector2.new(0, 0.5),
									BackgroundTransparency = 1,
									ZIndex = 3,
								}),
							}),

							File2 = React.createElement("TextButton", {
								Text = "  Newspaper Clipping",
								TextColor3 = Color3.fromRGB(160, 160, 160),
								TextSize = 16,
								Font = Enum.Font.Bodoni,
								TextXAlignment = Enum.TextXAlignment.Left,
								Size = UDim2.new(1, 0, 0, 40),
								BackgroundColor3 = Color3.fromRGB(40, 42, 38),
								BackgroundTransparency = 0.7,
								BorderSizePixel = 0,
								LayoutOrder = 2,
								AutoButtonColor = false,
								ZIndex = 2,
							}, {
								Border = React.createElement("UIStroke", {
									Color = Color3.fromRGB(80, 80, 80),
									Thickness = 1,
									Transparency = 0.6,
								}),
							}),

							File3 = React.createElement("TextButton", {
								Text = "  Doctor's Note",
								TextColor3 = Color3.fromRGB(160, 160, 160),
								TextSize = 16,
								Font = Enum.Font.Bodoni,
								TextXAlignment = Enum.TextXAlignment.Left,
								Size = UDim2.new(1, 0, 0, 40),
								BackgroundColor3 = Color3.fromRGB(40, 42, 38),
								BackgroundTransparency = 0.7,
								BorderSizePixel = 0,
								LayoutOrder = 3,
								AutoButtonColor = false,
								ZIndex = 2,
							}, {
								Border = React.createElement("UIStroke", {
									Color = Color3.fromRGB(80, 80, 80),
									Thickness = 1,
									Transparency = 0.6,
								}),
							}),

							NoFilesHint = React.createElement("TextLabel", {
								Text = "Collect documents to learn more about the story.",
								TextColor3 = Color3.fromRGB(80, 80, 80),
								TextSize = 14,
								Font = Enum.Font.Bodoni,
								Size = UDim2.new(1, 0, 0, 40),
								BackgroundTransparency = 1,
								LayoutOrder = 100,
								ZIndex = 2,
							}),
						})
					or nil,
			}),
		}),

		-- Footer (Controls) at Absolute Bottom
		Footer = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 30),
			Position = UDim2.new(0, 0, 1, -15), -- Moved lower
			AnchorPoint = Vector2.new(0, 1),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, {
			Layout = React.createElement("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 15), -- Smaller spacing
			}),

			Control1 = React.createElement("TextLabel", {
				Text = "[LMB] SELECT",
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 13, -- Smaller text
				Font = Enum.Font.Bodoni,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(100, 30),
				ZIndex = 2,
			}),

			Control2 = React.createElement("TextLabel", {
				Text = "[RMB] ROTATE",
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 13,
				Font = Enum.Font.Bodoni,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(100, 30),
				ZIndex = 2,
			}),

			Control3 = React.createElement("TextLabel", {
				Text = "[DRAG] MOVE",
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 13,
				Font = Enum.Font.Bodoni,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(100, 30),
				ZIndex = 2,
			}),

			ControlClose = React.createElement("TextLabel", {
				Text = "[TAB] CLOSE",
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 13,
				Font = Enum.Font.Bodoni,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(100, 30),
				ZIndex = 2,
			}),
		}),
	})
end

return InventoryScreen
