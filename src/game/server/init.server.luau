-- Сервер ИГРЫ: карта, тонкий снег, авто-уборка лопатой, квадраты, продажа, магазин, победа.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local GameMap = require(script.GameMap)
local SnowField = require(script.SnowField)
local Shovels = require(script.Shovels)
local Victory = require(script.Victory)

local plowFxEvent = Remotes.event("PlowFx")
local gainEvent = Remotes.event("Gain")
local soldEvent = Remotes.event("Sold")
local squareEvent = Remotes.event("SquareCleared")
local notifyEvent = Remotes.event("Notify")
local buyFunc = Remotes.func("Buy")
Remotes.event("Victory")

local map = GameMap.build()
SnowField.build(map.folder)
workspace:SetAttribute("StartTime", workspace:GetServerTimeNow())

local UP_KEYS = { "UpW", "UpBag", "UpSpd", "UpPay", "UpSq" }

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
	local cleared = ls:FindFirstChild("Снег (м³)") :: NumberValue?
	if coins then
		coins.Value = player:GetAttribute("Coins") or 0
	end
	if cleared then
		cleared.Value = player:GetAttribute("Cleared") or 0
	end
end

local function applySpeed(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.walkSpeed(player)
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Snowballs", 0)
	player:SetAttribute("Shovel", 1)
	player:SetAttribute("Bag", 1)
	player:SetAttribute("Cleared", 0)
	for _, key in ipairs(UP_KEYS) do
		player:SetAttribute(key, 0)
	end

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Монеты"
	coins.Parent = ls
	local cleared = Instance.new("NumberValue")
	cleared.Name = "Снег (м³)"
	cleared.Parent = ls
	ls.Parent = player

	player.CharacterAdded:Connect(function()
		task.wait(0.1)
		Shovels.give(player, true)
		applySpeed(player)
	end)
	if player.Character then
		Shovels.give(player, true)
		applySpeed(player)
	end
	player:GetAttributeChangedSignal("UpSpd"):Connect(function()
		applySpeed(player)
	end)

	task.delay(2, function()
		if player.Parent then
			notify(player, "Убери снег до приезда гостей! Иди с лопатой по снегу — он убирается полосой ❄")
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

-- ---------------- Авто-уборка лопатой ----------------
-- Пока лопата в руках, она сама снимает снег в рамке перед игроком.
type PlowState = { last: Vector3?, gain: number, gainT: number, fxT: number, fullT: number }
local states: { [Player]: PlowState } = {}
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

local function addSnow(player: Player, amount: number): number
	local cap = Config.bagCapacity(player)
	local snow = player:GetAttribute("Snowballs") or 0
	local add = math.min(cap - snow, amount)
	if add > 0 then
		player:SetAttribute("Snowballs", math.min(cap, snow + add))
	end
	return math.max(0, add)
end

SnowField.onSquareCleared = function(sq, player, rest)
	local zone = Config.Zones[sq.zi]
	if player then
		local gain = addSnow(player, rest * Config.SPC)
		player:SetAttribute("Cleared", Util.round((player:GetAttribute("Cleared") or 0) + rest * Config.CELL_M2, 1))
		local bonus = Config.SQUARE_BONUS[(player:GetAttribute("UpSq") or 0) + 1] or 0
		if bonus > 0 then
			player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + bonus)
		end
		syncLeaderstats(player)
		squareEvent:FireClient(player, math.floor(gain), bonus, zone.Name)
	end
	local c = Vector3.new(sq.x0 + Config.SQ / 2, Config.FLOOR, sq.z0 + Config.SQ / 2)
	plowFxEvent:FireAllClients(c, Config.SQ / 2, true)
end

local TICK = 0.05
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < TICK then
		return
	end
	acc = 0
	if Victory.isDone() then
		return
	end
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local st = states[player]
		if not st then
			st = { last = nil, gain = 0, gainT = 0, fxT = 0, fullT = 0 }
			states[player] = st
		end
		local root = Util.getRoot(player)
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if not root or not tool or not tool:GetAttribute("Shovel") then
			st.last = nil
			continue
		end
		local pos = root.Position
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if look.Magnitude < 0.01 then
			continue
		end
		look = look.Unit
		local moved = st.last and Vector3.new(pos.X - st.last.X, 0, pos.Z - st.last.Z).Magnitude or 0
		st.last = pos

		local cap = Config.bagCapacity(player)
		local snow = player:GetAttribute("Snowballs") or 0
		local hw = Config.plowWidth(player) / 2
		local removed, gained, touched, ahead = SnowField.plow(pos, look, moved, hw, cap - snow)

		if removed > 0 then
			addSnow(player, gained)
			player:SetAttribute("Cleared", Util.round((player:GetAttribute("Cleared") or 0) + removed * Config.CELL_M2, 2))
			st.gain += gained
			for sq in pairs(touched) do
				if not sq.done and sq.left <= sq.init * (1 - Config.AUTO) then
					SnowField.autoClear(sq, player)
				end
			end
			if now - st.fxT > 0.12 then
				st.fxT = now
				local c = pos + look * Config.PLOW_FORWARD
				plowFxEvent:FireAllClients(Vector3.new(c.X, SnowField.heightAt(c.X, c.Z), c.Z), hw, false)
			end
		elseif ahead and snow >= cap - 0.01 and now - st.fullT > 4 then
			st.fullT = now
			notify(player, "🎒 Сумка полна! Неси снежки на базу к синему кругу ❄")
		end
		if st.gain >= 1 and now - st.gainT > 0.6 then
			st.gainT = now
			local c = pos + look * Config.PLOW_FORWARD
			gainEvent:FireClient(player, math.floor(st.gain), Vector3.new(c.X, SnowField.heightAt(c.X, c.Z), c.Z))
			st.gain -= math.floor(st.gain)
			syncLeaderstats(player)
		end
	end
	SnowField.flush()
end)

-- ---------------- Продажа ----------------
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, player in ipairs(Util.playersInCircle(map.sellPad.Position, 7, 8)) do
			local snowballs = math.floor(player:GetAttribute("Snowballs") or 0)
			if snowballs > 0 then
				local mult = Config.PAY_MULT[(player:GetAttribute("UpPay") or 0) + 1] or 1
				local coins = math.floor(snowballs * Config.COINS_PER_SNOWBALL * mult)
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
		return false, ("Не хватает %s монет"):format(Util.format(item.Price - coins))
	end
	player:SetAttribute("Coins", coins - item.Price)
	player:SetAttribute(attr, id)
	syncLeaderstats(player)
	if kind == "shovel" then
		Shovels.give(player, true)
	end
	return true, "Куплено: " .. item.Name .. " 🎁"
end

-- ---------------- Победа ----------------
SnowField.onAllCleared = function()
	notify(nil, "🎉 Весь снег убран! Гости уже едут!")
	Victory.trigger(map.folder)
end
