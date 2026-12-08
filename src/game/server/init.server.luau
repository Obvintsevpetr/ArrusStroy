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
local SaveStore = require(Shared.SaveStore)
local Donate = require(script.Donate)
local Eggs = require(script.Eggs)
local Vehicles = require(script.Vehicles)
local Sleigh = require(script.Sleigh)
local Story = require(script.Story)
local Attractions = require(script.Attractions)
local Moon = require(script.Moon)

local plowFxEvent = Remotes.event("PlowFx")
local gainEvent = Remotes.event("Gain")
local soldEvent = Remotes.event("Sold")
local squareEvent = Remotes.event("SquareCleared")
local notifyEvent = Remotes.event("Notify")
local buyFunc = Remotes.func("Buy")
local upgradeFunc = Remotes.func("Upgrade")
Remotes.event("Victory")

local map = GameMap.build()
SnowField.build(map.folder)
Eggs.build(map.folder, map.eggSpots)
Vehicles.start(map.folder)
Sleigh.kiosk = map.santaKiosk
Sleigh.start(map.folder)
Sleigh.exitVehicle = function(player: Player)
	Vehicles.setDriving(player, 0)
end
Story.init(map.folder)
Attractions.start(map.folder)
Moon.start(map.folder, (Story.lairInfo() :: any).folder)
-- детали для красоты: сосульки, дым из труб, свет из окон, сугробы
do
	local Details = require(Shared.Details)
	Details.decorate(map.folder)
	Details.drifts(map.folder, Config.VALLEY_C, Config.BORDER_R + 40, Config.BORDER_R + 140, 180, 3)
	Details.drifts((Story.lairInfo() :: any).folder, Config.LAIR_C, Config.LAIR_R0 + 20, Config.LAIR_WALL - 30, 120, 5)
end
Sleigh.tripKiosk = map.tripKiosk
Sleigh.tripHome = (Story.lairInfo() :: any).tripSleigh
workspace:SetAttribute("StartTime", workspace:GetServerTimeNow())

local UP_KEYS = { "UpW", "UpBag", "UpSpd", "UpPay", "UpSq" }
local loadSlot: (Player) -> ()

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
	local coins = ls:FindFirstChild("Coins") :: IntValue?
	local cleared = ls:FindFirstChild("Snow (m³)") :: NumberValue?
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

-- ---------------- Сохранения ----------------
-- Из лобби приходит номер ячейки (TeleportData.slot). Убранные квадраты берём из ячейки хозяина.
local slotOf: { [Player]: number } = {}
local joinedAt: { [Player]: number } = {}
local loaded: { [Player]: { play: number, wins: number }? } = {}
local squaresApplied = false
local startedAt = os.clock()

local function teleportData(player: Player): any
	local ok, data = pcall(function()
		return player:GetJoinData().TeleportData
	end)
	return ok and type(data) == "table" and data or {}
end

