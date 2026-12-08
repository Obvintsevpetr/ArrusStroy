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
-- Всё внутри круга VALLEY_R (центр VALLEY_C) — снег. Дальше горы, за горами ходит поезд.
Config.VALLEY_C = Vector3.new(0, 0, 100)
Config.VALLEY_R = 660
-- горы стоят кольцом за долиной, железная дорога — за горами
Config.MOUNTAIN_D = 640
Config.TRACK_R = 830
Config.BORDER_R = 822 -- невидимая стена прямо перед рельсами: дальше поезда не уйти

-- Горы: одинаковые на сервере и у игроков (свой генератор случайных чисел, без Random).
-- Снег лежит до самого подножия: клетки под горой снега не имеют.
Config.MOUNTAIN_FOOT = 0.94 -- радиус подножия = r × 0.94 (шар горы утоплен в землю)
Config.Mountains = {}
do
	local seed = 20251
	local function rnd(a: number, b: number): number
		seed = (seed * 16807) % 2147483647
		return a + (b - a) * seed / 2147483647
	end
	for deg = 0, 351, 9 do
		local a = math.rad(deg + rnd(-3, 3))
		local r = rnd(90, 118)
		local d = Config.MOUNTAIN_D + rnd(0, 25)
		table.insert(Config.Mountains, {
			x = Config.VALLEY_C.X + math.cos(a) * d,
			z = Config.VALLEY_C.Z + math.sin(a) * d,
			r = r,
		})
	end
end

-- Точка под горой (margin — запас в стадах)?
function Config.inMountain(x: number, z: number, margin: number?): boolean
	local m = margin or 0
	for _, mt in ipairs(Config.Mountains) do
		local f = mt.r * Config.MOUNTAIN_FOOT + m
		if (x - mt.x) ^ 2 + (z - mt.z) ^ 2 < f * f then
			return true
		end
	end
	return false
end

-- Полёт с Дедом Морозом: круг над долиной
Config.SANTA_R = 340
Config.SANTA_H = 140
Config.SANTA_SPEED = 45
Config.SANTA_RIDE_PRICE = 5000
Config.SANTA_LAP = 2 * math.pi * Config.SANTA_R / Config.SANTA_SPEED -- один круг, секунд
Config.FLY_SPEED = 70 -- свои сани (Game Pass)
Config.TRAIN_SPEED = 40 -- стадов в секунду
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
-- Квадрат в долине: центр внутри круга и квадрат не целиком под одной горой.
local function inValley(x0: number, z0: number): boolean
	local c, R = Config.VALLEY_C, Config.VALLEY_R
	local cx, cz = x0 + SQ0 / 2, z0 + SQ0 / 2
	if (cx - c.X) ^ 2 + (cz - c.Z) ^ 2 > R * R then
		return false
	end
	for _, mt in ipairs(Config.Mountains) do
		local f = mt.r * Config.MOUNTAIN_FOOT - 1
		local all = true
		for _, p in ipairs({ { x0, z0 }, { x0 + SQ0, z0 }, { x0, z0 + SQ0 }, { x0 + SQ0, z0 + SQ0 } }) do
			if (p[1] - mt.x) ^ 2 + (p[2] - mt.z) ^ 2 > f * f then
				all = false
				break
			end
		end
		if all then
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
	local R = Config.VALLEY_R
	local zFrom, zTo = (c.Z - R) // SQ0 * SQ0 - SQ0, (c.Z + R) // SQ0 * SQ0
	local xFrom, xTo = (c.X - R) // SQ0 * SQ0 - SQ0, (c.X + R) // SQ0 * SQ0
	for z0 = zFrom, zTo, SQ0 do
		local run: { number }? = nil
		for x0 = xFrom, xTo, SQ0 do
			local free = inValley(x0, z0)
				and not taken[x0 .. "," .. z0]
				and not inRect(x0 + 1, z0 + 1, Config.BASE_RECT)
				and not inRect(x0 + 1, z0 + 1, Config.GARAGE_RECT)
			if free and run then
				run[2] += 1
			elseif free then
				run = { x0, 1 }
			end
			if run and (not free or x0 == xTo) then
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

-- Всего квадратов на карте (на Земле; Луна — отдельно).
Config.TOTAL_SQUARES = 0
for _, zone in ipairs(Config.Zones) do
	Config.TOTAL_SQUARES += zone.NX * zone.NZ
end

