local DocumentIds = require(script.Parent.Parent.constants.DocumentIds)

local registry = {
	[DocumentIds.MAINTENANCE_NOTE] = {
		DocumentId = DocumentIds.MAINTENANCE_NOTE,
		Title = "Maintenance Note",
		Subtitle = "Generator Annex",
		LocationLabel = "Storage Wing",
		Category = "operations",
		Body = table.concat({
			"Fuse stock is low again.",
			"",
			"If the hall grid drops out, restore power before opening the exit lane.",
			"Do not leave the route unsecured after restarting the generator.",
		}, "\n"),
	},
	[DocumentIds.STALKER_WARNING] = {
		DocumentId = DocumentIds.STALKER_WARNING,
		Title = "Stalker Warning",
		Subtitle = "Marked Urgent",
		LocationLabel = "Main Hall",
		Category = "warning",
		Body = table.concat({
			"Movement was reported near the lower corridor after the last blackout.",
			"",
			"If you hear steps after the generator comes back, do not hold position.",
			"Move to the safe room or finish the route immediately.",
		}, "\n"),
	},
	[DocumentIds.EXIT_MEMO] = {
		DocumentId = DocumentIds.EXIT_MEMO,
		Title = "Exit Memo",
		Subtitle = "Route Control",
		LocationLabel = "Exit Hall",
		Category = "operations",
		Body = table.concat({
			"Emergency lock disengages only after power is stable.",
			"",
			"Once the exit lane is open, leave. Do not wait for stragglers.",
		}, "\n"),
	},
}

return registry
