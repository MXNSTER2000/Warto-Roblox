local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)
local Ripple = require(Packages.ripple)

local SaveSlotsController = require(script.Parent.Parent.Parent.controllers.SaveSlotsController)
local MenuButton = require(script.Parent.Parent.ui.MenuButton)
local MenuStyledText = require(script.Parent.Parent.ui.MenuStyledText)

type Props = {
	onClose: () -> (),
	mode: "LOAD" | "MANAGE"?,
	onLoadComplete: (() -> ())?,
}

type SaveSlotSummary = {
	SlotId: string,
	IsEmpty: boolean,
	LocationLabel: string,
	LastUpdatedAt: string?,
}

local function SaveSlotCard(props: {
	slot: SaveSlotSummary,
	index: number,
	mode: "LOAD" | "MANAGE",
	isSelected: boolean,
	onSelected: (slotId: string) -> (),
	onActivated: (slotId: string) -> (),
})
	local emphasis, setEmphasis = React.useState(if props.isSelected then 1 else 0)

	React.useEffect(function()
		local motion = Ripple.createMotion(emphasis, {
			start = true,
		})

		local disconnect = motion:onStep(function(value)
			setEmphasis(value)
		end)

		motion:spring(if props.isSelected then 1 else 0, {
			tension = 180,
			friction = 24,
		})

		return function()
			disconnect()
			motion:destroy()
		end
	end, { props.isSelected })

	local slot = props.slot
	local actionLabel = if props.mode == "MANAGE"
		then (if slot.IsEmpty then "CREATE SAVE" else "OVERWRITE")
		else "LOAD SLOT"
	local actionEnabled = props.mode == "MANAGE" or slot.IsEmpty ~= true
	local accent = math.floor(95 + (55 * emphasis))
	local lift = -6 * emphasis

	return React.createElement("Frame", {
		LayoutOrder = props.index,
		Size = UDim2.new(1, 0, 0, 150),
		Position = UDim2.new(0, 0, 0, lift),
		BackgroundColor3 = Color3.fromRGB(15, 15, 15),
		BorderSizePixel = 0,
		ZIndex = 3,
		[React.Event.MouseEnter] = function()
			props.onSelected(slot.SlotId)
		end,
		[React.Event.InputBegan] = function(_rbx, input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				props.onSelected(slot.SlotId)
			end
		end,
	}, {
		CardStroke = React.createElement("UIStroke", {
			Color = Color3.fromRGB(accent, 18, 18),
			Transparency = 0.3 - (0.12 * emphasis),
			Thickness = 1 + emphasis,
		}),

		Thumbnail = React.createElement("Frame", {
			Size = UDim2.fromScale(0.3, 1),
			BackgroundColor3 = slot.IsEmpty and Color3.fromRGB(10, 10, 10)
				or Color3.fromRGB(30 + math.floor(12 * emphasis), 22 + math.floor(10 * emphasis), 22 + math.floor(10 * emphasis)),
			BorderSizePixel = 0,
			ZIndex = 4,
		}, {
			Border = React.createElement("UIStroke", {
				Color = Color3.fromRGB(45 + math.floor(18 * emphasis), 45 + math.floor(6 * emphasis), 45 + math.floor(6 * emphasis)),
				Transparency = 0.25,
				Thickness = 1 + (0.5 * emphasis),
			}),
			Status = React.createElement("TextLabel", {
				Text = slot.IsEmpty and "EMPTY" or "RECORDED",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				TextColor3 = slot.IsEmpty and Color3.fromRGB(95 + math.floor(20 * emphasis), 95 + math.floor(20 * emphasis), 95 + math.floor(20 * emphasis))
					or Color3.fromRGB(180 + math.floor(20 * emphasis), 20 + math.floor(10 * emphasis), 20 + math.floor(10 * emphasis)),
				Font = Enum.Font.Oswald,
				TextScaled = true,
				ZIndex = 5,
			}),
		}),

		Info = React.createElement("Frame", {
			Size = UDim2.fromScale(0.7, 1),
			Position = UDim2.fromScale(0.3, 0),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Padding = React.createElement("UIPadding", {
				PaddingLeft = UDim.new(0, 20),
				PaddingTop = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 20),
				PaddingBottom = UDim.new(0, 10),
			}),

			SlotTitle = React.createElement("TextLabel", {
				Text = string.upper(slot.SlotId:gsub("_", " ")) .. " - "
					.. (slot.IsEmpty and "EMPTY SLOT" or string.upper(slot.LocationLabel)),
				Size = UDim2.fromScale(1, 0.28),
				BackgroundTransparency = 1,
				TextColor3 = slot.IsEmpty and Color3.fromRGB(95, 95, 95)
					or Color3.fromRGB(200 + math.floor(10 * emphasis), 50 + math.floor(8 * emphasis), 50 + math.floor(8 * emphasis)),
				TextScaled = true,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
			}),

			SlotDesc = React.createElement("TextLabel", {
				Text = if slot.IsEmpty
					then "No data recorded. Use a save point or the manager to archive your current run."
					else `Last updated: {slot.LastUpdatedAt or "Unknown"}`,
				Size = UDim2.fromScale(1, 0.36),
				Position = UDim2.fromScale(0, 0.34),
				BackgroundTransparency = 1,
				TextColor3 = slot.IsEmpty and Color3.fromRGB(75, 75, 75)
					or Color3.fromRGB(180, 180, 180),
				TextSize = 18,
				TextWrapped = true,
				Font = Enum.Font.SourceSans,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 5,
			}),

			ActionButton = actionEnabled and React.createElement("TextButton", {
				Text = actionLabel,
				Size = UDim2.fromScale(0.34, 0.22),
				Position = UDim2.fromScale(1, 1),
				AnchorPoint = Vector2.new(1, 1),
				BackgroundColor3 = Color3.fromRGB(130 + math.floor(20 * emphasis), 0, 0),
				TextColor3 = Color3.fromRGB(255, 255, 255),
				Font = Enum.Font.Oswald,
				TextScaled = true,
				BorderSizePixel = 0,
				ZIndex = 5,
				[React.Event.Activated] = function()
					props.onSelected(slot.SlotId)
					props.onActivated(slot.SlotId)
				end,
			}) or React.createElement("TextLabel", {
				Text = "NO DATA",
				Size = UDim2.fromScale(0.22, 0.18),
				Position = UDim2.fromScale(1, 1),
				AnchorPoint = Vector2.new(1, 1),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(70, 70, 70),
				Font = Enum.Font.Oswald,
				TextScaled = true,
				ZIndex = 5,
			}),
		}),
	})
