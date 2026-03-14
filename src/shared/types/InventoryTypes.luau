export type ItemSize = {
	Width: number,
	Height: number,
}

export type InventoryItem = {
	Id: string,
	Name: string,
	Description: string,
	Image: string, -- rbxassetid://...
	Category: string?,
	Size: ItemSize,
	Position: { X: number, Y: number }, -- Grid coordinates (1-based)
	Rotation: number, -- 0, 90, 180, 270
	IsEquipped: boolean?,
	IsKeyItem: boolean?,
	Metadata: {
		[string]: any,
	}?,
}

export type InventoryConfig = {
	GridWidth: number,
	GridHeight: number,
	SlotSize: number, -- in pixels
}

return {}
