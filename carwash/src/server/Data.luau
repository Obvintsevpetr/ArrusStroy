-- Данные игрока: загрузка, сохранение, деньги и опыт.
-- Деньги, опыт и уровень дублируются в атрибутах игрока (их видит интерфейс).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

function Data.load(player: Player): any
	local saved = nil
	if store then
		for attempt = 1, 3 do
			local ok, res = pcall(function()
				return (store :: DataStore):GetAsync("p_" .. player.UserId)
			end)
			if ok then
				saved = res
				break
			end
			warn("[Data] load failed:", res)
			task.wait(attempt)
		end
	end
	local d = type(saved) == "table" and merge(saved, defaults()) or defaults()
	profiles[player] = d
	loadedAt[player] = os.time()
	player:SetAttribute("Money", d.money)
	player:SetAttribute("XP", d.xp)
	player:SetAttribute("Level", d.level)
	player:SetAttribute("Tut", d.tut)
	player:SetAttribute("Tool", d.tool)
	return d
end

function Data.save(player: Player)
	local d = profiles[player]
	if not d or not store then
		return
	end
	d.seen = os.time()
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("p_" .. player.UserId, d)
	end)
	if not ok then
		warn("[Data] save failed:", err)
	end
end

function Data.release(player: Player)
	Data.save(player)
	profiles[player] = nil
	loadedAt[player] = nil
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
