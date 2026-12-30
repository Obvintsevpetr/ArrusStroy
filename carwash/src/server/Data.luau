-- Данные игрока: загрузка, сохранение, деньги и опыт.
-- Деньги, опыт и уровень дублируются в атрибутах игрока (их видит интерфейс).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)

local Data = {}

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("CarWash_v1")
end)

local profiles: { [Player]: any } = {}
local loadedAt: { [Player]: number } = {}

Data.onLevelUp = nil :: ((Player, number) -> ())?
Data.onMoney = nil :: ((Player, number, string?) -> ())?

local function defaults(): any
	return {
		v = Config.VERSION,
		money = Config.START_MONEY,
		xp = 0,
		level = 1,
		tut = 0,
		bays = 1,
		walls = {},
		items = {},
		pending = {}, -- купленные, но ещё не распакованные коробки
		stock = { Water = Config.START_WATER, Shampoo = Config.START_SHAMPOO, Wax = Config.START_WAX },
		prices = { wash = Config.Services.wash.Normal, wax = Config.Services.wax.Normal },
		tool = 1,
		staff = {},
		quests = { story = 1, prog = 0, daily = {}, day = 0 },
		stats = { cars = 0, earned = 0, runaways = 0, caught = 0, days = 0, reviews = {}, today = { earned = 0, spent = 0, cars = 0, salary = 0 } },
		likes = 0,
		uniform = 1,
		seen = os.time(),
	}
end

-- дополнить старое сохранение новыми полями
local function merge(into: any, base: any): any
	for k, v in pairs(base) do
		if into[k] == nil then
			into[k] = v
		elseif type(v) == "table" and type(into[k]) == "table" and #v == 0 and next(v) ~= nil then
			merge(into[k], v)
		end
	end
	return into
end

function Data.get(player: Player): any
	return profiles[player]
end

-- ---------------- сохранения (слоты) ----------------
Data.SLOTS = 3
type Slot = { data: any, failed: boolean }
local slots: { [Player]: { Slot } } = {}
local active: { [Player]: number } = {}
local fetching: { [Player]: boolean } = {}

-- первый слот — прежний ключ, поэтому старые сохранения никуда не делись
local function key(player: Player, slot: number): string
	return "p_" .. player.UserId .. (slot > 1 and "_s" .. slot or "")
end

local function fetch(player: Player)
	while fetching[player] do
		task.wait(0.1)
	end
	if slots[player] then
		return
	end
	fetching[player] = true
	local list: { Slot } = {}
	for i = 1, Data.SLOTS do
		local slot: Slot = { data = nil, failed = store ~= nil }
		if store then
			for attempt = 1, 3 do
				local ok, res = pcall(function()
					return (store :: DataStore):GetAsync(key(player, i))
				end)
				if ok then
					slot.failed = false
					slot.data = type(res) == "table" and res or nil
					break
				end
				warn("[Data] load failed:", res)
				task.wait(attempt * 0.5)
			end
			if slot.failed and RunService:IsStudio() then
				slot.failed = false -- в Studio без доступа к хранилищу играем без сохранений
				store = nil
			end
		end
		list[i] = slot
	end
	fetching[player] = nil
	if player.Parent then
		slots[player] = list
	end
end

-- карточки для меню
function Data.list(player: Player): { any }
	fetch(player)
	local out = {}
	for i, s in ipairs(slots[player] or {}) do
		local d = s.data
		out[i] = d and {
			money = d.money or 0,
			level = d.level or 1,
			rating = d.rating or 3,
			day = (d.stats and d.stats.days or 0) + 1,
			cars = d.stats and d.stats.cars or 0,
			bays = d.bays or 1,
			ago = os.time() - (d.seen or os.time()),
		} or { empty = true, failed = s.failed }
	end
	return out
end

-- начать играть выбранным слотом
function Data.load(player: Player, slot: number): any
	fetch(player)
	local s = slots[player] and slots[player][slot]
	if not s or s.failed or profiles[player] then
		return nil
	end
	local d = s.data and merge(s.data, defaults()) or defaults()
	s.data = d
	active[player] = slot
	profiles[player] = d
	loadedAt[player] = os.time()
	player:SetAttribute("Money", d.money)
	player:SetAttribute("XP", d.xp)
	player:SetAttribute("Level", d.level)
	player:SetAttribute("Tut", d.tut)
	player:SetAttribute("Tool", d.tool)
	player:SetAttribute("Slot", slot)
	return d
end

function Data.delete(player: Player, slot: number): boolean
	fetch(player)
	local s = slots[player] and slots[player][slot]
	if not s or s.failed or profiles[player] then
		return false
	end
	if store then
		local ok, err = pcall(function()
			(store :: DataStore):RemoveAsync(key(player, slot))
		end)
		if not ok then
			warn("[Data] delete failed:", err)
			return false
		end
	end
	s.data = nil
	return true
end

function Data.save(player: Player)
	local d = profiles[player]
	local slot = active[player]
	if not d or not store or not slot then
		return
	end
	d.seen = os.time()
	d.rating = player:GetAttribute("Rating") or d.rating
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(key(player, slot), d)
	end)
	if not ok then
		warn("[Data] save failed:", err)
	end
end

function Data.release(player: Player)
	Data.save(player)
	profiles[player] = nil
	loadedAt[player] = nil
	slots[player] = nil
	active[player] = nil
end

-- ---------------- деньги и опыт ----------------
function Data.money(player: Player): number
	local d = profiles[player]
	return d and d.money or 0
end

function Data.addMoney(player: Player, amount: number, reason: string?)
	local d = profiles[player]
	if not d then
		return
	end
	amount = math.floor(amount + 0.5)
	d.money = math.max(0, d.money + amount)
	if amount > 0 then
		d.stats.earned += amount
		d.stats.today.earned += amount
	end
	player:SetAttribute("Money", d.money)
	if Data.onMoney then
		Data.onMoney(player, amount, reason)
	end
end

-- Потратить, если хватает. true — получилось.
function Data.spend(player: Player, amount: number): boolean
	local d = profiles[player]
	if not d or d.money < amount then
		return false
	end
	d.money -= amount
	d.stats.today.spent += amount
	player:SetAttribute("Money", d.money)
	return true
end

function Data.addXP(player: Player, amount: number)
	local d = profiles[player]
	if not d then
		return
	end
	d.xp += amount
	while d.xp >= Config.xpForLevel(d.level) do
		d.xp -= Config.xpForLevel(d.level)
		d.level += 1
		player:SetAttribute("Level", d.level)
		if Data.onLevelUp then
			Data.onLevelUp(player, d.level)
		end
	end
	player:SetAttribute("XP", d.xp)
end

function Data.start()
	-- автосохранение
	task.spawn(function()
		while true do
			task.wait(90)
			for _, p in ipairs(Players:GetPlayers()) do
				task.spawn(Data.save, p)
			end
		end
	end)
	game:BindToClose(function()
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(Data.save, p)
		end
		task.wait(3)
	end)
end

return Data
