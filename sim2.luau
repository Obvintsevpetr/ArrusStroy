local Config = (function()
-- Все настройки игры в одном месте. Значения совпадают с 3D-превью.
local Config = {}

-- ID мест (заполним после публикации). 0 = тест в Studio.
Config.LOBBY_PLACE_ID = 104361509008795
Config.GAME_PLACE_ID = 79074819792668

-- Музыка: rbxassetid музыки из Creator Store ("" = встроенная мелодия).
Config.MUSIC_ID = "rbxassetid://1839945406"
Config.MUSIC_VOLUME = 0.5

-- Лобби
Config.PAD_COUNT = 4
Config.MAX_PARTY = 4
Config.PAD_RADIUS = 6.5
Config.COUNTDOWN_FULL = 5

-- ---------------- Снег ----------------
Config.STUDS_PER_METER = 2
Config.RES = 2 -- клеток снега на 1 стад (клетка 0.5×0.5 стада = 0.25×0.25 м)
Config.CELL_M2 = 0.0625 -- площадь клетки в м²
Config.SNOWBALLS_PER_M3 = 10 -- снежков за 1 м³ снега
Config.SPC = Config.SNOWBALLS_PER_M3 * Config.CELL_M2 -- снежков за 1 м глубины одной клетки
Config.VIS = 1.4 -- во сколько стадов рисуется 1 м глубины (тонкий снег)
Config.FLOOR = 0.2 -- верх покрытия под снегом
Config.SQ = 20 -- сторона квадрата в стадах (10×10 м)
Config.AUTO = 0.9 -- убрал 90% квадрата — остаток тает сам
Config.PLOW_FORWARD = 7 -- центр рамки перед игроком (стады)
Config.PLOW_LENGTH = 1.6 -- длина рамки (стады)
Config.WALK = 16
Config.RETURN_TO_LOBBY_AFTER = 40
Config.COINS_PER_SNOWBALL = 1

-- Лопата очищает полосу своей ширины (в стадах; в метрах — вдвое меньше).
Config.Shovels = {
	{ Id = 1, Name = "Деревянная лопата", Width = 2.4, Price = 0, Color = Color3.fromRGB(160, 110, 65), Material = Enum.Material.Wood },
	{ Id = 2, Name = "Стальная лопата", Width = 3.4, Price = 100, Color = Color3.fromRGB(170, 176, 185), Material = Enum.Material.Metal },
	{ Id = 3, Name = "Широкая лопата", Width = 4.4, Price = 400, Color = Color3.fromRGB(70, 130, 220), Material = Enum.Material.SmoothPlastic },
	{ Id = 4, Name = "Ручной снегоуборщик", Width = 5.6, Price = 1200, Color = Color3.fromRGB(230, 90, 40), Material = Enum.Material.SmoothPlastic },
	{ Id = 5, Name = "Снегомёт", Width = 7, Price = 3000, Color = Color3.fromRGB(40, 200, 120), Material = Enum.Material.SmoothPlastic },
	{ Id = 6, Name = "Лопата Деда Мороза", Width = 8.8, Price = 7000, Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon },
	-- только за донат (Game Pass «VIP-лопата»), в магазине не продаётся
	{ Id = 7, Name = "👑 VIP-лопата", Width = 10.4, Price = 0, Vip = true, Color = Color3.fromRGB(255, 215, 90), Material = Enum.Material.Neon },
}

Config.Bags = {
	{ Id = 1, Name = "Холщовая сумка", Capacity = 50, Price = 0 },
	{ Id = 2, Name = "Рюкзак", Capacity = 120, Price = 75 },
	{ Id = 3, Name = "Большой рюкзак", Capacity = 300, Price = 300 },
	{ Id = 4, Name = "Сани", Capacity = 700, Price = 1000 },
	{ Id = 5, Name = "Снежный контейнер", Capacity = 1600, Price = 2500 },
	{ Id = 6, Name = "Мешок Деда Мороза", Capacity = 4000, Price = 6000 },
}

-- Улучшения в шале (атрибуты игрока UpW, UpBag, UpSpd, UpPay, UpSq).
Config.PAY_MULT = { 1, 1.25, 1.5, 2 } -- по уровню UpPay (0..3)
Config.SQUARE_BONUS = { 0, 15, 40 } -- по уровню UpSq (0..2)
Config.Upgrades = {
	{ Key = "UpSq", Name = "Бонус за квадрат", Icon = "▦", Angle = 172, Color = Color3.fromRGB(74, 200, 240), Prices = { 250, 800 }, Desc = "Монеты за каждый очищенный квадрат 10×10 м." },
	{ Key = "UpPay", Name = "Выплата", Icon = "💵", Angle = 138, Color = Color3.fromRGB(90, 210, 74), Prices = { 300, 1000, 3000 }, Desc = "Больше монет за каждый проданный снежок." },
	{ Key = "UpBag", Name = "Сумка", Icon = "🎒", Angle = 100, Color = Color3.fromRGB(240, 170, 60), Prices = { 100, 250, 500, 1000, 2000, 4000 }, Desc = "+25% вместимости любой сумки за уровень." },
	{ Key = "UpW", Name = "Ширина лопаты", Icon = "↔", Angle = 62, Color = Color3.fromRGB(34, 230, 255), Prices = { 150, 400, 900 }, Desc = "+0.2 м к ширине очистки за уровень." },
	{ Key = "UpSpd", Name = "Скорость ходьбы", Icon = "👟", Angle = 12, Color = Color3.fromRGB(230, 90, 200), Prices = { 200, 600, 1500 }, Desc = "+10% к скорости ходьбы за уровень." },
}

-- Зоны: левый-ближний угол (X0, Z0), число квадратов NX × NZ, глубина снега в метрах.
Config.Zones = {
	{ Name = "Двор шале", Sign = Vector3.new(0, 0, 36), X0 = -40, Z0 = 40, NX = 4, NZ = 2, Depth = 0.15, Floor = Enum.Material.Pavement, FloorColor = Color3.fromRGB(109, 100, 96) },
	{ Name = "Дорога для гостей", Sign = Vector3.new(-27, 0, 120), SignYaw = -math.pi / 2, X0 = -20, Z0 = 80, NX = 2, NZ = 4, Depth = 0.2, Floor = Enum.Material.Asphalt, FloorColor = Color3.fromRGB(58, 58, 68) },
	{ Name = "Площадь с ёлкой", Sign = Vector3.new(-100, 0, 15), X0 = -140, Z0 = 20, NX = 4, NZ = 4, Depth = 0.25, Floor = Enum.Material.Cobblestone, FloorColor = Color3.fromRGB(126, 112, 100), Hole = 11 },
	{ Name = "Каток", Sign = Vector3.new(100, 0, 15), X0 = 60, Z0 = 20, NX = 4, NZ = 4, Depth = 0.3, Floor = Enum.Material.Ice, FloorColor = Color3.fromRGB(140, 196, 236) },
	{ Name = "Парковка для автобуса", Sign = Vector3.new(-47, 0, 190), SignYaw = -math.pi / 2, X0 = -40, Z0 = 160, NX = 4, NZ = 3, Depth = 0.35, Floor = Enum.Material.Asphalt, FloorColor = Color3.fromRGB(52, 52, 62) },
	-- Новые зоны вокруг курорта. Всё стоит на общей сетке 20×20 стадов без дорожек:
	-- снег лежит везде, кроме базы, гаража и гор. Добавлять только в конец.
	{ Name = "Лыжный склон", Sign = Vector3.new(-100, 0, 100), X0 = -140, Z0 = 100, NX = 4, NZ = 4, Depth = 0.4, Floor = Enum.Material.Ground, FloorColor = Color3.fromRGB(96, 84, 72) },
	{ Name = "Горка для санок", Sign = Vector3.new(100, 0, 100), X0 = 60, Z0 = 100, NX = 4, NZ = 4, Depth = 0.4, Floor = Enum.Material.Ground, FloorColor = Color3.fromRGB(96, 84, 72) },
	{ Name = "Западная аллея", Sign = Vector3.new(-40, 0, 80), X0 = -60, Z0 = 80, NX = 2, NZ = 4, Depth = 0.3, Floor = Enum.Material.Cobblestone, FloorColor = Color3.fromRGB(120, 108, 98) },
	{ Name = "Восточная аллея", Sign = Vector3.new(40, 0, 80), X0 = 20, Z0 = 80, NX = 2, NZ = 4, Depth = 0.3, Floor = Enum.Material.Cobblestone, FloorColor = Color3.fromRGB(120, 108, 98) },
	{ Name = "Сад снеговиков", Sign = Vector3.new(-120, 0, 20), X0 = -140, Z0 = -60, NX = 2, NZ = 4, Depth = 0.45, Floor = Enum.Material.Grass, FloorColor = Color3.fromRGB(60, 92, 58) },
	{ Name = "Тропа у катка", Sign = Vector3.new(100, 0, 20), X0 = 60, Z0 = -60, NX = 4, NZ = 4, Depth = 0.45, Floor = Enum.Material.Slate, FloorColor = Color3.fromRGB(100, 104, 112) },
	{ Name = "Задний двор", Sign = Vector3.new(0, 0, -40), SignYaw = math.pi, X0 = -40, Z0 = -100, NX = 4, NZ = 3, Depth = 0.5, Floor = Enum.Material.WoodPlanks, FloorColor = Color3.fromRGB(120, 84, 56) },
	{ Name = "Дорога к горам", Sign = Vector3.new(0, 0, 220), X0 = -40, Z0 = 220, NX = 4, NZ = 4, Depth = 0.55, Floor = Enum.Material.Asphalt, FloorColor = Color3.fromRGB(52, 52, 62) },
}

-- Версия раскладки квадратов: старые сохранения с другой раскладкой не применяются.
Config.LAYOUT_VERSION = 2

-- ---------------- Долина ----------------
-- Всё внутри круга VALLEY_R (центр VALLEY_C) — снег. Его окружает железная дорога с поездом.
Config.VALLEY_C = Vector3.new(0, 0, 100)
Config.VALLEY_R = 230
Config.TRACK_R = 252
Config.TRAIN_SPEED = 24 -- стадов в секунду
Config.TRAIN_GAP = 16.5 -- расстояние между вагонами
Config.TRAIN_Y = 3.4 -- высота центра платформы вагона
-- База и гараж (без снега): {x0, z0, x1, z1}
Config.BASE_RECT = { -40, -40, 40, 40 }
Config.GARAGE_RECT = { -100, -40, -40, 20 }
-- Салон машин и площадка выгрузки снега (слева от дома)
Config.SALON_RECT = { -96, -37, -44, -11 }
Config.UNLOAD_RECT = { -96, -6, -44, 17 }

local function inRect(x: number, z: number, r: { number }): boolean
	return x >= r[1] and x < r[3] and z >= r[2] and z < r[4]
end
Config.inRect = inRect

-- Клетки сетки, занятые зонами выше
local SQ0 = 20
local taken: { [string]: boolean } = {}
for _, zone in ipairs(Config.Zones) do
	for i = 0, zone.NX - 1 do
		for j = 0, zone.NZ - 1 do
			taken[(zone.X0 + i * SQ0) .. "," .. (zone.Z0 + j * SQ0)] = true
		end
	end
end
local function inValley(x0: number, z0: number): boolean
	local c, R = Config.VALLEY_C, Config.VALLEY_R
	for _, p in ipairs({ { x0, z0 }, { x0 + SQ0, z0 }, { x0, z0 + SQ0 }, { x0 + SQ0, z0 + SQ0 } }) do
		if (p[1] - c.X) ^ 2 + (p[2] - c.Z) ^ 2 > R * R then
			return false
		end
	end
	return true
end
-- Клетка сетки — часть игровой долины (снег, база или гараж)?
function Config.isValleyCell(x0: number, z0: number): boolean
	return inValley(x0, z0)
end
-- Остальная долина — «Снежная долина»: полосы по рядам, без табличек.
do
	local c = Config.VALLEY_C
	for z0 = -140, 340, SQ0 do
		local run: { number }? = nil
		for x0 = -260, 260, SQ0 do
			local free = inValley(x0, z0)
				and not taken[x0 .. "," .. z0]
				and not inRect(x0 + 1, z0 + 1, Config.BASE_RECT)
				and not inRect(x0 + 1, z0 + 1, Config.GARAGE_RECT)
			if free and run then
				run[2] += 1
			elseif free then
				run = { x0, 1 }
			end
			if run and (not free or x0 == 260) then
				local dist = math.sqrt((run[1] + run[2] * SQ0 / 2 - c.X) ^ 2 + (z0 + SQ0 / 2 - c.Z) ^ 2)
				table.insert(Config.Zones, {
					Name = "Снежная долина",
					Filler = true,
					X0 = run[1],
					Z0 = z0,
					NX = run[2],
					NZ = 1,
					Depth = math.floor((0.3 + 0.3 * dist / Config.VALLEY_R) * 100 + 0.5) / 100,
					Floor = Enum.Material.Ground,
					FloorColor = Color3.fromRGB(92, 82, 72),
				})
				if not free then
					run = nil
				end
			end
			if not free then
				run = nil
			end
		end
	end
end

-- Всего квадратов на карте.
Config.TOTAL_SQUARES = 0
for _, zone in ipairs(Config.Zones) do
	Config.TOTAL_SQUARES += zone.NX * zone.NZ
end

-- ---------------- Пасхалки ----------------
-- Спрятаны по краю долины, у железной дороги. Над каждой — золотой луч,
-- рядом светится золотая снежинка: подойди — получишь монеты.
Config.Eggs = {
	{ Name = "Йети", Kind = "yeti", Reward = 500 },
	{ Name = "Сани Деда Мороза", Kind = "sleigh", Reward = 750 },
	{ Name = "Иглу", Kind = "igloo", Reward = 400 },
	{ Name = "Пингвины", Kind = "penguins", Reward = 400 },
	{ Name = "Сундук с золотом", Kind = "chest", Reward = 1000 },
	{ Name = "Снеговик-великан", Kind = "giant", Reward = 500 },
	{ Name = "Золотая ёлка", Kind = "goldtree", Reward = 750 },
	{ Name = "Ледяной кристалл", Kind = "crystal", Reward = 600 },
}
Config.EGGS_ALL_BONUS = 5000 -- за все найденные секреты

-- ---------------- Машины для уборки снега ----------------
-- Width — ширина отвала в стадах (м × 2), Speed — стады/с (м/с × 2), Capacity — бункер в снежках.
Config.Vehicles = {
	{ Id = 1, Name = "Снежный трактор", Icon = "🚜", Price = 5000, Width = 8, Speed = 4, Capacity = 4000, Color = Color3.fromRGB(240, 130, 30), Accent = Color3.fromRGB(255, 210, 60) },
	{ Id = 2, Name = "Снегоход Йети", Icon = "🛷", Price = 15000, Width = 12, Speed = 7, Capacity = 8000, Color = Color3.fromRGB(235, 242, 255), Accent = Color3.fromRGB(90, 160, 230) },
	{ Id = 3, Name = "Ледяной вездеход", Icon = "🧊", Price = 35000, Width = 16, Speed = 10, Capacity = 13000, Color = Color3.fromRGB(120, 210, 255), Accent = Color3.fromRGB(230, 250, 255) },
	{ Id = 4, Name = "Трактор Йети-великана", Icon = "🦍", Price = 60000, Width = 20, Speed = 13, Capacity = 18000, Color = Color3.fromRGB(70, 110, 200), Accent = Color3.fromRGB(240, 245, 255) },
	{ Id = 5, Name = "Сани Деда Мороза", Icon = "🎅", Price = 100000, Width = 24, Speed = 16, Capacity = 23000, Color = Color3.fromRGB(200, 30, 40), Accent = Color3.fromRGB(255, 205, 60) },
}

-- ---------------- Донат ----------------
-- Roblox сам выдаёт владельцу игры все его Game Pass. false = владелец играет как обычный игрок.
Config.OWNER_GETS_PASSES = false
-- Id — номер товара с create.roblox.com (0 = ещё не создан, кнопка пишет «скоро»).
Config.Passes = {
	{ Key = "PassX2", Name = "×2 монеты", Icon = "💰", Price = 99, Id = 2109572215, Desc = "Вдвое больше монет за каждый снежок. Навсегда." },
	{ Key = "PassBag", Name = "Бездонная сумка", Icon = "🎒", Price = 149, Id = 2107863147, Desc = "Любая сумка вмещает вдвое больше. Навсегда." },
	{ Key = "PassSpeed", Name = "Быстрые ноги", Icon = "⚡", Price = 79, Id = 2111013120, Desc = "+30% к скорости ходьбы. Навсегда." },
	{ Key = "PassVip", Name = "VIP-лопата", Icon = "👑", Price = 299, Id = 2107899148, Desc = "Золотая лопата шире всех (5.2 м) — сразу. Навсегда." },
}
Config.Products = {
	{ Key = "Coins1k", Name = "1 000 монет", Icon = "💰", Price = 25, Id = 3740675046, Coins = 1000, Desc = "Монеты сразу в твою ячейку сохранения." },
	{ Key = "Coins10k", Name = "10 000 монет", Icon = "💎", Price = 149, Id = 3740675484, Coins = 10000, Desc = "Большая пачка монет в твою ячейку." },
	{ Key = "Coins15k", Name = "15 000 монет", Icon = "💎", Price = 199, Id = 3740676570, Coins = 15000, Desc = "Ещё больше монет — на лучшие лопаты." },
	{ Key = "Coins20k", Name = "20 000 монет", Icon = "👑", Price = 249, Id = 3740676959, Coins = 20000, Desc = "Самая выгодная пачка монет." },
	{ Key = "AutoSell", Name = "Авто-продажа", Icon = "🚀", Price = 35, Id = 3740680869, Desc = "10 минут снежки продаются сами, где бы ты ни был." },
}

-- ---------------- Формулы (общие для сервера и клиента) ----------------
local function attr(p: Instance, name: string, default: number): number
	local v = p:GetAttribute(name)
	return typeof(v) == "number" and v or default
end

-- Машина, на которой игрок сейчас едет (или nil).
function Config.driving(player: Instance): any
	local id = player:GetAttribute("Driving")
	return type(id) == "number" and Config.Vehicles[id] or nil
end

-- Куда складывается снег: бункер машины или сумка.
function Config.loadAttr(player: Instance): string
	return Config.driving(player) and "VSnow" or "Snowballs"
end

function Config.loadCapacity(player: Instance): number
	local v = Config.driving(player)
	return v and v.Capacity or Config.bagCapacity(player)
end

function Config.load(player: Instance): number
	return attr(player, Config.loadAttr(player), 0)
end

-- Убирает ли игрок снег прямо сейчас (лопата в руках или едет на машине).
function Config.canPlow(player: Player): boolean
	if Config.driving(player) then
		return true
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("Shovel") ~= nil
end

-- Ширина полосы очистки в стадах.
function Config.plowWidth(player: Instance): number
	local v = Config.driving(player)
	if v then
		return v.Width
	end
	local sh = Config.Shovels[attr(player, "Shovel", 1)] or Config.Shovels[1]
	return sh.Width + attr(player, "UpW", 0) * 0.4
end

function Config.bagCapacity(player: Instance): number
	local bag = Config.Bags[attr(player, "Bag", 1)] or Config.Bags[1]
	local pass = player:GetAttribute("PassBag") and 2 or 1
	return math.floor(bag.Capacity * (1 + 0.25 * attr(player, "UpBag", 0)) * pass + 0.5)
end

function Config.walkSpeed(player: Instance): number
	local v = Config.driving(player)
	if v then
		return v.Speed
	end
	local pass = player:GetAttribute("PassSpeed") and 1.3 or 1
	return Config.WALK * (1 + 0.1 * attr(player, "UpSpd", 0)) * pass
end

return Config
end)()
local SnowGrid = (function()
-- Данные снега без деталей: одинаково строятся на сервере и у каждого игрока.
-- Зона — сетка клеток 0.5×0.5 стада, разбитая на квадраты 10×10 м.
-- Лопата очищает клетки в рамке перед игроком (plow). Результат детерминирован:
-- клиент убирает снег сразу у себя, сервер повторяет то же самое и рассылает остальным.
local Config = Config

local SnowGrid = {}
SnowGrid.__index = SnowGrid

local RES = Config.RES
local SQ = Config.SQ
local SQC = SQ * RES
SnowGrid.SQC = SQC

export type Square = {
	index: number,
	zi: number,
	si: number,
	sj: number,
	x0: number,
	z0: number,
	depth: number,
	init: number,
	left: number,
	done: boolean,
}

local function round2(x: number): number
	return math.floor(x * 100 + 0.5) / 100
end

function SnowGrid.new()
	local self = setmetatable({}, SnowGrid)
	self.zones = {}
	self.squares = {} :: { Square }
	self.total = 0
	self.left = 0
	for zi, cfg in ipairs(Config.Zones) do
		local W, D = cfg.NX * SQC, cfg.NZ * SQC
		local cx, cz = cfg.X0 + cfg.NX * SQ / 2, cfg.Z0 + cfg.NZ * SQ / 2
		local z = { cfg = cfg, zi = zi, W = W, D = D, d = table.create(W * D, 0), sqs = {} }
		for sj = 0, cfg.NZ - 1 do
			for si = 0, cfg.NX - 1 do
				local x0, z0 = cfg.X0 + si * SQ, cfg.Z0 + sj * SQ
				local noise = NOISE(x0 * 0.05, z0 * 0.05, zi * 3.3)
				local sq: Square = {
					index = #self.squares + 1,
					zi = zi,
					si = si,
					sj = sj,
					x0 = x0,
					z0 = z0,
					depth = math.max(0.1, round2(cfg.Depth + noise * 0.04)),
					init = 0,
					left = 0,
					done = false,
				}
				table.insert(z.sqs, sq)
				table.insert(self.squares, sq)
			end
		end
		for j = 0, D - 1 do
			for i = 0, W - 1 do
				local x, zz = cfg.X0 + (i + 0.5) / RES, cfg.Z0 + (j + 0.5) / RES
				local inHole = cfg.Hole and math.sqrt((x - cx) ^ 2 + (zz - cz) ^ 2) < cfg.Hole
				if not inHole then
					local sq = z.sqs[(j // SQC) * cfg.NX + (i // SQC) + 1]
					z.d[j * W + i + 1] = sq.depth
					sq.init += sq.depth
				end
			end
		end
		for _, sq in ipairs(z.sqs) do
			sq.left = sq.init
			self.total += sq.init
		end
		self.zones[zi] = z
	end
	self.left = self.total
	return self
end

function SnowGrid:squareAt(zi: number, i: number, j: number): Square
	local z = self.zones[zi]
	return z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
end

-- Высота верха снега (или покрытия) в точке.
function SnowGrid:heightAt(x: number, zz: number): number
	for _, z in ipairs(self.zones) do
		local i, j = math.floor((x - z.cfg.X0) * RES), math.floor((zz - z.cfg.Z0) * RES)
		if i >= 0 and j >= 0 and i < z.W and j < z.D then
			return Config.FLOOR + z.d[j * z.W + i + 1] * Config.VIS
		end
	end
	return Config.FLOOR
end

-- Очистить одну клетку (k — индекс в зоне, с 1). Возвращает снятую глубину.
function SnowGrid:clearCell(zi: number, k: number): (number, Square?)
	local z = self.zones[zi]
	local dv = z and z.d[k]
	if not dv or dv <= 0 then
		return 0, nil
	end
	z.d[k] = 0
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	local sq = z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
	sq.left -= dv
	self.left -= dv
	return dv, sq
end

-- Вернуть снег в клетку (сервер отклонил предсказание клиента).
function SnowGrid:restoreCell(zi: number, k: number): Square?
	local z = self.zones[zi]
	if not z or not z.d[k] or z.d[k] > 0 then
		return nil
	end
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	local sq = z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
	if sq.done then
		return nil
	end
	-- клетки в лунке под ёлкой снега не имеют
	local cfg = z.cfg
	if cfg.Hole then
		local x, zz = cfg.X0 + (i + 0.5) / RES, cfg.Z0 + (j + 0.5) / RES
		local cx, cz = cfg.X0 + cfg.NX * SQ / 2, cfg.Z0 + cfg.NZ * SQ / 2
		if math.sqrt((x - cx) ^ 2 + (zz - cz) ^ 2) < cfg.Hole then
			return nil
		end
	end
	z.d[k] = sq.depth
	sq.left += sq.depth
	self.left += sq.depth
	return sq
end

-- Центр клетки в мире.
function SnowGrid:cellCenter(zi: number, k: number): (number, number)
	local z = self.zones[zi]
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	return z.cfg.X0 + (i + 0.5) / RES, z.cfg.Z0 + (j + 0.5) / RES
end

-- Квадрат дочищен: обнулить всё, вернуть остаток.
function SnowGrid:clearSquare(sq: Square): number
	if sq.done then
		return 0
	end
	sq.done = true
	local rest = math.max(0, sq.left)
	self.left -= rest
	sq.left = 0
	local z = self.zones[sq.zi]
	for j = sq.sj * SQC, sq.sj * SQC + SQC - 1 do
		for i = sq.si * SQC, sq.si * SQC + SQC - 1 do
			z.d[j * z.W + i + 1] = 0
		end
	end
	return rest
end

-- Лопата: очистить клетки в рамке перед игроком.
-- Возвращает: снято (клетка·метр), снежков, тронутые квадраты, «впереди снег», список очищенных клеток {zi, k, ...}.
function SnowGrid:plow(pos: Vector3, look: Vector3, moved: number, hw: number, budget: number)
	local fx, fz = look.X, look.Z
	local rx, rz = -fz, fx
	local PF, PL = Config.PLOW_FORWARD, Config.PLOW_LENGTH
	local f0, f1 = PF - PL / 2 - math.min(moved, 6), PF + PL / 2
	local minx, maxx, minz, maxz = math.huge, -math.huge, math.huge, -math.huge
	for _, f in ipairs({ f0, f1 }) do
		for _, u in ipairs({ -hw, hw }) do
			local x, zz = pos.X + fx * f + rx * u, pos.Z + fz * f + rz * u
			minx, maxx = math.min(minx, x), math.max(maxx, x)
			minz, maxz = math.min(minz, zz), math.max(maxz, zz)
		end
	end
	local SPC = Config.SPC
	local removed, gained, ahead = 0, 0, false
	local touched: { [Square]: boolean } = {}
	local cells = {}
	for _, z in ipairs(self.zones) do
		local c = z.cfg
		local i0 = math.max(0, math.floor((minx - c.X0) * RES))
		local i1 = math.min(z.W - 1, math.floor((maxx - c.X0) * RES))
		local j0 = math.max(0, math.floor((minz - c.Z0) * RES))
		local j1 = math.min(z.D - 1, math.floor((maxz - c.Z0) * RES))
		if i0 <= i1 and j0 <= j1 then
			local d, W = z.d, z.W
			for j = j0, j1 do
				local cz = c.Z0 + (j + 0.5) / RES - pos.Z
				for i = i0, i1 do
					local k = j * W + i + 1
					local dv = d[k]
					if dv > 0 then
						local cx = c.X0 + (i + 0.5) / RES - pos.X
						local f = cx * fx + cz * fz
						local u = cx * rx + cz * rz
						if f >= f0 and f <= f1 and math.abs(u) <= hw then
							local sq = z.sqs[(j // SQC) * c.NX + (i // SQC) + 1]
							if not sq.done then
								ahead = true
								local g = dv * SPC
								if g > budget + 1e-6 then
									budget = 0 -- сумка полна: клетку не трогаем, край остаётся ровным
								else
									d[k] = 0
									budget -= g
									gained += g
									removed += dv
									sq.left -= dv
									touched[sq] = true
									table.insert(cells, z.zi)
									table.insert(cells, k)
								end
							end
						end
					end
				end
			end
		end
	end
	self.left -= removed
	return removed, gained, touched, ahead, cells
end

-- Прямоугольники снега квадрата (соседние клетки сливаются — деталей мало).
function SnowGrid:rects(sq: Square): { any }
	local z = self.zones[sq.zi]
	local d, W = z.d, z.W
	local bi, bj = sq.si * SQC, sq.sj * SQC
	local rects = {}
	local open: { [number]: any } = {}
	for lj = 0, SQC - 1 do
		local row = (bj + lj) * W + bi
		local newOpen = {}
		local li = 0
		while li < SQC do
			if d[row + li + 1] > 0 then
				local i0 = li
				while li < SQC and d[row + li + 1] > 0 do
					li += 1
				end
				local key = i0 * 100 + li
				local r = open[key]
				if r then
					r.j1 = lj
				else
					r = { i0 = i0, i1 = li - 1, j0 = lj, j1 = lj }
					table.insert(rects, r)
				end
				newOpen[key] = r
			else
				li += 1
			end
		end
		open = newOpen
	end
	return rects
end

-- Состояние для нового игрока: убранные квадраты и очищенные клетки (длины серий по зонам).
function SnowGrid:encode(): any
	local done = {}
	for _, sq in ipairs(self.squares) do
		if sq.done then
			table.insert(done, sq.index)
		end
	end
	local zones = {}
	for zi, z in ipairs(self.zones) do
		-- серии: чередуем «есть снег/нет снега», начиная со «снег есть»
		local runs, cur, n = {}, true, 0
		for k = 1, z.W * z.D do
			local has = z.d[k] > 0
			if has == cur then
				n += 1
			else
				table.insert(runs, n)
				cur, n = has, 1
			end
		end
		table.insert(runs, n)
		zones[zi] = runs
	end
	return { done = done, zones = zones }
end

-- Применить состояние сервера. Вызывает onCleared(sq) для каждого изменённого квадрата.
function SnowGrid:decode(state: any, onChanged: (Square) -> ())
	local changed: { [Square]: boolean } = {}
	for zi, runs in ipairs(state.zones or {}) do
		local z = self.zones[zi]
		if z then
			local k, has = 1, true
			for _, n in ipairs(runs) do
				if not has then
					for kk = k, k + n - 1 do
						local dv, sq = self:clearCell(zi, kk)
						if dv > 0 and sq then
							changed[sq] = true
						end
					end
				end
				k += n
				has = not has
			end
		end
	end
	for _, idx in ipairs(state.done or {}) do
		local sq = self.squares[idx]
		if sq and not sq.done then
			self:clearSquare(sq)
			changed[sq] = true
		end
	end
	for sq in pairs(changed) do
		onChanged(sq)
	end
end

return SnowGrid
end)()
