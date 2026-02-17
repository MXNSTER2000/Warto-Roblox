local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.react)
local ReactRoblox = require(Packages["react-roblox"])

local MainMenu = require(script.components.MainMenu)

-- Mount the UI to PlayerGui
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local handle = Instance.new("Folder")
handle.Name = "ReactRoot"
handle.Parent = playerGui

local FlashlightController = require(script.controllers.FlashlightController)
FlashlightController.Start()

local root = ReactRoblox.createRoot(handle)

root:render(React.createElement(MainMenu))
