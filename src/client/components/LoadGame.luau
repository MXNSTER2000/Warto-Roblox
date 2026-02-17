local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function LoadGame(props)
	-- Mock Save Data
	local saveSlots = {
		{
			id = 1,
			chapter = "EPISODE 1, CHAPTER 1: THE ARRIVAL",
			time = "00:45:12",
			date = "FEB 15, 2026",
			empty = false,
		},
		{
			id = 2,
			chapter = "EPISODE 1, CHAPTER 2: WHAT HAPPEN!?",
			time = "01:22:05",
			date = "FEB 16, 2026",
			empty = false,
		},
		{
			id = 3,
			chapter = "EMPTY SLOT",
			time = "--:--:--",
			date = "--/--/----",
			empty = true,
		},
	}

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BorderSizePixel = 0,
	}, {
		-- Header Line
		HeaderLine = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.fromScale(0, 0.15),
			BackgroundColor3 = Color3.fromRGB(150, 0, 0),
			BorderSizePixel = 0,
		}),

		Title = React.createElement("TextLabel", {
			Text = "LOAD GAME",
			Size = UDim2.fromScale(0.4, 0.1),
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
			CanvasSize = UDim2.fromScale(0, 1.5), -- Adjust based on content if needed
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 15),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			-- Render Slots
			Slots = React.createElement(
				React.Fragment,
				{},
				table.unpack((function()
					local children = {}
					for i, slot in ipairs(saveSlots) do
						table.insert(
							children,
							React.createElement("TextButton", {
								LayoutOrder = i,
								Size = UDim2.new(1, 0, 0, 100),
								BackgroundColor3 = Color3.fromRGB(15, 15, 15),
								BorderColor3 = Color3.fromRGB(40, 40, 40),
								AutoButtonColor = true,
								Text = "",
								[React.Event.Activated] = function()
									if not slot.empty then
										print("Loading Slot " .. slot.id)
										-- Ideally trigger a load function passed via props here
									end
								end,
							}, {
								-- Slot Number
								SlotNumber = React.createElement("TextLabel", {
									Text = "SLOT " .. slot.id,
									Size = UDim2.fromScale(0.1, 0.3),
									Position = UDim2.fromScale(0.02, 0.1),
									BackgroundTransparency = 1,
									TextColor3 = Color3.fromRGB(100, 100, 100),
									TextScaled = true,
									Font = Enum.Font.RobotoMono,
									TextXAlignment = Enum.TextXAlignment.Left,
								}),

								-- Chapter Name (Main Text)
								ChapterName = React.createElement("TextLabel", {
									Text = slot.chapter,
									Size = UDim2.fromScale(0.6, 0.4),
									Position = UDim2.fromScale(0.15, 0.1),
									BackgroundTransparency = 1,
									TextColor3 = slot.empty and Color3.fromRGB(80, 80, 80)
										or Color3.fromRGB(200, 200, 200),
									TextScaled = true,
									Font = Enum.Font.Bodoni,
									TextXAlignment = Enum.TextXAlignment.Left,
								}),

								-- Meta Data (Time / Date)
								MetaData = React.createElement("TextLabel", {
									Text = slot.date .. "  |  " .. slot.time,
									Size = UDim2.fromScale(0.4, 0.2),
									Position = UDim2.fromScale(0.15, 0.6),
									BackgroundTransparency = 1,
									TextColor3 = Color3.fromRGB(120, 120, 120),
									TextScaled = true,
									Font = Enum.Font.SourceSans,
									TextXAlignment = Enum.TextXAlignment.Left,
								}),

								-- Placeholder Screenshot
								Thumbnail = React.createElement("Frame", {
									Size = UDim2.fromScale(0.2, 0.8),
									Position = UDim2.fromScale(0.78, 0.1),
									BackgroundColor3 = Color3.fromRGB(30, 30, 30),
									BorderSizePixel = 0,
								}),
							})
						)
					end
					return children
				end)())
			),
		}),

		BackButton = React.createElement("TextButton", {
			Text = "BACK",
			Size = UDim2.fromScale(0.15, 0.08),
			Position = UDim2.fromScale(0.05, 0.9),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(150, 150, 150),
			TextScaled = true,
			Font = Enum.Font.Bodoni,
			TextXAlignment = Enum.TextXAlignment.Left,
			[React.Event.Activated] = props.onClose,
		}),
	})
end

return LoadGame
