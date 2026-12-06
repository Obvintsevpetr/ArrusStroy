-- Сервер ЛОББИ: строит карту, запускает ячейки, показывает статистику игроков.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatsStore = require(Shared.StatsStore)
local Remotes = require(Shared.Remotes)

local LobbyMap = require(script.LobbyMap)
local Pads = require(script.Pads)

-- создаём сетевые события заранее, чтобы клиенты их нашли
Remotes.event("PadState")
Remotes.event("PadAction")
Remotes.event("Notify")

local pads = LobbyMap.build()
Pads.start(pads)

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Победы"
	wins.Parent = leaderstats
	local snow = Instance.new("NumberValue")
	snow.Name = "Снег (м)"
	snow.Parent = leaderstats
	leaderstats.Parent = player

	task.spawn(function()
		local stats = StatsStore.load(player.UserId)
		wins.Value = stats.Wins
		snow.Value = stats.Snow
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
