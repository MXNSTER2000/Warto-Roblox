local DocumentController = {}

local currentReaderState = {
	IsOpen = false,
	DocumentId = nil,
}

local listeners = {}

local function notify()
	for _, listener in ipairs(listeners) do
		listener(currentReaderState)
	end
end

function DocumentController.OpenDocument(documentId: string)
	currentReaderState = {
		IsOpen = true,
		DocumentId = documentId,
	}
	notify()
end

function DocumentController.CloseDocument()
	currentReaderState = {
		IsOpen = false,
		DocumentId = nil,
	}
	notify()
end

function DocumentController.GetReaderState()
	return currentReaderState
end

function DocumentController.Subscribe(listener)
	table.insert(listeners, listener)
	listener(currentReaderState)
	return function()
		for index, callback in ipairs(listeners) do
			if callback == listener then
				table.remove(listeners, index)
				break
			end
		end
	end
end

return DocumentController
