-- Экран загрузки лобби (при входе в игру и при возвращении с курорта).
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

ReplicatedFirst:RemoveDefaultLoadingScreen()
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local arriving = TeleportService:GetArrivingTeleportGui()
if arriving then
	arriving.Parent = playerGui
end

local LoadingScreen = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LoadingScreen"))
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lang")).start()
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fonts")).start()
local screen = LoadingScreen.create("🎄 Новогодний дом", arriving and "Возвращаемся в лобби" or "Добро пожаловать!", {})
screen.gui.Parent = playerGui
if arriving then
	task.delay(0.3, function()
		arriving:Destroy()
	end)
end

LoadingScreen.run(screen, arriving and 1.5 or 2, function()
	return game:IsLoaded() and workspace:FindFirstChild("Lobby") ~= nil and player.Character ~= nil
end, { "Растапливаем камин…", "Наряжаем ёлку…", "Запускаем паровозик…" })
