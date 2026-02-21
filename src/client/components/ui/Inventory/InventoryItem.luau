local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage.Packages
local React = require(Packages.react)

local InventoryTypes = require(ReplicatedStorage.Shared.types.InventoryTypes)

-- ═══════════════════════════════════════════════════════
-- STYLE CONFIG — Tweak these to adjust the item look
-- ═══════════════════════════════════════════════════════
local GUTTER_SIZE = 12 -- Pixel gap between item visual and grid edge
local BORDER_THICKNESS = 2 -- UIStroke thickness for the item frame
local BG_TRANSPARENCY_NORMAL = 0.1 -- Background transparency when unselected
local BG_TRANSPARENCY_SELECTED = 0.25 -- Background transparency when selected
local BG_COLOR_NORMAL = Color3.fromRGB(120, 125, 120) -- Base gray (UIGradient multiplies this, so keep it bright!)
local BG_COLOR_SELECTED = Color3.fromRGB(220, 220, 220) -- Light highlight when selected
local BORDER_COLOR_NORMAL = Color3.fromRGB(150, 150, 150) -- Grey border unselected
local BORDER_COLOR_SELECTED = Color3.fromRGB(200, 0, 0) -- White border selected
local BORDER_TRANSPARENCY_NORMAL = 0.3 -- Border opacity when unselected
local BORDER_TRANSPARENCY_SELECTED = 0 -- Border fully visible when selected
local GHOST_BG_TRANSPARENCY = 0.1
local GHOST_BG_COLOR_VALID = Color3.fromRGB(200, 200, 200) -- White/Silver when valid
local GHOST_BG_COLOR_INVALID = Color3.fromRGB(180, 20, 20) -- Deep Red when invalid
local GHOST_IMAGE_TRANSPARENCY = 1
local GHOST_BORDER_TRANSPARENCY = 1