-- ---------------- Луна ----------------
-- Далеко на юге, высоко в небе: на своих санях лететь около 3 минут, на ракете гномов — 30 секунд.
-- Лунная пыль — тонкий слой, 60 квадратов. Её чистят лунным совком (берётся на лунной базе).
Config.MOON_C = Vector3.new(0, 7000, -10400) -- центр лунной площадки (верх поверхности)
Config.MOON_R = 180 -- радиус ровной площадки
Config.MOON_BALL = 2048 -- диаметр лунного шара под площадкой
Config.MOON_GRAVITY = 0.35 -- доля земной силы тяжести
Config.MOON_WIDTH = 1.8 -- ширина лунного совка (стады)
Config.MOON_BAG = 60 -- вместимость лунного контейнера
Config.MOON_COINS = 3 -- монет за единицу лунной пыли
Config.MOON_TOOL_POS = Config.MOON_C + Vector3.new(34, 0, 46)
Config.MOON_SELL_POS = Config.MOON_C + Vector3.new(0, 0, 44)
Config.MOON_DOME_POS = Config.MOON_C + Vector3.new(0, 0, 78)
Config.MOON_PAD = Config.MOON_C + Vector3.new(-62, 0, 70) -- ракета на Луне
Config.ROCKET_T = 30 -- полёт ракеты
Config.ROCKET_WAIT = 10 -- отсчёт до запуска (пока садятся друзья)
Config.MOON_ZONE_FIRST = #Config.Zones + 1
table.insert(Config.Zones, {
	Name = "Лунное море",
	Moon = true,
	X0 = Config.MOON_C.X - 100,
	Z0 = Config.MOON_C.Z - 110,
	Y0 = Config.MOON_C.Y,
	NX = 10,
	NZ = 6,
	Depth = 0.1,
	Floor = Enum.Material.Slate,
	FloorColor = Color3.fromRGB(105, 105, 112),
	Sign = Config.MOON_C + Vector3.new(-108, 0, 18),
})
Config.MOON_SQUARES = 60

-- Уровень пола зоны (на Луне — высота Луны)
function Config.zoneY(zone: any): number
	return Config.FLOOR + (zone.Y0 or 0)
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
	{ Id = 1, Name = "Снежный трактор", Icon = "🚜", Price = 5000, Width = 8, Speed = 12, Capacity = 4000, Color = Color3.fromRGB(240, 130, 30), Accent = Color3.fromRGB(255, 210, 60) },
	{ Id = 2, Name = "Снегоход Йети", Icon = "🛷", Price = 15000, Width = 12, Speed = 17.5, Capacity = 8000, Color = Color3.fromRGB(235, 242, 255), Accent = Color3.fromRGB(90, 160, 230) },
	{ Id = 3, Name = "Ледяной вездеход", Icon = "🧊", Price = 35000, Width = 16, Speed = 20, Capacity = 13000, Color = Color3.fromRGB(120, 210, 255), Accent = Color3.fromRGB(230, 250, 255) },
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
	{ Key = "PassSleigh", Name = "Сани Деда Мороза", Icon = "🛷", Price = 199, Id = 2115012621, Desc = "Свои летающие сани: летай над долиной и бери с собой до 3 друзей. Навсегда." },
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

-- Лунный совок в руках?
-- Лунные инструменты: чем дороже, тем лучше (покупаются на лунной базе)
Config.MoonScoops = {
	{ Name = "Лунный совок", Width = 1.8, Price = 0 },
	{ Name = "Пылевая щётка", Width = 2.6, Price = 800 },
	{ Name = "Звёздная щётка", Width = 3.6, Price = 3000 },
	{ Name = "Кометная метла", Width = 5, Price = 8000 },
	{ Name = "Галактический пылесос", Width = 7, Price = 20000 },
}
Config.MoonBags = {
	{ Name = "Лунный контейнер", Cap = 60, Price = 0 },
	{ Name = "Большой контейнер", Cap = 120, Price = 600 },
	{ Name = "Звёздный бак", Cap = 250, Price = 2500 },
	{ Name = "Кометный бак", Cap = 500, Price = 7000 },
	{ Name = "Галактический бак", Cap = 1000, Price = 16000 },
}

function Config.moonScoop(player: Instance): any
	return Config.MoonScoops[attr(player, "MoonScoopLv", 1)] or Config.MoonScoops[1]
end

function Config.moonBag(player: Instance): any
	return Config.MoonBags[attr(player, "MoonBagLv", 1)] or Config.MoonBags[1]
end

function Config.moonTool(player: Instance): boolean
	local character = (player :: any).Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("MoonScoop") ~= nil
end

-- Куда складывается снег: бункер машины, лунный контейнер или сумка.
function Config.loadAttr(player: Instance): string
	if Config.driving(player) then
		return "VSnow"
	end
	return Config.moonTool(player) and "MoonDust" or "Snowballs"
end

function Config.loadCapacity(player: Instance): number
	local v = Config.driving(player)
	if v then
		return v.Capacity
	end
	return Config.moonTool(player) and Config.moonBag(player).Cap or Config.bagCapacity(player)
end

function Config.load(player: Instance): number
	return attr(player, Config.loadAttr(player), 0)
end

-- Убирает ли игрок снег прямо сейчас (лопата в руках или едет на машине; в полёте — нет).
function Config.canPlow(player: Player): boolean
	if player:GetAttribute("Flying") then
		return false
	end
	if Config.driving(player) then
		return true
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and (tool:GetAttribute("Shovel") ~= nil or tool:GetAttribute("MoonScoop") ~= nil)
end

