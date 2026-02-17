local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local function EpisodeSelect(props)
	-- Mock Episodes Data
	local episodes = {
		{
			id = 1,
			title = "EPISODE 1: THE ARRIVAL",
			description = "You wake up in a strange place with no memory of how you got there. Find a way out before it finds you.",
			image = "rbxassetid://0", -- Placeholder
			locked = false,
		},
		{
			id = 2,
			title = "EPISODE 2: DARK HALLS",
			description = "The lights are out, and the sounds are getting closer. Survive the basement levels.",
			image = "rbxassetid://0", -- Placeholder
			locked = true,
		},
		{
			id = 3,
			title = "EPISODE 3: THE TRUTH",
			description = "Discover the secrets of the facility and face the ultimate horror.",
			image = "rbxassetid://0", -- Placeholder
			locked = true,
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
			Text = "SELECT EPISODE",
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
			CanvasSize = UDim2.fromScale(0, 1.1), -- Adjust based on content
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Color3.fromRGB(150, 0, 0),
		}, {
			UIListLayout = React.createElement("UIListLayout", {
				Padding = UDim.new(0, 20),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			-- Render Episodes
			EpisodeList = React.createElement(
				React.Fragment,
				{},
				table.unpack((function()
					local children = {}
					for i, ep in ipairs(episodes) do
						table.insert(
							children,
							React.createElement("Frame", {
								LayoutOrder = i,
								Size = UDim2.new(1, 0, 0, 150),
								BackgroundColor3 = Color3.fromRGB(15, 15, 15),
								BorderSizePixel = 0,
							}, {
								-- Episode Image / Thumbnail
								Thumbnail = React.createElement("Frame", {
									Size = UDim2.fromScale(0.3, 1),
									BackgroundColor3 = ep.locked and Color3.fromRGB(10, 10, 10)
										or Color3.fromRGB(30, 30, 30),
									BorderSizePixel = 0,
								}, {
									LockedOverlay = ep.locked and React.createElement("TextLabel", {
										Text = "LOCKED",
										Size = UDim2.fromScale(1, 1),
										BackgroundTransparency = 0.5,
										BackgroundColor3 = Color3.fromRGB(0, 0, 0),
										TextColor3 = Color3.fromRGB(100, 100, 100),
										Font = Enum.Font.Oswald,
										TextScaled = true,
									}),
								}),

								-- Info Container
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

									EpTitle = React.createElement("TextLabel", {
										Text = ep.title,
										Size = UDim2.fromScale(1, 0.3),
										BackgroundTransparency = 1,
										TextColor3 = ep.locked and Color3.fromRGB(80, 80, 80)
											or Color3.fromRGB(200, 50, 50),
										TextScaled = true,
										Font = Enum.Font.Bodoni,
										TextXAlignment = Enum.TextXAlignment.Left,
									}),

									EpDesc = React.createElement("TextLabel", {
										Text = ep.description,
										Size = UDim2.fromScale(1, 0.4),
										Position = UDim2.fromScale(0, 0.35),
										BackgroundTransparency = 1,
										TextColor3 = ep.locked and Color3.fromRGB(60, 60, 60)
											or Color3.fromRGB(180, 180, 180),
										TextSize = 18,
										TextWrapped = true,
										Font = Enum.Font.SourceSans,
										TextXAlignment = Enum.TextXAlignment.Left,
										TextYAlignment = Enum.TextYAlignment.Top,
									}),

									SelectButton = not ep.locked and React.createElement("TextButton", {
										Text = "SELECT EPISODE",
										Size = UDim2.fromScale(0.3, 0.2),
										Position = UDim2.fromScale(1, 1),
										AnchorPoint = Vector2.new(1, 1),
										BackgroundColor3 = Color3.fromRGB(150, 0, 0),
										TextColor3 = Color3.fromRGB(255, 255, 255),
										Font = Enum.Font.Oswald,
										TextScaled = true,
										[React.Event.Activated] = function()
											if props.onSelectEpisode then
												props.onSelectEpisode(ep.title)
											end
										end,
									}),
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

return EpisodeSelect
