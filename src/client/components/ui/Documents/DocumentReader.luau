local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local DocumentRegistry = require(ReplicatedStorage.Shared.data.DocumentRegistry)

type Props = {
	documentId: string?,
	onClose: () -> (),
}

local function DocumentReader(props: Props)
	local document = props.documentId and DocumentRegistry[props.documentId] or nil
	if not document then
		return nil
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.2,
		ZIndex = 40,
	}, {
		Panel = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(720, 460),
			BackgroundColor3 = Color3.fromRGB(11, 11, 11),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			ZIndex = 41,
		}, {
			UICorner = React.createElement("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
			Stroke = React.createElement("UIStroke", {
				Color = Color3.fromRGB(120, 120, 120),
				Transparency = 0.4,
				Thickness = 1,
			}),
			Title = React.createElement("TextLabel", {
				Size = UDim2.new(1, -48, 0, 44),
				Position = UDim2.fromOffset(24, 22),
				BackgroundTransparency = 1,
				Text = string.upper(document.Title),
				TextColor3 = Color3.fromRGB(236, 236, 236),
				TextSize = 34,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 42,
			}),
			Subtitle = React.createElement("TextLabel", {
				Size = UDim2.new(1, -48, 0, 24),
				Position = UDim2.fromOffset(24, 68),
				BackgroundTransparency = 1,
				Text = string.format("%s%s", document.Subtitle or "", document.LocationLabel and ("  |  " .. document.LocationLabel) or ""),
				TextColor3 = Color3.fromRGB(150, 150, 150),
				TextSize = 16,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 42,
			}),
			Divider = React.createElement("Frame", {
				Size = UDim2.new(1, -48, 0, 1),
				Position = UDim2.fromOffset(24, 104),
				BackgroundColor3 = Color3.fromRGB(90, 90, 90),
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				ZIndex = 42,
			}),
			Body = React.createElement("ScrollingFrame", {
				Size = UDim2.new(1, -48, 1, -176),
				Position = UDim2.fromOffset(24, 124),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				CanvasSize = UDim2.fromOffset(0, 560),
				ScrollBarThickness = 4,
				ScrollBarImageColor3 = Color3.fromRGB(138, 138, 138),
				ZIndex = 42,
			}, {
				Text = React.createElement("TextLabel", {
					Size = UDim2.new(1, -12, 0, 560),
					BackgroundTransparency = 1,
					Text = document.Body,
					TextColor3 = Color3.fromRGB(214, 214, 214),
					TextSize = 22,
					Font = Enum.Font.Bodoni,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					ZIndex = 43,
				}),
			}),
			CloseHint = React.createElement("TextButton", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -24, 1, -22),
				Size = UDim2.fromOffset(180, 30),
				BackgroundTransparency = 1,
				Text = "[B] CLOSE FILE",
				TextColor3 = Color3.fromRGB(180, 180, 180),
				TextSize = 18,
				Font = Enum.Font.Bodoni,
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 42,
				[React.Event.Activated] = function()
					props.onClose()
				end,
			}),
		}),
	})
end

return DocumentReader