loadSlot = function(player: Player)
	local data = teleportData(player)
	local slot = tonumber(data.slot) or 1
	slot = math.clamp(math.floor(slot), 1, SaveStore.SLOTS)
	slotOf[player] = slot
	joinedAt[player] = os.clock()
	local s = SaveStore.load(player.UserId, slot)
	if not player.Parent then
		return
	end
	Eggs.load(player, s and s.eggs)
	Vehicles.load(player, s and s.veh, s and s.vsel)
	if s then
		player:SetAttribute("Coins", math.max(0, math.floor(tonumber(s.coins) or 0)))
		player:SetAttribute("Shovel", math.clamp(tonumber(s.shovel) or 1, 1, #Config.Shovels))
		player:SetAttribute("Bag", math.clamp(tonumber(s.bag) or 1, 1, #Config.Bags))
		player:SetAttribute("Cleared", tonumber(s.cleared) or 0)
		player:SetAttribute("MoonScoopLv", math.clamp(math.floor(tonumber(s.mscoop) or 1), 1, #Config.MoonScoops))
		player:SetAttribute("MoonBagLv", math.clamp(math.floor(tonumber(s.mbag) or 1), 1, #Config.MoonBags))
		for _, u in ipairs(Config.Upgrades) do
			local lvl = s.up and tonumber(s.up[u.Key]) or 0
			player:SetAttribute(u.Key, math.clamp(math.floor(lvl), 0, #u.Prices))
		end
		Donate.apply(player)
		Shovels.give(player, true)
		applySpeed(player)
		syncLeaderstats(player)
		local isOwner = data.owner == nil or data.owner == player.UserId
		local fresh = isOwner and not squaresApplied and os.clock() - startedAt < 120
		if fresh then
			squaresApplied = true
			workspace:SetAttribute("OwnerId", player.UserId)
			if tonumber(s.story) == 1 then
				-- финальная миссия пройдена: курорт чистый навсегда, можно ставить развлечения
				Story.setDone()
				local all = {}
				for k = 1, Config.TOTAL_SQUARES do
					all[k] = 1
				end
				SnowField.markDone(all)
				if type(s.done) == "table" and s.doneV == Config.LAYOUT_VERSION then
					SnowField.markDone(s.done, true) -- лунная пыль
				end
				Attractions.load(s.attr or {})
			elseif type(s.done) == "table" and s.doneV == Config.LAYOUT_VERSION then
				SnowField.markDone(s.done)
			end
			if tonumber(s.gnomes) == 1 then
				Moon.gnomesDone(true) -- ракета гномов уже открыта
			end
		end
		notify(player, ("💾 Загружена ячейка %d"):format(slot))
	else
		notify(player, ("💾 Новая игра в ячейке %d"):format(slot))
		if (data.owner == nil or data.owner == player.UserId) and not squaresApplied and os.clock() - startedAt < 120 then
			squaresApplied = true
			workspace:SetAttribute("OwnerId", player.UserId)
		end
	end
	if s and tonumber(s.story) == 1 then
		player:SetAttribute("StoryDone", true) -- финальная миссия пройдена: открыт полёт в логово
	end
	loaded[player] = { play = s and tonumber(s.play) or 0, wins = s and tonumber(s.wins) or 0 }
end

local function saveSlot(player: Player, won: boolean?)
	local slot, base = slotOf[player], loaded[player]
	if not slot or not base then
		return
	end
	local up = {}
	for _, u in ipairs(Config.Upgrades) do
		up[u.Key] = player:GetAttribute(u.Key) or 0
	end
	local play = base.play + (os.clock() - (joinedAt[player] or os.clock()))
	local wins = base.wins + (won and 1 or 0)
	if won then
		base.wins = wins
	end
	local done = SnowField.doneList()
	local isOwner = workspace:GetAttribute("OwnerId") == player.UserId
	local attr = isOwner and workspace:GetAttribute("StoryDone") and Attractions.save() or nil
	local gnomes = isOwner and workspace:GetAttribute("GnomesDone") and 1 or nil
	local storyDone = (player:GetAttribute("StoryDone") or workspace:GetAttribute("StoryDone")) and 1 or 0
	local veh, vsel = Vehicles.save(player)
	SaveStore.update(player.UserId, slot, function(old)
		if attr == nil then
			attr = old and (old :: any).attr or nil
		end
		if gnomes == nil then
			gnomes = old and (old :: any).gnomes or nil
		end
		return {
			coins = math.floor(player:GetAttribute("Coins") or 0),
			shovel = player:GetAttribute("Shovel") or 1,
			bag = player:GetAttribute("Bag") or 1,
			mscoop = player:GetAttribute("MoonScoopLv") or 1,
			mbag = player:GetAttribute("MoonBagLv") or 1,
			up = up,
			done = done,
			doneV = Config.LAYOUT_VERSION,
			cleared = player:GetAttribute("Cleared") or 0,
			wins = wins,
			eggs = Eggs.save(player),
			veh = veh,
			vsel = vsel,
			story = storyDone,
			attr = attr,
			gnomes = gnomes,
			play = math.floor(play),
			t = os.time(),
		}
	end)
end

-- Пасхалки: награда монетами и сообщение
Eggs.onReward = function(player: Player, coins: number)
	player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + coins)
	syncLeaderstats(player)
end
Eggs.notify = function(player: Player, text: string)
	notify(player, text)
end
Eggs.start()
Sleigh.onCoins = function(player: Player)
	syncLeaderstats(player)
end
Vehicles.onChanged = function(player: Player)
	applySpeed(player)
	syncLeaderstats(player)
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
	coins.Name = "Coins"
	coins.Parent = ls
	local cleared = Instance.new("NumberValue")
	cleared.Name = "Snow (m³)"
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

	task.spawn(loadSlot, player)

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
type PlowState = { last: Vector3?, gain: number, gainT: number, fxT: number, fullT: number, win: number?, winT: number? }
local states: { [Player]: PlowState } = {}
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	saveSlot(player)
	slotOf[player], loaded[player], joinedAt[player] = nil, nil, nil
end)

-- автосохранение раз в 30 секунд и при закрытии сервера
task.spawn(function()
	while true do
		task.wait(30)
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(saveSlot, p)
		end
	end
end)
game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(saveSlot, p)
	end
	task.wait(2)
end)

-- Снег идёт в сумку или, если игрок едет на машине, в её бункер.
local function addSnow(player: Player, amount: number): number
	local attr = Config.loadAttr(player)
	local cap = Config.loadCapacity(player)
	local snow = player:GetAttribute(attr) or 0
	local add = math.min(cap - snow, amount)
	if add > 0 then
		player:SetAttribute(attr, math.min(cap, snow + add))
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
	local c = Vector3.new(sq.x0 + Config.SQ / 2, Config.zoneY(zone), sq.z0 + Config.SQ / 2)
	plowFxEvent:FireAllClients(c, Config.SQ / 2, true)
	Remotes.event("SnowCells"):FireAllClients("square", sq.index)
end

-- Игрок очищает снег у себя сразу (без задержки) и присылает очищенные клетки.
-- Сервер проверяет их (рядом с игроком, лопата в руках, сумка не полна),
-- отклонённые возвращает игроку, принятые рассылает остальным.
local snowCellsEvent = Remotes.event("SnowCells")
local plowEvent = Remotes.event("Plow")
local snowStateFunc = Remotes.func("SnowState")

snowStateFunc.OnServerInvoke = function()
	return SnowField.state()
end

plowEvent.OnServerEvent:Connect(function(player, cells, pos, ahead)
	if type(cells) ~= "table" or typeof(pos) ~= "Vector3" then
		return
	end
	local st = states[player]
	if not st then
		st = { last = nil, gain = 0, gainT = 0, fxT = 0, fullT = 0, win = 0, winT = 0 }
		states[player] = st
	end
	local now = os.clock()
	if now - (st.winT or 0) > 1 then
		st.winT, st.win = now, 0
	end
	st.win = (st.win or 0) + #cells
	local root = Util.getRoot(player)
	local valid = not workspace:GetAttribute("Victory")
		and root ~= nil
		and Config.canPlow(player)
		and #cells <= 1200
		and st.win <= 6000
		and (Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z)).Magnitude <= 16
	if not valid then
		snowCellsEvent:FireClient(player, "restore", cells)
		return
	end

	local cap = Config.loadCapacity(player)
	local snow = Config.load(player)
	local hw = Config.plowWidth(player) / 2
	local moonTool = Config.moonTool(player)
	local removed, gained, touched, accepted, rejected = SnowField.applyCells(cells, pos, hw, cap - snow, moonTool)
	if #rejected > 0 then
		snowCellsEvent:FireClient(player, "restore", rejected)
	end
	if #accepted > 0 then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				snowCellsEvent:FireClient(other, "clear", accepted)
			end
		end
	end
	if removed > 0 then
		addSnow(player, gained)
		player:SetAttribute("Cleared", Util.round((player:GetAttribute("Cleared") or 0) + removed * Config.CELL_M2, 2))
		for sq in pairs(touched) do
			if not sq.done and sq.left <= sq.init * (1 - Config.AUTO) then
				SnowField.autoClear(sq, player)
			end
		end
		if now - st.fxT > 0.15 then
			st.fxT = now
			local look = root.CFrame.LookVector
			local c = pos + Vector3.new(look.X, 0, look.Z) * Config.PLOW_FORWARD
			for _, other in ipairs(Players:GetPlayers()) do
				if other ~= player then
					plowFxEvent:FireClient(other, Vector3.new(c.X, SnowField.heightAt(c.X, c.Z), c.Z), hw, false)
				end
			end
		end
		if now - st.gainT > 1 then
			st.gainT = now
			syncLeaderstats(player)
		end
	elseif ahead and snow >= cap - 0.01 and now - st.fullT > 4 then
		st.fullT = now
		if moonTool then
			notify(player, "🧺 Контейнер полон! Неси лунную пыль на лунную базу к жёлтому кругу")
		elseif Config.driving(player) then
			notify(player, "🚜 Бункер полон! Вези снег на площадку выгрузки у гаража ⬇")
		else
			notify(player, "🎒 Сумка полна! Неси снежки на базу к синему кругу ❄")
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		SnowField.flush()
	end
end)

-- ---------------- Продажа ----------------
local lastAutoSell: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(p)
	lastAutoSell[p] = nil
end)
task.spawn(function()
	while true do
		task.wait(0.25)
		local sellers = Util.playersInCircle(map.sellPad.Position, 7, 8)
		-- авто-продажа (донат): продаём где угодно
		local now = workspace:GetServerTimeNow()
		for _, p in ipairs(Players:GetPlayers()) do
			if (p:GetAttribute("AutoSellUntil") or 0) > now and not table.find(sellers, p) and now - (lastAutoSell[p] or 0) > 3 then
				lastAutoSell[p] = now
				table.insert(sellers, p)
			end
		end
		-- машины выгружают снег на площадке у гаража
		local unloaders = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local root = Util.getRoot(p)
			local auto = (p:GetAttribute("AutoSellUntil") or 0) > now and table.find(sellers, p) ~= nil
			if root and Config.driving(p) and Config.inRect(root.Position.X, root.Position.Z, Config.UNLOAD_RECT) or auto then
				table.insert(unloaders, p)
			end
		end
		local function sell(player: Player, attr: string)
			local snowballs = math.floor(player:GetAttribute(attr) or 0)
			if snowballs > 0 then
				local mult = (Config.PAY_MULT[(player:GetAttribute("UpPay") or 0) + 1] or 1) * (player:GetAttribute("PassX2") and 2 or 1)
				local coins = math.floor(snowballs * Config.COINS_PER_SNOWBALL * mult)
				player:SetAttribute(attr, 0)
				player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + coins)
				syncLeaderstats(player)
				soldEvent:FireClient(player, snowballs, coins)
			end
		end
		for _, player in ipairs(sellers) do
			sell(player, "Snowballs")
		end
		for _, player in ipairs(unloaders) do
			sell(player, "VSnow")
		end
	end
end)

-- Лунная пыль продаётся на лунной базе
Moon.onSell = function(player: Player, dust: number): number
	local mult = (Config.PAY_MULT[(player:GetAttribute("UpPay") or 0) + 1] or 1) * (player:GetAttribute("PassX2") and 2 or 1)
	local coins = math.floor(dust * Config.MOON_COINS * mult)
	player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + coins)
	syncLeaderstats(player)
	soldEvent:FireClient(player, dust, coins)
	return coins
end
Moon.onCoins = function(player: Player, coins: number)
	player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + coins)
	syncLeaderstats(player)
end
Moon.notify = notify
Moon.onUpgrade = function(p: Player)
	task.spawn(saveSlot, p)
end
Moon.onGnomesDone = function()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(saveSlot, p)
	end
end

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
	if not item or item.Vip then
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

-- ---------------- Улучшения (компьютер в шале) ----------------
upgradeFunc.OnServerInvoke = function(player, key)
	local u
	for _, it in ipairs(Config.Upgrades) do
		if it.Key == key then
			u = it
		end
	end
	if not u then
		return false, "Ошибка"
	end
	local root = Util.getRoot(player)
	if not root or (root.Position - map.computer.Position).Magnitude > 16 then
		return false, "Подойди к компьютеру в шале"
	end
	local lvl = player:GetAttribute(key) or 0
	local price = u.Prices[lvl + 1]
	if not price then
		return false, "Уже максимум ✔"
	end
	local coins = player:GetAttribute("Coins") or 0
	if coins < price then
		return false, ("Не хватает %s монет"):format(Util.format(price - coins))
	end
	player:SetAttribute("Coins", coins - price)
	player:SetAttribute(key, lvl + 1)
	syncLeaderstats(player)
	return true, ("Улучшено: %s — уровень %d ⬆"):format(u.Name, lvl + 1)
end

-- ---------------- Донат ----------------
Donate.onGranted = function(player, key)
	if key == "PassVip" then
		Shovels.give(player, true)
	end
	applySpeed(player)
	syncLeaderstats(player)
	task.spawn(saveSlot, player)
end
Donate.start()

-- ---------------- Победа ----------------
-- Весь снег убран → финальная миссия (Story). Спасли Деда Мороза — победа, остались — грустный конец.
Story.notify = notify
Story.stopRides = function()
	for _, p in ipairs(Players:GetPlayers()) do
		Vehicles.setDriving(p, 0)
	end
	Sleigh.stopAll()
end
Story.onWin = function()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(saveSlot, p, true)
	end
	Victory.trigger(map.folder)
end
Story.onTragic = function()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(saveSlot, p)
	end
	Victory.tragic()
end
-- Тест для автора игры: кнопка ⚡ сразу убирает весь снег (чтобы проверить финальную миссию)
local function isCreator(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroup(game.CreatorId)
	end)
	return ok and rank >= 255
end
Players.PlayerAdded:Connect(function(player)
	if isCreator(player) then
		player:SetAttribute("IsCreator", true)
	end
end)
for _, p in ipairs(Players:GetPlayers()) do
	if isCreator(p) then
		p:SetAttribute("IsCreator", true)
	end
end
Remotes.event("DevClear").OnServerEvent:Connect(function(player)
	if not player:GetAttribute("IsCreator") or workspace:GetAttribute("Story") then
		return
	end
	local all = {}
	for k = 1, Config.TOTAL_SQUARES do
		all[k] = 1
	end
	SnowField.markDone(all)
end)

SnowField.onAllCleared = function()
	if workspace:GetAttribute("StoryDone") then
		return -- курорт уже спасён (загрузка сохранения)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(saveSlot, p)
	end
	Story.start()
end
