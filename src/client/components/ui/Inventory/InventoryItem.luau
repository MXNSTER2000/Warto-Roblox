local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local InventoryTypes = require(ReplicatedStorage.Shared.types.InventoryTypes)

type Props = {
	Item: InventoryTypes.InventoryItem,
	GridConfig: InventoryTypes.InventoryConfig,
	IsSelected: boolean,
	OnClick: () -> (),
	OnContextMenu: () -> (),
	OnInputBegan: ((input: InputObject) -> ())?,
	PositionOverride: UDim2?,
	ZIndexOverride: number?,
	IsGhost: boolean?,
	IsValidPlacement: boolean?,
}

local function InventoryItem(props: Props)
	local item = props.Item
	local config = props.GridConfig
	local isGhost = props.IsGhost

	-- Calculate size based on rotation
	local width = (item.Rotation == 90 or item.Rotation == 270) and item.Size.Height or item.Size.Width
	local height = (item.Rotation == 90 or item.Rotation == 270) and item.Size.Width or item.Size.Height

	-- Calculate position in pixels
	local xPos = (item.Position.X - 1) * config.SlotSize
	local yPos = (item.Position.Y - 1) * config.SlotSize

	local sizeX = width * config.SlotSize
	local sizeY = height * config.SlotSize

	local originalSizeX = item.Size.Width * config.SlotSize
	local originalSizeY = item.Size.Height * config.SlotSize

	local bgColor
	local bgTransparency
	local borderColor
	local imageTransparency

	if isGhost then
		if props.IsValidPlacement == false then
			bgColor = Color3.fromRGB(180, 20, 20) -- Deep Red
		else
			bgColor = Color3.fromRGB(200, 200, 200) -- White/Silver
		end
		bgTransparency = 0.6
		borderColor = bgColor
		imageTransparency = 0.5
	else
		bgColor = props.IsSelected and Color3.fromRGB(200, 200, 200) or Color3.fromRGB(30, 30, 30)
		bgTransparency = props.IsSelected and 0.85 or 0.95
		borderColor = props.IsSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
		imageTransparency = 0
	end

	return React.createElement("TextButton", {
		Position = props.PositionOverride or UDim2.fromOffset(xPos, yPos),
		Size = UDim2.fromOffset(sizeX, sizeY),
		BackgroundColor3 = bgColor,
		BackgroundTransparency = bgTransparency,
		BorderColor3 = borderColor,
		BorderSizePixel = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = props.ZIndexOverride or (isGhost and 15 or 5),

		[React.Event.MouseButton1Click] = not isGhost and props.OnClick or nil,
		[React.Event.MouseButton2Click] = not isGhost and props.OnContextMenu or nil,
		[React.Event.InputBegan] = function(_rbx, input)
			if props.OnInputBegan and not isGhost then
				props.OnInputBegan(input)
			end
		end,
	}, {
		-- Inner Image for actual rotation logic
		Image = (item.Image ~= "" and item.Image ~= nil) and React.createElement("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(originalSizeX, originalSizeY),
			Rotation = item.Rotation,
			Image = item.Image,
			ImageTransparency = imageTransparency,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = (props.ZIndexOverride or (isGhost and 15 or 5)) + 1,
		}),

		-- Fallback Label if no image
		Label = (item.Image == "" or item.Image == nil) and React.createElement("TextLabel", {
			Size = UDim2.fromScale(0.9, 0.9),
			Position = UDim2.fromScale(0.05, 0.05),
			BackgroundTransparency = 1,
			Text = item.Name,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextTransparency = imageTransparency,
			TextSize = 12,
			Font = Enum.Font.Bodoni,
			TextWrapped = true,
			ZIndex = (props.ZIndexOverride or (isGhost and 15 or 5)) + 1,
		}),
	})
end

return InventoryItem
