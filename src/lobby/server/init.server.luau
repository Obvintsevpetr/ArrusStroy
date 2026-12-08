-- Сервер ЛОББИ: строит карту, запускает ячейки, показывает статистику игроков.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatsStore = require(Shared.StatsStore)
local Remotes = require(Shared.Remotes)
local SaveStore = require(Shared.SaveStore)

local LobbyMap = require(script.LobbyMap)
local Pads = require(script.Pads)

-- создаём сетевые события заранее, чтобы клиенты их нашли
Remotes.event("PadState")
Remotes.event("PadAction")
Remotes.event("Notify")
local slotsFunc = Remotes.func("Slots")
local slotActionEvent = Remotes.event("SlotAction")

local pads = LobbyMap.build()
require(Shared.Details).decorate(workspace:WaitForChild("Lobby"))
Pads.start(pads)

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = leaderstats
	local snow = Instance.new("NumberValue")
	snow.Name = "Snow (m³)"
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

-- ---------------- Ячейки сохранения ----------------
slotsFunc.OnServerInvoke = function(player)
	return { selected = Pads.selectedSlot[player] or 1, slots = SaveStore.summaries(player.UserId) }
end

slotActionEvent.OnServerEvent:Connect(function(player, action, n)
	n = tonumber(n)
	if not n or n % 1 ~= 0 or n < 1 or n > SaveStore.SLOTS then
		return
	end
	if action == "select" then
		Pads.selectedSlot[player] = n
		Pads.refreshFor(player)
	elseif action == "delete" then
		SaveStore.update(player.UserId, n, function()
			return nil
		end)
	end
	slotActionEvent:FireClient(player, "changed")
end)