-- Skeuomorphic Inset Edge Shadows (center-outward hollow look)
local EDGE_SHADOW_SIZE = 6 -- Pixel thickness of each edge shadow
local EDGE_SHADOW_TOP = Color3.fromRGB(15, 15, 12) -- Dark shadow at top (recessed lip)
local EDGE_SHADOW_LEFT = Color3.fromRGB(20, 20, 17) -- Dark shadow at left
local EDGE_HIGHLIGHT_BOTTOM = Color3.fromRGB(90, 92, 85) -- Subtle highlight at bottom lip
local EDGE_HIGHLIGHT_RIGHT = Color3.fromRGB(80, 82, 75) -- Subtle highlight at right lip
local EDGE_SHADOW_TRANSPARENCY = 0.3 -- How visible the edge shadows are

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

	-- Original (non-rotated) image dimensions for correct aspect ratio under Rotation
	local originalSizeX = item.Size.Width * config.SlotSize - GUTTER_SIZE
	local originalSizeY = item.Size.Height * config.SlotSize - GUTTER_SIZE

	local bgColor
	local bgTransparency
	local borderColor
	local imageTransparency
	local borderTransparency

	if isGhost then
		if props.IsValidPlacement == false then
			bgColor = GHOST_BG_COLOR_INVALID
		else
			bgColor = GHOST_BG_COLOR_VALID
		end
		bgTransparency = GHOST_BG_TRANSPARENCY
		borderColor = bgColor
		imageTransparency = GHOST_IMAGE_TRANSPARENCY
		borderTransparency = GHOST_BORDER_TRANSPARENCY
	else
		bgColor = props.IsSelected and BG_COLOR_SELECTED or BG_COLOR_NORMAL
		bgTransparency = props.IsSelected and BG_TRANSPARENCY_SELECTED or BG_TRANSPARENCY_NORMAL
		borderColor = props.IsSelected and BORDER_COLOR_SELECTED or BORDER_COLOR_NORMAL
		imageTransparency = 0
		borderTransparency = props.IsSelected and BORDER_TRANSPARENCY_SELECTED or BORDER_TRANSPARENCY_NORMAL
	end

	local halfGutter = GUTTER_SIZE / 2
	local itemZIndex = props.ZIndexOverride or (isGhost and 15 or 5)

	return React.createElement("Frame", {
		Position = props.PositionOverride or UDim2.fromOffset(xPos, yPos),
		Size = UDim2.fromOffset(sizeX, sizeY),
		BackgroundTransparency = 1,
		ZIndex = itemZIndex,
	}, {
		-- The visible interactive face of the item, shrunk to form the gutter visually
		Button = React.createElement("TextButton", {
			Size = UDim2.new(1, -GUTTER_SIZE, 1, -GUTTER_SIZE),
			Position = UDim2.fromOffset(halfGutter, halfGutter),
			BackgroundColor3 = bgColor,
			BackgroundTransparency = bgTransparency,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			ZIndex = itemZIndex,

			[React.Event.MouseButton1Click] = not isGhost and props.OnClick or nil,
			[React.Event.MouseButton2Click] = not isGhost and props.OnContextMenu or nil,
			[React.Event.InputBegan] = function(_rbx, input)
				if props.OnInputBegan and not isGhost then
					props.OnInputBegan(input)
				end
			end,
		}, {
			-- ═══ Skeuomorphic Inset Edges (hollow center-outward effect) ═══
			-- Top shadow (recessed lip)
			EdgeTop = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, EDGE_SHADOW_SIZE),
				Position = UDim2.fromScale(0, 0),
				BackgroundColor3 = EDGE_SHADOW_TOP,
				BackgroundTransparency = EDGE_SHADOW_TRANSPARENCY,
				BorderSizePixel = 0,
				ZIndex = itemZIndex + 1,
			}, {
				Fade = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Rotation = 90,
				}),
			}),
			-- Left shadow
			EdgeLeft = React.createElement("Frame", {
				Size = UDim2.new(0, EDGE_SHADOW_SIZE, 1, 0),
				Position = UDim2.fromScale(0, 0),
				BackgroundColor3 = EDGE_SHADOW_LEFT,
				BackgroundTransparency = EDGE_SHADOW_TRANSPARENCY,
				BorderSizePixel = 0,
				ZIndex = itemZIndex + 1,
			}, {
				Fade = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Rotation = 0,
				}),
			}),
			-- Bottom highlight (light catching bottom lip)
			EdgeBottom = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, EDGE_SHADOW_SIZE),
				Position = UDim2.new(0, 0, 1, -EDGE_SHADOW_SIZE),
				BackgroundColor3 = EDGE_HIGHLIGHT_BOTTOM,
				BackgroundTransparency = EDGE_SHADOW_TRANSPARENCY,
				BorderSizePixel = 0,
				ZIndex = itemZIndex + 1,
			}, {
				Fade = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(1, 0),
					}),
					Rotation = 90,
				}),
			}),
			-- Right highlight
			EdgeRight = React.createElement("Frame", {
				Size = UDim2.new(0, EDGE_SHADOW_SIZE, 1, 0),
				Position = UDim2.new(1, -EDGE_SHADOW_SIZE, 0, 0),
				BackgroundColor3 = EDGE_HIGHLIGHT_RIGHT,
				BackgroundTransparency = EDGE_SHADOW_TRANSPARENCY,
				BorderSizePixel = 0,
				ZIndex = itemZIndex + 1,
			}, {
				Fade = React.createElement("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(1, 0),
					}),
					Rotation = 0,
				}),
			}),
			-- 3D Inset Bevel Effect (Stroke)
			Border = React.createElement("UIStroke", {
				Color = borderColor,
				Thickness = BORDER_THICKNESS,
				Transparency = borderTransparency,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			-- Inner Image for actual rotation logic (uses original non-rotated dimensions)
			Image = (item.Image ~= "" and item.Image ~= nil) and React.createElement("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(originalSizeX, originalSizeY),
				Rotation = item.Rotation,
				Image = item.Image,
				ImageTransparency = imageTransparency,
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = itemZIndex + 1,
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
				ZIndex = itemZIndex + 1,
			}),
		}),
	})
end

return InventoryItem