-- Ширина полосы очистки в стадах.
function Config.plowWidth(player: Instance): number
	local v = Config.driving(player)
	if v then
		return v.Width
	end
	if Config.moonTool(player) then
		return Config.moonScoop(player).Width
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

-- ---------------- Финальная миссия (после уборки всего снега) ----------------
-- Фазы (атрибут workspace "Story"): gohome → crash → wreck → (tragic | broken → parts → ready →
-- flyout → lair → mixed → flyback → heal → finale). "StoryT" — время сервера начала фазы.
Config.HOUSE_POS = Vector3.new(0, 0, -18) -- шале на базе
Config.HOUSE_R = 24 -- подошёл к дому ближе — начинается сцена
Config.CRASH_POS = Vector3.new(4, 0, 64) -- куда падают сани (двор шале)
Config.CRASH_YAW = math.rad(35)
Config.PARK_POS = Config.CRASH_POS + Vector3.new(-20, 0, 2) -- где встают починенные сани по возвращении
Config.SANTA_BODY = Config.CRASH_POS + Vector3.new(9, 0, 3) -- где лежит Дед Мороз
Config.SLEIGH_LIFT = 2.2 -- корень модели саней над землёй
Config.CRASH_SHAKE = 3.5 -- сани качаются
Config.CRASH_FALL = 9 -- после взрыва плавно спускаются
Config.BROKEN_T = 6 -- попытка взлететь на сломанных санях
Config.FLIGHT_T = 24 -- полёт в логово и обратно
Config.FINALE_T = 14 -- Дед Мороз взлетает, огни и салют
Config.TRAGIC_T = 30 -- грустная концовка

-- Логово Деда Мороза: гора втрое выше остальных, за железной дорогой на севере
Config.LAIR_C = Vector3.new(0, 0, 1900)
Config.LAIR_H = 224 -- высота горы
Config.ROCKET_LAIR = Config.LAIR_C + Vector3.new(24, Config.LAIR_H, 48) -- капсула с ракетой в логове
Config.LAIR_R0 = 380 -- радиус у подножия
Config.LAIR_R1 = 70 -- радиус плоской вершины
Config.LAIR_WALL = 640 -- невидимая стена вокруг логова
Config.LAIR_LAND = Config.LAIR_C + Vector3.new(0, Config.LAIR_H, 40) -- где садятся сани
function Config.lairRadius(y: number): number
	return Config.LAIR_R0 - (Config.LAIR_R0 - Config.LAIR_R1) * math.clamp(y / Config.LAIR_H, 0, 1)
end

-- Полёт в логово на санях (открывается после прохождения финальной миссии): сани на базе и в логове
Config.TRIP_POS = Vector3.new(52, 0, -22)
Config.TRIP_LAIR = Config.LAIR_C + Vector3.new(-28, Config.LAIR_H, 44)

-- Развлечения возле базы (после прохождения финальной миссии их ставит хозяин ячейки)
Config.ATTR_R = 190 -- насколько далеко от центра базы можно ставить
Config.ATTR_MAX = 30
Config.Attractions = {
	{ Key = "carousel", Name = "Карусель", Icon = "🎠" },
	{ Key = "ferris", Name = "Колесо обозрения", Icon = "🎡" },
	{ Key = "trampoline", Name = "Батут", Icon = "🤸" },
	{ Key = "slide", Name = "Ледяная горка", Icon = "🛝" },
	{ Key = "rink", Name = "Каток", Icon = "⛸" },
	{ Key = "fort", Name = "Снежная крепость", Icon = "🏰" },
	{ Key = "swings", Name = "Качели", Icon = "🪢" },
	{ Key = "fireworks", Name = "Салютная установка", Icon = "🎆" },
	{ Key = "tree", Name = "Ёлка с огнями", Icon = "🎄" },
	{ Key = "snowmen", Name = "Семья снеговиков", Icon = "☃" },
	{ Key = "cocoa", Name = "Ларёк с какао", Icon = "☕" },
}

-- Детали для саней (места выбирает сервер по подсказкам)
Config.StoryParts = {
	{ Name = "Золотой полоз", Icon = "🔩", Hint = "упал за горами на севере, у железной дороги" },
	{ Name = "Звёздный кристалл", Icon = "💎", Hint = "сверкает у золотой ёлки на востоке" },
	{ Name = "Волшебный колокольчик", Icon = "🔔", Hint = "звенит на юге, у подножия гор" },
}
-- Зелья в домиках на склоне горы-логова: угол (градусы) и высота домика
Config.Potions = {
	{ Name = "Огненное зелье", Color = Color3.fromRGB(255, 70, 50), Angle = 300, Y = 60 },
	{ Name = "Ледяное зелье", Color = Color3.fromRGB(80, 170, 255), Angle = 60, Y = 116 },
	{ Name = "Еловое зелье", Color = Color3.fromRGB(70, 220, 100), Angle = 180, Y = 164 },
}

return Config
