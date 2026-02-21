local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local InventoryTypes = require(ReplicatedStorage.Shared.types.InventoryTypes)
local InventoryItem = require(script.Parent.InventoryItem)

type Props = {
	Items: { InventoryTypes.InventoryItem },
	GridConfig: InventoryTypes.InventoryConfig,
	OnSelectItem: (itemId: string) -> (),
	OnMoveItem: (itemId: string, newX: number, newY: number) -> (),
	OnRotateItem: (itemId: string) -> (),
	CheckCollision: ((item: InventoryTypes.InventoryItem, x: number, y: number) -> boolean)?,
	ZIndexOverride: number?,
}

local function InventoryGrid(props: Props)
	local config = props.GridConfig
	local items = props.Items
	local selectedItemId, setSelectedItemId = React.useState(nil :: string?)

	-- Drag State
	local dragState, setDragState = React.useState({
		isDragging = false,
		draggedItemId = nil :: string?,
		dragOffset = Vector2.new(0, 0), -- Offset from item TopLeft to Mouse
		mousePos = Vector2.new(0, 0),
	})

	local gridRef = React.useRef(nil :: Frame?)

	-- Calculate total grid size
	local gridWidthPx = config.GridWidth * config.SlotSize
	local gridHeightPx = config.GridHeight * config.SlotSize

	-- Handle Input Logic
	React.useEffect(function()
		if not dragState.isDragging then
			return
		end

		local inputChangedConn = UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				setDragState(function(prev)
					local newState = table.clone(prev)
					newState.mousePos = Vector2.new(input.Position.X, input.Position.Y)
					return newState
				end)
			end
		end)

		local inputEndedConn = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				-- End Drag
				if gridRef.current and dragState.draggedItemId then
					local gridAbsPos = gridRef.current.AbsolutePosition
					local mouseAbsPos = Vector2.new(input.Position.X, input.Position.Y)

					-- Calculate where the top-left of the item should be
					local itemTopLeft = mouseAbsPos - dragState.dragOffset
					local relativePos = itemTopLeft - gridAbsPos

					local newX = math.floor(relativePos.X / config.SlotSize) + 1
					local newY = math.floor(relativePos.Y / config.SlotSize) + 1

					-- Call move callback
					if props.OnMoveItem then
						props.OnMoveItem(dragState.draggedItemId, newX, newY)
					end
				end

				setDragState({
					isDragging = false,
					draggedItemId = nil,
					dragOffset = Vector2.new(0, 0),
					mousePos = Vector2.new(0, 0),
				})
			end
		end)

		return function()
			inputChangedConn:Disconnect()
			inputEndedConn:Disconnect()
		end
	end, { dragState.isDragging, dragState.draggedItemId, config })

	-- Render background slots using UIGridLayout for perfect alignment
	local slots = {
		Layout = React.createElement("UIGridLayout", {
			CellSize = UDim2.fromOffset(config.SlotSize, config.SlotSize),
			CellPadding = UDim2.fromOffset(0, 0), -- No padding, borders will touch
			FillDirection = Enum.FillDirection.Horizontal,
			FillDirectionMaxCells = config.GridWidth,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for i = 1, (config.GridWidth * config.GridHeight) do
		local isQuickSlot = i <= 4
		slots[string.format("Slot_%d", i)] = React.createElement("Frame", {
			LayoutOrder = i,
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1, -- Fully transparent to show the true RightPanel background!
			BorderSizePixel = 0,
			ZIndex = props.ZIndexOverride or 1,
			ClipsDescendants = true,
		}, {
			-- Sharp Grid Border
			Border = React.createElement("UIStroke", {
				Color = Color3.fromRGB(100, 100, 100),
				Thickness = 1,
				Transparency = 0.5,
			}),
			-- Diagonal 1
			Line1 = React.createElement("Frame", {
				Size = UDim2.new(1.42, 0, 0, 1),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = 45,
				BackgroundColor3 = Color3.fromRGB(120, 120, 120), -- Solid crisp lines
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				ZIndex = (props.ZIndexOverride or 1) + 1,
			}),
			-- Diagonal 2
			Line2 = React.createElement("Frame", {
				Size = UDim2.new(1.42, 0, 0, 1),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = -45,
				BackgroundColor3 = Color3.fromRGB(120, 120, 120), -- Solid crisp lines
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				ZIndex = (props.ZIndexOverride or 1) + 1,
			}),
			-- Quick Slot Number
			Label = isQuickSlot and React.createElement("TextLabel", {
				Size = UDim2.fromScale(0.3, 0.3),
				Position = UDim2.fromScale(0.05, 0.05),
				BackgroundTransparency = 1,
				Text = tostring(i),
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = 14,
				Font = Enum.Font.Bodoni,
				ZIndex = (props.ZIndexOverride or 1) + 2,
			}),
		})
	end

	-- Render Items
	local itemElements = {}
	local ghostElement = nil

	for _, item in ipairs(items) do
		local isDraggingThis = dragState.isDragging and dragState.draggedItemId == item.Id

		-- Use absolute positioning if dragging, otherwise grid relative
		local position
		if isDraggingThis then
			-- Calculate position based on mouse - offset, but relative to the ScreenGui/Parent?
			-- Actually, if we put it inside the Grid Frame, we need relative coordinates.
			-- However, dragging usually requires ZIndex boost and breaking out of clips if feasible.
			-- Ideally, the dragged item follows the mouse exactly.

			-- Simple approach: Render normally but invisible if dragging, and render a "Ghost" at mouse pos.
			-- Or just update position here.
			if gridRef.current then
				local gridAbsPos = gridRef.current.AbsolutePosition
				local targetAbsPos = dragState.mousePos - dragState.dragOffset
				local relPos = targetAbsPos - gridAbsPos
				position = UDim2.fromOffset(relPos.X, relPos.Y)

				local newX = math.floor(relPos.X / config.SlotSize) + 1
				local newY = math.floor(relPos.Y / config.SlotSize) + 1

				local ghostItem = table.clone(item)
				ghostItem.Position = { X = newX, Y = newY }

				local isValidPlacement = true
				if props.CheckCollision then
					isValidPlacement = not props.CheckCollision(item, newX, newY)
				end

				ghostElement = React.createElement(InventoryItem, {
					Item = ghostItem,
					GridConfig = config,
					IsSelected = false,
					IsGhost = true,
					IsValidPlacement = isValidPlacement,
					ZIndexOverride = 10,
					OnClick = function() end,
					OnContextMenu = function() end,
				})
			else
				-- Fallback if ref not ready
				position =
					UDim2.fromOffset((item.Position.X - 1) * config.SlotSize, (item.Position.Y - 1) * config.SlotSize)
			end
		else
			position =
				UDim2.fromOffset((item.Position.X - 1) * config.SlotSize, (item.Position.Y - 1) * config.SlotSize)
		end

		itemElements[item.Id] = React.createElement(InventoryItem, {
			Item = item,
			GridConfig = config,
			IsSelected = (selectedItemId == item.Id),
			-- If dragging this item, override its position style
			PositionOverride = isDraggingThis and position or nil,
			ZIndexOverride = isDraggingThis and 100 or nil,

			OnClick = function()
				setSelectedItemId(item.Id)
				if props.OnSelectItem then
					props.OnSelectItem(item.Id)
				end
			end,
			OnInputBegan = function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					-- Start Drag
					local mousePos = Vector2.new(input.Position.X, input.Position.Y)
					local itemAbsPos = Vector2.new(0, 0) -- Placeholder, will calculate below

					-- We need the absolute position of the item to calculate offset.
					-- Since we don't have a direct ref to the item button here, we can approximate
					-- or use the mouse position relative to the grid if we assume the item was at its grid position.
					-- However, input.Position is absolute.

					-- Better approach: Use the grid's absolute position + item relative position
					if gridRef.current then
						local gridAbsPos = gridRef.current.AbsolutePosition
						local itemRelPos = Vector2.new(
							(item.Position.X - 1) * config.SlotSize,
							(item.Position.Y - 1) * config.SlotSize
						)
						itemAbsPos = gridAbsPos + itemRelPos
					end

					local offset = mousePos - itemAbsPos

					setDragState({
						isDragging = true,
						draggedItemId = item.Id,
						dragOffset = offset,
						mousePos = mousePos,
					})
				end
			end,
			OnContextMenu = function()
				if props.OnRotateItem then
					props.OnRotateItem(item.Id)
				end
			end,
		})
	end

	if ghostElement then
		itemElements["Ghost"] = ghostElement
	end

	local gridBaseZIndex = props.ZIndexOverride or 1

	return React.createElement("Frame", {
		Size = UDim2.fromOffset(gridWidthPx, gridHeightPx),
		BackgroundTransparency = 1, -- Invisible root so it doesn't double stack shadows
		BorderSizePixel = 0,
		ClipsDescendants = false,
		ref = gridRef,
		ZIndex = gridBaseZIndex,
	}, {
		-- Background Grid (Slot borders inside)
		Background = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1, -- Ensure fully transparent base
			BorderSizePixel = 0,
			ZIndex = gridBaseZIndex,
		}, slots),

		-- Items Layer
		ItemsLayer = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = gridBaseZIndex + 5, -- Ensure items are always on top of grid slots
		}, itemElements),
	})
end

return InventoryGrid
