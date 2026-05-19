local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(script.Parent.RemoteNames)

local Remotes = {}

local function getOrCreateFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild(RemoteNames.Folder)
	if folder and folder:IsA("Folder") then
		return folder
	end

	local newFolder = Instance.new("Folder")
	newFolder.Name = RemoteNames.Folder
	newFolder.Parent = ReplicatedStorage
	return newFolder
end

local function getOrCreateRemote(remoteName: string, className: "RemoteEvent" | "RemoteFunction")
	local folder = getOrCreateFolder()
	local remote = folder:FindFirstChild(remoteName)

	if remote then
		return remote
	end

	local created = Instance.new(className)
	created.Name = remoteName
	created.Parent = folder
	return created
end

function Remotes.GetFolder(): Folder
	return getOrCreateFolder()
end

function Remotes.GetRemoteEvent(remoteName: string): RemoteEvent
	return getOrCreateRemote(remoteName, "RemoteEvent") :: RemoteEvent
end

function Remotes.GetRemoteFunction(remoteName: string): RemoteFunction
	return getOrCreateRemote(remoteName, "RemoteFunction") :: RemoteFunction
end

function Remotes.EnsureRuntime()
	Remotes.GetRemoteEvent(RemoteNames.RequestInteract)
	Remotes.GetRemoteEvent(RemoteNames.RequestMoveItem)
	Remotes.GetRemoteEvent(RemoteNames.RequestRotateItem)
	Remotes.GetRemoteEvent(RemoteNames.RequestUseItem)
	Remotes.GetRemoteEvent(RemoteNames.RequestFireWeapon)
	Remotes.GetRemoteEvent(RemoteNames.RequestReloadWeapon)
	Remotes.GetRemoteEvent(RemoteNames.RequestRetry)
	Remotes.GetRemoteEvent(RemoteNames.RuntimeStateUpdated)
	Remotes.GetRemoteEvent(RemoteNames.InventoryUpdated)
	Remotes.GetRemoteEvent(RemoteNames.WeaponHitConfirmed)
	Remotes.GetRemoteEvent(RemoteNames.SaveSlotsUpdated)
	Remotes.GetRemoteEvent(RemoteNames.OpenSaveManager)
	Remotes.GetRemoteEvent(RemoteNames.InteractionPromptUpdated)
	Remotes.GetRemoteEvent(RemoteNames.ToastPushed)
	Remotes.GetRemoteFunction(RemoteNames.RequestLoadSlot)
	Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlot)
	Remotes.GetRemoteFunction(RemoteNames.RequestSaveSlots)
end

return Remotes
