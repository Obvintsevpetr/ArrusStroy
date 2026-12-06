-- Экран загрузки курорта: сразу после телепорта из лобби, пока строится мир.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

ReplicatedFirst:RemoveDefaultLoadingScreen()
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- экран, который лобби передало вместе с телепортом (виден без пауз)
local arriving = TeleportService:GetArrivingTeleportGui()
if arriving then
	arriving.Parent = playerGui
end

local LoadingScreen = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LoadingScreen"))
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lang")).start()
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fonts")).start()
local data = TeleportService:GetLocalPlayerTeleportData()
local slot = type(data) == "table" and tonumber(data.slot) or 1
local names = type(data) == "table" and type(data.names) == "table" and data.names or { player.DisplayName }

local screen = LoadingScreen.create("🏔 Горный курорт", ("Приватный сервер • 💾 Ячейка сохранения %d"):format(slot), names)
screen.gui.Parent = playerGui
if arriving then
	task.delay(0.3, function()
		arriving:Destroy()
	end)
end

LoadingScreen.run(screen, 2.6, function()
	return game:IsLoaded() and workspace:FindFirstChild("Map") ~= nil and player.Character ~= nil
end, { "Поднимаемся на гондоле…", "Насыпаем свежий снег…", "Зажигаем гирлянды на шале…", "Раздаём лопаты…" })
