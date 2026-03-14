export type InteractionRequest = {
	TargetId: string,
	InteractionType: string,
}

export type InteractionDefinition = {
	Id: string,
	InteractionType: string,
	PromptText: string,
	RequiredItemId: string?,
	DistanceLimit: number?,
}

return {}
