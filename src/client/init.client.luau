local Players = game:GetService("Players")

-- 1. Immediate Preloader (Prevents FOUC/World Flash)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local preloader = Instance.new("ScreenGui")
preloader.Name = "AppPreloader"
preloader.IgnoreGuiInset = true
preloader.DisplayOrder = 1000
preloader.ResetOnSpawn = false
local frame = Instance.new("Frame")
frame.Size = UDim2.fromScale(1, 1)
frame.BackgroundColor3 = Color3.new(0, 0, 0) -- Solid Black
frame.BorderSizePixel = 0
frame.Parent = preloader
preloader.Parent = playerGui

-- 2. Normal Loading
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.react)
local ReactRoblox = require(Packages["react-roblox"])

local MainMenu = require(script.components.screens.MainMenu)

-- Clear old React root if exists (Hot Reloading support)
local existingHandle = playerGui:FindFirstChild("ReactRoot")
if existingHandle then
	existingHandle:Destroy()
end

local handle = Instance.new("Folder")
handle.Name = "ReactRoot"
handle.Parent = playerGui

local FlashlightController = require(script.controllers.FlashlightController)
FlashlightController.Start()

local CameraModeController = require(script.controllers.CameraModeController)
CameraModeController.Start()

local ViewmodelController = require(script.controllers.ViewmodelController)
ViewmodelController.Start()

local MovementController = require(script.controllers.MovementController)
MovementController.Start()

local ProceduralAnimController = require(script.controllers.ProceduralAnimController)
ProceduralAnimController.Start()

local RuntimeStateController = require(script.controllers.RuntimeStateController)
RuntimeStateController.Start()

local InteractionController = require(script.controllers.InteractionController)
InteractionController.Start()

local InventoryController = require(script.controllers.InventoryController)
InventoryController.Start()

local SaveSlotsController = require(script.controllers.SaveSlotsController)
SaveSlotsController.Start()

local ToastController = require(script.controllers.ToastController)
ToastController.Start()

local WeaponController = require(script.controllers.WeaponController)
WeaponController.Start()

local WeaponFeedbackController = require(script.controllers.WeaponFeedbackController)
WeaponFeedbackController.Start()

local root = ReactRoblox.createRoot(handle)

root:render(React.createElement(MainMenu, {
	onAppLoaded = function()
		-- Fade out or destroy preloader
		if preloader then
			preloader:Destroy()
		end
	end,
}))
