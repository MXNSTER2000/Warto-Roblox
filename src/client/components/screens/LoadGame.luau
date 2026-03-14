local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local SaveSlotsController = require(script.Parent.Parent.Parent.controllers.SaveSlotsController)
local MenuButton = require(script.Parent.Parent.ui.MenuButton)
local MenuStyledText = require(script.Parent.Parent.ui.MenuStyledText)

type Props = {
	onClose: () -> (),
	mode: "LOAD" | "MANAGE"?,
	onLoadComplete: (() -> ())?,
}

local function LoadGame(props: Props)
	local mode = props.mode or "LOAD"
	local saveSlots, setSaveSlots = React.useState(SaveSlotsController.GetSlots())
	local selectedSlotId, setSelectedSlotId = React.useState(nil :: string?)

	React.useEffect(function()
		return SaveSlotsController.Subscribe(function(nextSlots)
			setSaveSlots(nextSlots)
		end)
	end, {})

	local selectedSlot = nil
	for _, slot in ipairs(saveSlots) do
		if slot.SlotId == selectedSlotId then
			selectedSlot = slot
			break
		end
	end

	local titleText = if mode == "MANAGE" then "SAVE MANAGEMENT" else "LOAD GAME"
	local actionText = if mode == "MANAGE" then "SAVE" else "LOAD"
	local actionEnabled = selectedSlot ~= nil and (mode == "MANAGE" or selectedSlot.IsEmpty ~= true)
	local subtitleText = if mode == "MANAGE"
		then "Archive your run from a secured save point."
		else "Resume from a recorded slot."

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BorderSizePixel = 0,
		ZIndex = 20,
	}, {
		VignetteTop = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 0.2),
			Position = UDim2.fromScale(0, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 20,
		}),

		VignetteBottom = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 0.2),
			Position = UDim2.fromScale(0, 0.8),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 20,
		}),

		HeaderLine = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.fromScale(0, 0.15),
			BackgroundColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 21,
		}),

		Title = React.createElement(MenuStyledText, {
			Text = titleText,
			Size = UDim2.fromScale(0.42, 0.1),
			Position = UDim2.fromScale(0.95, 0.03),
			TextColor3 = Color3.fromRGB(200, 200, 200),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 22,
		}),

		Subtitle = React.createElement(MenuStyledText, {
			Text = subtitleText,
			Size = UDim2.fromScale(0.45, 0.04),
			Position = UDim2.fromScale(0.05, 0.11),
			TextColor3 = Color3.fromRGB(120, 120, 120),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 22,
		}),

		ScrollingFrame = React.createElement("ScrollingFrame", {
			Size = UDim2.fromScale(0.62, 0.7),
			Position = UDim2.fromScale(0.05, 0.2),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.8,
			CanvasSize = UDim2.new(0, 0, 0, math.max(340, #saveSlots * 120)),
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 22,
		}, {
			Stroke = React.createElement("UIStroke", {
				Color = Color3.fromRGB(50, 50, 50),
				Transparency = 0.25,
				Thickness = 1,
			}),
			Padding = React.createElement("UIPadding", {
				PaddingTop = UDim.new(0, 12),
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
				PaddingBottom = UDim.new(0, 12),
			}),
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 15),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Slots = React.createElement(React.Fragment, nil, (function()
				local children = {}

				for index, slot in ipairs(saveSlots) do
					local isSelected = selectedSlotId == slot.SlotId
					children[`Slot_{slot.SlotId}`] = React.createElement("TextButton", {
						LayoutOrder = index,
						Size = UDim2.new(1, 0, 0, 100),
						BackgroundColor3 = isSelected and Color3.fromRGB(28, 18, 18) or Color3.fromRGB(15, 15, 15),
						BackgroundTransparency = 0.18,
						BorderSizePixel = 0,
						AutoButtonColor = true,
						Text = "",
						ZIndex = 23,
						[React.Event.Activated] = function()
							setSelectedSlotId(slot.SlotId)
						end,
					}, {
						Stroke = React.createElement("UIStroke", {
							Color = isSelected and Color3.fromRGB(160, 40, 40) or Color3.fromRGB(45, 45, 45),
							Transparency = 0.2,
							Thickness = 1,
						}),
						SlotNumber = React.createElement("TextLabel", {
							Text = string.upper(slot.SlotId:gsub("_", " ")),
							Size = UDim2.fromScale(0.18, 0.26),
							Position = UDim2.fromScale(0.03, 0.1),
							BackgroundTransparency = 1,
							TextColor3 = Color3.fromRGB(100, 100, 100),
							TextScaled = true,
							Font = Enum.Font.RobotoMono,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 24,
						}),
						ChapterName = React.createElement("TextLabel", {
							Text = slot.IsEmpty and "EMPTY SLOT" or string.upper(slot.LocationLabel),
							Size = UDim2.fromScale(0.58, 0.34),
							Position = UDim2.fromScale(0.2, 0.12),
							BackgroundTransparency = 1,
							TextColor3 = slot.IsEmpty and Color3.fromRGB(85, 85, 85) or Color3.fromRGB(210, 210, 210),
							TextScaled = true,
							Font = Enum.Font.Bodoni,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 24,
						}),
						MetaData = React.createElement("TextLabel", {
							Text = slot.LastUpdatedAt or "No recorded data",
							Size = UDim2.fromScale(0.55, 0.18),
							Position = UDim2.fromScale(0.2, 0.62),
							BackgroundTransparency = 1,
							TextColor3 = Color3.fromRGB(120, 120, 120),
							TextScaled = true,
							Font = Enum.Font.SourceSans,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 24,
						}),
						Thumbnail = React.createElement("Frame", {
							Size = UDim2.fromScale(0.16, 0.68),
							Position = UDim2.fromScale(0.81, 0.18),
							BackgroundColor3 = slot.IsEmpty and Color3.fromRGB(18, 18, 18) or Color3.fromRGB(30, 24, 24),
							BorderSizePixel = 0,
							ZIndex = 23,
						}, {
							InnerStroke = React.createElement("UIStroke", {
								Color = Color3.fromRGB(60, 60, 60),
								Transparency = 0.45,
								Thickness = 1,
							}),
							Status = React.createElement("TextLabel", {
								Text = slot.IsEmpty and "EMPTY" or "RECORDED",
								Size = UDim2.fromScale(1, 1),
								Position = UDim2.fromScale(0.5, 0.5),
								AnchorPoint = Vector2.new(0.5, 0.5),
								BackgroundTransparency = 1,
								TextColor3 = slot.IsEmpty and Color3.fromRGB(110, 110, 110) or Color3.fromRGB(180, 20, 20),
								TextScaled = true,
								Font = Enum.Font.GothamBold,
								ZIndex = 24,
							}),
						}),
					})
				end

				return children
			end)()),
		}),

		DetailsPanel = React.createElement("Frame", {
			Size = UDim2.fromScale(0.23, 0.46),
			Position = UDim2.fromScale(0.72, 0.25),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 22,
		}, {
			Stroke = React.createElement("UIStroke", {
				Color = Color3.fromRGB(55, 55, 55),
				Transparency = 0.2,
				Thickness = 1,
			}),
			Padding = React.createElement("UIPadding", {
				PaddingTop = UDim.new(0, 16),
				PaddingLeft = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 16),
				PaddingBottom = UDim.new(0, 16),
			}),
			Title = React.createElement("TextLabel", {
				Text = "SLOT DETAILS",
				Size = UDim2.new(1, 0, 0, 26),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(190, 190, 190),
				TextSize = 22,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 23,
			}),
			SlotLabel = React.createElement("TextLabel", {
				Text = selectedSlot and string.upper(selectedSlot.SlotId:gsub("_", " ")) or "NO SLOT SELECTED",
				Size = UDim2.new(1, 0, 0, 32),
				Position = UDim2.fromOffset(0, 40),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(220, 220, 220),
				TextSize = 24,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 23,
			}),
			Location = React.createElement("TextLabel", {
				Text = selectedSlot and selectedSlot.LocationLabel or "Select a slot to continue.",
				Size = UDim2.new(1, 0, 0, 48),
				Position = UDim2.fromOffset(0, 82),
				BackgroundTransparency = 1,
				TextWrapped = true,
				TextColor3 = Color3.fromRGB(145, 145, 145),
				TextSize = 18,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 23,
			}),
			Timestamp = React.createElement("TextLabel", {
				Text = selectedSlot and (selectedSlot.LastUpdatedAt or "No save recorded.") or "",
				Size = UDim2.new(1, 0, 0, 36),
				Position = UDim2.fromOffset(0, 136),
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(110, 110, 110),
				TextSize = 16,
				Font = Enum.Font.SourceSans,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 23,
			}),
		}),

		ActionButton = React.createElement(MenuButton, {
			Text = actionEnabled and actionText or `SELECT SLOT`,
			Size = UDim2.fromOffset(210, 42),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(0.95, 0.9),
			ZIndex = 24,
			OnClick = function()
				if not selectedSlot then
					return
				end

				if mode == "MANAGE" then
					if SaveSlotsController.SaveSlot(selectedSlot.SlotId) and props.onLoadComplete then
						props.onLoadComplete()
					end
				else
					if SaveSlotsController.LoadSlot(selectedSlot.SlotId) and props.onLoadComplete then
						props.onLoadComplete()
					end
				end
			end,
		}),

		BackButton = React.createElement(MenuButton, {
			Text = "BACK",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0.05, 0.95),
			ZIndex = 24,
			OnClick = props.onClose,
		}),
	})
end

return LoadGame
