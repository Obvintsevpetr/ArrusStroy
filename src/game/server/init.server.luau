-- Сервер ИГРЫ: карта, снег, копание, продажа, магазин, победа.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local GameMap = require(script.GameMap)
local SnowField = require(script.SnowField)
local Shovels = require(script.Shovels)
local Victory = require(script.Victory)

local digEvent = Remotes.event("Dig")
local digFxEvent = Remotes.event("DigFx")
local gainEvent = Remotes.event("Gain")
local soldEvent = Remotes.event("Sold")
local notifyEvent = Remotes.event("Notify")
local buyFunc = Remotes.func("Buy")
Remotes.event("Victory")

local map = GameMap.build()
SnowField.build(map.folder)
workspace:SetAttribute("StartTime", workspace:GetServerTimeNow())

local function notify(player: Player?, text: string)
	if player then
		notifyEvent:FireClient(player, text)
	else
		notifyEvent:FireAllClients(text)
	end
end

-- ---------------- Данные игрока ----------------
-- Всё хранится в атрибутах игрока: сервер меняет, клиент видит и рисует интерфейс.
local function syncLeaderstats(player: Player)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	local coins = ls:FindFirstChild("Монеты") :: IntValue?
	local cleared = ls:FindFirstChild("Снег (м)") :: NumberValue?
	if coins then
		coins.Value = player:GetAttribute("Coins") or 0
	end
	if cleared then
		cleared.Value = player:GetAttribute("Cleared") or 0
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Snowballs", 0)
	player:SetAttribute("Shovel", 1)
	player:SetAttribute("Bag", 1)
	player:SetAttribute("Cleared", 0)

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Монеты"
	coins.Parent = ls
	local cleared = Instance.new("NumberValue")
	cleared.Name = "Снег (м)"
	cleared.Parent = ls
	ls.Parent = player

	player.CharacterAdded:Connect(function()
		task.wait(0.1)
		Shovels.give(player)
	end)
	if player.Character then
		Shovels.give(player)
	end

	task.delay(2, function()
		if player.Parent then
			notify(player, "Убери снег до приезда гостей! Копай лопатой, продавай снежки на базе ❄")
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

-- ---------------- Копание ----------------
local lastDig: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastDig[player] = nil
end)

digEvent.OnServerEvent:Connect(function(player, target)
	if Victory.isDone() then
		return
	end
	local now = os.clock()
	if now - (lastDig[player] or 0) < Config.DIG_COOLDOWN - 0.05 then
		return
	end
	local root = Util.getRoot(player)
	local character = player.Character
	if not root or not character then
		return
	end
	-- копать можно только с лопатой в руках
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or not tool:GetAttribute("Shovel") then
		return
	end
	lastDig[player] = now

	-- клетка, на которую нажал игрок, или клетка перед ним / под ним
	local tile = nil
	if typeof(target) == "Instance" then
		local t = SnowField.getTile(target)
		if t and (SnowField.tilePosition(t) - root.Position).Magnitude <= Config.DIG_RANGE then
			tile = t
		end
	end
	if not tile then
		tile = SnowField.tileAt(root.Position + root.CFrame.LookVector * 3.5)
			or SnowField.tileAt(root.Position)
	end
	if not tile then
		return
	end

	local bag = Config.Bags[player:GetAttribute("Bag")]
	local snowballs = player:GetAttribute("Snowballs") or 0
	local free = bag.Capacity - snowballs
	if free <= 0 then
		notify(player, "Сумка полна! Неси снежки на базу к синему кругу ❄")
		return
	end

	local shovel = Config.Shovels[player:GetAttribute("Shovel")]
	local fxPos = SnowField.tilePosition(tile)
	local removed = SnowField.dig(tile, shovel.Depth, shovel.Radius, free / Config.SNOWBALLS_PER_METER)
	if removed <= 0 then
		return
	end
	local gained = math.min(free, math.floor(removed * Config.SNOWBALLS_PER_METER + 0.5))
	player:SetAttribute("Snowballs", snowballs + gained)
	player:SetAttribute("Cleared", Util.round((player:GetAttribute("Cleared") or 0) + removed, 1))
	syncLeaderstats(player)

	Shovels.swing(player)
	digFxEvent:FireAllClients(fxPos, shovel.Radius)
	gainEvent:FireClient(player, gained, fxPos)
end)

-- ---------------- Продажа ----------------
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, player in ipairs(Util.playersInCircle(map.sellPad.Position, 7, 8)) do
			local snowballs = player:GetAttribute("Snowballs") or 0
			if snowballs > 0 then
				local coins = snowballs * Config.COINS_PER_SNOWBALL
				player:SetAttribute("Snowballs", 0)
				player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + coins)
				syncLeaderstats(player)
				soldEvent:FireClient(player, snowballs, coins)
			end
		end
	end
end)

-- ---------------- Магазин ----------------
buyFunc.OnServerInvoke = function(player, kind, id)
	if type(kind) ~= "string" or type(id) ~= "number" or id % 1 ~= 0 then
		return false, "Ошибка"
	end
	local list, attr
	if kind == "shovel" then
		list, attr = Config.Shovels, "Shovel"
	elseif kind == "bag" then
		list, attr = Config.Bags, "Bag"
	else
		return false, "Ошибка"
	end
	local item = list[id]
	if not item then
		return false, "Ошибка"
	end
	if (player:GetAttribute(attr) or 1) >= id then
		return false, "У тебя уже есть это или лучше"
	end
	local root = Util.getRoot(player)
	if not root or (root.Position - map.shop.Position).Magnitude > 25 then
		return false, "Подойди к магазину на базе"
	end
	local coins = player:GetAttribute("Coins") or 0
	if coins < item.Price then
		return false, ("Не хватает %d монет"):format(item.Price - coins)
	end
	player:SetAttribute("Coins", coins - item.Price)
	player:SetAttribute(attr, id)
	syncLeaderstats(player)
	if kind == "shovel" then
		Shovels.give(player)
	end
	return true, "Куплено: " .. item.Name .. " 🎁"
end

-- ---------------- Прогресс и победа ----------------
SnowField.ZoneCleared.Event:Connect(function(zoneName)
	notify(nil, ("✅ Зона «%s» очищена!"):format(zoneName))
end)

SnowField.AllCleared.Event:Connect(function()
	Victory.trigger(map.folder)
end)