end

local function LoadGame(props: Props)
	local mode = props.mode or "LOAD"
	local saveSlots, setSaveSlots = React.useState(SaveSlotsController.GetSlots())
	local selectedSlotId, setSelectedSlotId = React.useState(nil :: string?)

	React.useEffect(function()
		local connection = SaveSlotsController.SlotsUpdated:Connect(function(nextSlots)
			setSaveSlots(nextSlots)
		end)

		return function()
			connection:Disconnect()
		end
	end, {})

	React.useEffect(function()
		if selectedSlotId then
			for _, slot in ipairs(saveSlots) do
				if slot.SlotId == selectedSlotId then
					return
				end
			end
		end

		if #saveSlots > 0 then
			setSelectedSlotId(saveSlots[1].SlotId)
		end
	end, { saveSlots, selectedSlotId })

	local function handleSlotAction(slotId: string)
		local ok = false
		if mode == "MANAGE" then
			ok = SaveSlotsController.SaveSlot(slotId)
		else
			ok = SaveSlotsController.LoadSlot(slotId)
		end

		if ok and props.onLoadComplete then
			props.onLoadComplete()
		end
	end

	local titleText = if mode == "MANAGE" then "SAVE MANAGEMENT" else "LOAD GAME"

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BorderSizePixel = 0,
		ZIndex = 1,
	}, {
		VignetteTop = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 0.18),
			Position = UDim2.fromScale(0, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 1,
		}),
		VignetteBottom = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 0.18),
			Position = UDim2.fromScale(0, 0.82),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 1,
		}),
		HeaderLine = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.fromScale(0, 0.15),
			BackgroundColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 2,
		}),

		Title = React.createElement(MenuStyledText, {
			Text = titleText,
			Size = UDim2.fromScale(0.42, 0.1),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.95, 0.03),
			TextColor3 = Color3.fromRGB(200, 200, 200),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
		}),

		ScrollingFrame = React.createElement("ScrollingFrame", {
			Size = UDim2.fromScale(0.9, 0.7),
			Position = UDim2.fromScale(0.05, 0.2),
			BackgroundTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, math.max(420, #saveSlots * 170)),
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 20),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			SlotList = React.createElement(React.Fragment, nil, (function()
				local children = {}

				for index, slot in ipairs(saveSlots) do
					children[`Slot_{slot.SlotId}`] = React.createElement(SaveSlotCard, {
						slot = slot,
						index = index,
						mode = mode,
						isSelected = slot.SlotId == selectedSlotId,
						onSelected = setSelectedSlotId,
						onActivated = handleSlotAction,
					})
				end

				return children
			end)()),
		}),

		BackButton = React.createElement(MenuButton, {
			Text = "BACK",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0.05, 0.95),
			OnClick = props.onClose,
			ZIndex = 3,
		}),
	})
end

return LoadGame
