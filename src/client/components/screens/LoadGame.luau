local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local SaveSlotsController = require(script.Parent.Parent.Parent.controllers.SaveSlotsController)
local MenuButton = require(script.Parent.Parent.ui.MenuButton)

type Props = {
	onClose: () -> (),
	mode: "LOAD" | "MANAGE"?,
	onLoadComplete: (() -> ())?,
}

local function LoadGame(props: Props)
	local mode = props.mode or "LOAD"
	local saveSlots, setSaveSlots = React.useState(SaveSlotsController.GetSlots())

	React.useEffect(function()
		return SaveSlotsController.Subscribe(function(nextSlots)
			setSaveSlots(nextSlots)
		end)
	end, {})

	local titleText = if mode == "MANAGE" then "SAVE MANAGEMENT" else "LOAD GAME"

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BorderSizePixel = 0,
	}, {
		HeaderLine = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.fromScale(0, 0.15),
			BackgroundColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
		}),

		Title = React.createElement("TextLabel", {
			Text = titleText,
			Size = UDim2.fromScale(0.42, 0.1),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.95, 0.03),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),

		ScrollingFrame = React.createElement("ScrollingFrame", {
			Size = UDim2.fromScale(0.9, 0.7),
			Position = UDim2.fromScale(0.05, 0.2),
			BackgroundTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, math.max(420, #saveSlots * 170)),
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 20),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			SlotList = React.createElement(React.Fragment, nil, (function()
				local children = {}

				for index, slot in ipairs(saveSlots) do
					local actionLabel
					if mode == "MANAGE" then
						actionLabel = slot.IsEmpty and "CREATE SAVE" or "OVERWRITE"
					else
						actionLabel = "LOAD SLOT"
					end

					local actionEnabled = mode == "MANAGE" or slot.IsEmpty ~= true

					children[`Slot_{slot.SlotId}`] = React.createElement("Frame", {
						LayoutOrder = index,
						Size = UDim2.new(1, 0, 0, 150),
						BackgroundColor3 = Color3.fromRGB(15, 15, 15),
						BorderSizePixel = 0,
					}, {
						Thumbnail = React.createElement("Frame", {
							Size = UDim2.fromScale(0.3, 1),
							BackgroundColor3 = slot.IsEmpty and Color3.fromRGB(10, 10, 10)
								or Color3.fromRGB(30, 22, 22),
							BorderSizePixel = 0,
						}, {
							Border = React.createElement("UIStroke", {
								Color = Color3.fromRGB(45, 45, 45),
								Transparency = 0.25,
								Thickness = 1,
							}),
							Status = React.createElement("TextLabel", {
								Text = slot.IsEmpty and "EMPTY" or "RECORDED",
								Size = UDim2.fromScale(1, 1),
								BackgroundTransparency = 1,
								TextColor3 = slot.IsEmpty and Color3.fromRGB(95, 95, 95) or Color3.fromRGB(180, 20, 20),
								Font = Enum.Font.Oswald,
								TextScaled = true,
							}),
						}),

						Info = React.createElement("Frame", {
							Size = UDim2.fromScale(0.7, 1),
							Position = UDim2.fromScale(0.3, 0),
							BackgroundTransparency = 1,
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
									or Color3.fromRGB(200, 50, 50),
								TextScaled = true,
								Font = Enum.Font.Bodoni,
								TextXAlignment = Enum.TextXAlignment.Left,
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
							}),

							ActionButton = actionEnabled and React.createElement("TextButton", {
								Text = actionLabel,
								Size = UDim2.fromScale(0.34, 0.22),
								Position = UDim2.fromScale(1, 1),
								AnchorPoint = Vector2.new(1, 1),
								BackgroundColor3 = Color3.fromRGB(150, 0, 0),
								TextColor3 = Color3.fromRGB(255, 255, 255),
								Font = Enum.Font.Oswald,
								TextScaled = true,
								BorderSizePixel = 0,
								[React.Event.Activated] = function()
									local ok = false
									if mode == "MANAGE" then
										ok = SaveSlotsController.SaveSlot(slot.SlotId)
									else
										ok = SaveSlotsController.LoadSlot(slot.SlotId)
									end

									if ok and props.onLoadComplete then
										props.onLoadComplete()
									end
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
							}),
						}),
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
		}),
	})
end

return LoadGame
