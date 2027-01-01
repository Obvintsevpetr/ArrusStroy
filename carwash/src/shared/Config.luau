-- Все числа и каталоги игры «My Car Wash Tycoon» в одном месте.
-- Координаты участка — локальные: X поперёк, Z вглубь участка от дороги (Z = 0 — край тротуара).
local Config = {}

Config.VERSION = 1

-- ---------------- мир ----------------
Config.PLOTS = 8
Config.PLOT_SPACING = 190
Config.PLOT_W = 160 -- ширина участка (X от -80 до 80)
Config.PLOT_D = 84 -- глубина участка (Z от 0 до 84)
Config.ROAD_HALF = 16 -- полдороги
Config.SIDEWALK = 6
Config.GROUND_Y = 0

-- Где стоит участок i: CFrame его начала (середина края у дороги), +Z смотрит вглубь
function Config.plotCF(i: number): CFrame
	local street = i <= 4 and 1 or 2
	return CFrame.new(0, 0, Config.STREET_Z[street]) * Config.unitCF((i - 1) % 4 + 1)
end

-- Квадратный остров: две улицы, на каждой 4 участка (по 2 с каждой стороны)
Config.MAP_HALF = 380
Config.STREET_Z = { -145, 145 }
function Config.unitCF(k: number): CFrame
	local z = Config.ROAD_HALF + Config.SIDEWALK
	if k <= 2 then
		return CFrame.new((k - 1.5) * Config.PLOT_SPACING, Config.GROUND_Y, z)
	end
	return CFrame.new(-(k - 3.5) * Config.PLOT_SPACING, Config.GROUND_Y, -z) * CFrame.Angles(0, math.pi, 0)
end

-- откуда и докуда машины едут по дороге (X в координатах участка): прячутся в туннелях на краю острова
function Config.laneRange(i: number): (number, number)
	local cf = Config.plotCF(i)
	local a = cf:PointToObjectSpace(Vector3.new(Config.MAP_HALF + 18, 0, cf.Z)).X
	local b = cf:PointToObjectSpace(Vector3.new(-Config.MAP_HALF - 18, 0, cf.Z)).X
	return math.min(a, b), math.max(a, b)
end

-- Свободно ли место на тротуаре (не на въезде/выезде участка): x — вдоль улицы, side — сторона улицы
function Config.sidewalkFree(x: number, side: number, r: number): boolean
	for i = 1, 4 do
		local cf = Config.unitCF(i)
		if (cf.Z > 0) == (side > 0) then
			for _, lx in ipairs({ Config.ENTRY_X, Config.EXIT_X }) do
				local wx = (cf * CFrame.new(lx, 0, 0)).X
				if math.abs(wx - x) < r + 6 then
					return false
				end
			end
		end
	end
	return true
end

-- ---------------- разметка участка ----------------
Config.LANE_Z = -(Config.SIDEWALK + Config.ROAD_HALF / 2) -- полоса дороги у участка (машины едут по +X)
-- Слева въезд и выезд, дальше гараж со стойкой, за ним боксы: здание растёт вправо.
Config.EXIT_X = -72 -- выезд на дорогу
Config.ENTRY_X = -58 -- въезд и очередь
Config.QUEUE = { Vector3.new(-58, 0, 19), Vector3.new(-58, 0, 1) }
Config.FRONT_Z = 30 -- полоса перед боксами
Config.BAY_Z0, Config.BAY_Z1 = 38, 64 -- боксы по глубине
Config.BAY_STOP_Z = 51 -- где стоит машина в боксе
Config.BACK_Z = 73 -- полоса за боксами
Config.BAY_W = 18
Config.BAYS = 6
function Config.bayX(k: number): number
	return -21 + (k - 1) * Config.BAY_W
end
-- правый край здания, когда куплено bays боксов: дальше земля ещё не твоя
function Config.rightX(bays: number): number
	return Config.bayX(math.max(1, bays)) + Config.BAY_W / 2
end
Config.CAR_HALF_W = 4.6 -- полуширина полосы, где ездит машина

-- гараж со стойкой (локальный прямоугольник {x0, z0, x1, z1}); перед ним крыльцо и доставка
Config.LOBBY = { -48, 46, -30, 64 }
Config.LOBBY_DOOR = -35 -- середина ворот гаража по X
Config.INNER_DOOR_Z = 52 -- дверь из гаража в бокс 1
Config.REGISTER = Vector3.new(-40, 0, 57) -- касса на стойке (клиент стоит перед ней со стороны -Z)
Config.PAY_SPOT = Vector3.new(-40, 0, 53.4)
Config.WAIT_SPOT = Vector3.new(-39, 0, 49.5) -- зона ожидания клиентов
Config.DELIVERY = Vector3.new(-43.4, 0, 40.8) -- сюда привозят коробки: у самого входа
Config.SPAWN = Vector3.new(-35, 0, 49) -- где появляется хозяин: в гараже, лицом к стойке

-- зоны, где нельзя ставить предметы (полосы машин, стены и стойка гаража)
function Config.driveZones(bays: number): { { number } }
	local hw = Config.CAR_HALF_W
	local last = Config.bayX(math.max(1, bays)) + hw
	local L = Config.LOBBY
	local z = {
		{ Config.ENTRY_X - 5.5, -1, Config.ENTRY_X + 5.5, Config.BACK_Z + 4.5 }, -- въезд, очередь и объезд
		{ Config.EXIT_X - 5.5, -1, Config.EXIT_X + 5.5, Config.BACK_Z + 4.5 }, -- выезд
		{ Config.ENTRY_X - 5.5, Config.FRONT_Z - 4.5, last, Config.FRONT_Z + 4.5 }, -- перед боксами
		{ Config.EXIT_X - 5.5, Config.BACK_Z - 4.5, last, Config.BACK_Z + 4.5 }, -- за боксами
		{ L[1] - 0.6, L[2] - 0.6, L[1] + 0.8, L[4] + 0.6 }, -- стены гаража
		{ L[1], L[4] - 0.8, L[3], L[4] + 0.6 },
		{ L[1], L[2] - 0.6, Config.LOBBY_DOOR - 4, L[2] + 0.8 },
		{ Config.LOBBY_DOOR - 4, L[2] - 3, L[3], L[2] + 3 }, -- ворота гаража
		{ L[1], 55.5, -34, 58.6 }, -- стойка
		{ L[3] - 3, Config.INNER_DOOR_Z - 2.2, L[3] + 3, Config.INNER_DOOR_Z + 2.2 }, -- дверь в бокс
	}
	for k = 1, math.max(1, bays) do
		local x = Config.bayX(k)
		table.insert(z, { x - hw, Config.FRONT_Z, x + hw, Config.BACK_Z })
	end
	return z
end

-- ---------------- деньги ----------------
Config.START_MONEY = 300
Config.START_WATER = 30
Config.START_SHAMPOO = 30
Config.START_WAX = 10

-- Расширение: боксы покупаются по порядку
Config.BAY_PRICES = { 0, 900, 2500, 6000, 14000, 30000 }

-- Стены между боксами
Config.Walls = {
	{ Id = "wall", Name = "Стена", Price = 60, Rating = 0.02 },
	{ Id = "glass", Name = "Стеклянная стена", Price = 160, Rating = 0.05 },
	{ Id = "door", Name = "Стена с дверью", Price = 120, Rating = 0.04 },
}

-- Услуги и цены (игрок меняет цену сам; Normal — разумная цена)
Config.Services = {
	wash = { Name = "Мойка", Normal = 20, Min = 5, Max = 120 },
	wax = { Name = "Воск", Normal = 15, Min = 5, Max = 90 },
}

-- ---------------- каталог предметов ----------------
-- Cat: equip — оборудование бокса, decor — декор и удобства, supply — запасы, staff — стенды персонала, climate — кондиционеры
-- Bay = true — предмет работает, только если стоит в боксе. Size — занимаемое место (X, Z).
Config.Items = {
	water = { Cat = "equip", Name = "Аппарат высокого давления", Desc = "Нужен для мойки водой. Ставится в бокс.", Price = 120, Size = Vector2.new(3, 3), Bay = true, Level = 1 },
	foam = { Cat = "equip", Name = "Пеногенератор", Desc = "Делает густую пену. Ставится в бокс.", Price = 90, Size = Vector2.new(3, 3), Bay = true, Level = 1 },
	rags = { Cat = "equip", Name = "Стойка с тряпками и щётками", Desc = "Щётки и микрофибра для чистки и сушки.", Price = 40, Size = Vector2.new(3, 2), Bay = true, Level = 1 },
	wax = { Cat = "equip", Name = "Станция воска", Desc = "Открывает услугу «Воск» в этом боксе.", Price = 450, Size = Vector2.new(3, 3), Bay = true, Level = 3 },

	bench = { Cat = "decor", Name = "Лавочка", Desc = "Клиентам удобно ждать. +рейтинг", Price = 60, Size = Vector2.new(6, 2.5), Rating = 0.06, Level = 1 },
	plant = { Cat = "decor", Name = "Цветок в горшке", Desc = "Немного уюта. +рейтинг", Price = 25, Size = Vector2.new(2, 2), Rating = 0.02, Level = 1 },
	palm = { Cat = "decor", Name = "Пальма в кадке", Desc = "Летнее настроение. +рейтинг", Price = 70, Size = Vector2.new(3, 3), Rating = 0.04, Level = 2 },
	bin = { Cat = "decor", Name = "Урна", Desc = "Меньше мусора на территории.", Price = 35, Size = Vector2.new(2, 2), Rating = 0.02, Litter = 0.25, Level = 1 },
	lamp = { Cat = "decor", Name = "Фонарь", Desc = "Красиво ночью. +рейтинг", Price = 45, Size = Vector2.new(2, 2), Rating = 0.02, Level = 2 },
	coffee = { Cat = "decor", Name = "Кофейный автомат", Desc = "Клиенты ждут дольше и довольнее. +рейтинг", Price = 280, Size = Vector2.new(3, 2.5), Rating = 0.1, Patience = 0.15, Level = 3 },
	vending = { Cat = "decor", Name = "Автомат с напитками", Desc = "Приносит немного денег сам. +рейтинг", Price = 380, Size = Vector2.new(3, 2.5), Rating = 0.08, Income = 2, Level = 4 },
	neon = { Cat = "decor", Name = "Неоновая вывеска", Desc = "Яркая вывеска — больше клиентов. +рейтинг", Price = 200, Size = Vector2.new(6, 1.5), Rating = 0.08, Level = 4 },
	fountain = { Cat = "decor", Name = "Фонтан", Desc = "Главное украшение мойки. +рейтинг", Price = 1500, Size = Vector2.new(8, 8), Rating = 0.25, Level = 6 },

	water_box = { Cat = "supply", Name = "Вода ×40", Desc = "40 моек водой.", Price = 30, Supply = "Water", Amount = 40, Level = 1 },
	shampoo_box = { Cat = "supply", Name = "Шампунь ×40", Desc = "40 моек с пеной.", Price = 45, Supply = "Shampoo", Amount = 40, Level = 1 },
	wax_box = { Cat = "supply", Name = "Воск ×20", Desc = "20 покрытий воском.", Price = 60, Supply = "Wax", Amount = 20, Level = 3 },

	ac_small = { Cat = "climate", Name = "Кондиционер «Бриз»", Desc = "Охлаждает или греет участок радиусом 14.", Price = 350, Size = Vector2.new(2.5, 2), Radius = 14, Power = 8, Level = 2 },
	ac_big = { Cat = "climate", Name = "Кондиционер «Айсберг»", Desc = "Мощнее: радиус 22, сильнее меняет температуру.", Price = 1200, Size = Vector2.new(3.2, 2), Radius = 22, Power = 13, Level = 5 },
	ac_pro = { Cat = "climate", Name = "Климат-станция «Арктика»", Desc = "Радиус 32, держит любую погоду.", Price = 4000, Size = Vector2.new(4, 2), Radius = 32, Power = 20, Level = 8 },

	manager_desk = { Cat = "staff", Name = "Стенд менеджера", Desc = "Нужен, чтобы нанять менеджера.", Price = 500, Size = Vector2.new(4, 3), Level = 4 },
}

-- Порядок показа в магазине
Config.ItemOrder = {
	"water", "foam", "rags", "wax",
	"bench", "plant", "bin", "palm", "lamp", "coffee", "vending", "neon", "fountain",
	"water_box", "shampoo_box", "wax_box",
	"ac_small", "ac_big", "ac_pro",
	"manager_desk",
}

-- ---------------- инструменты (уровни) ----------------
Config.Tools = {
	{ Name = "Шланг", Price = 0, Speed = 1, Radius = 1.6 },
	{ Name = "Мойка высокого давления", Price = 700, Speed = 1.5, Radius = 2.2 },
	{ Name = "Профи-аппарат", Price = 3500, Speed = 2.2, Radius = 3 },
	{ Name = "Турбо-аппарат «Блеск»", Price = 12000, Speed = 3.2, Radius = 3.8 },
}

-- Этапы мойки: Reach — дальность инструмента, Time — секунд на пятно на 1-м уровне инструмента
Config.Stages = {
	{ Id = "rinse", Name = "Вода", Hint = "Смой грязь водой", Tool = "hose", Reach = 18, Time = 0.55 },
	{ Id = "foam", Name = "Пена", Hint = "Покрой всю машину пеной", Tool = "foam", Reach = 18, Time = 0.45 },
	{ Id = "brush", Name = "Щётка", Hint = "Разотри пену щёткой, подойди поближе", Tool = "brush", Reach = 9, Time = 0.6 },
	{ Id = "rinse2", Name = "Смыть", Hint = "Смой пену водой", Tool = "hose", Reach = 18, Time = 0.4 },
	{ Id = "dry", Name = "Вытереть", Hint = "Вытри капли тряпкой, подойди поближе", Tool = "rag", Reach = 9, Time = 0.45 },
	{ Id = "wax", Name = "Воск", Hint = "Нанеси воск для блеска", Tool = "wax", Reach = 9, Time = 0.5, Wax = true },
}

-- ---------------- машины клиентов ----------------
-- Stars — с какого рейтинга приезжают. Mult — во сколько раз больше платят (чаевые).
Config.CarClasses = {
	{ Id = "hatch", Name = "Малолитражка", Stars = 0, Mult = 1, Spots = 8, Patience = 75 },
	{ Id = "sedan", Name = "Седан", Stars = 2, Mult = 1.3, Spots = 10, Patience = 70 },
	{ Id = "suv", Name = "Джип", Stars = 3, Mult = 1.7, Spots = 12, Patience = 65 },
	{ Id = "sport", Name = "Спорткар", Stars = 3.8, Mult = 2.4, Spots = 10, Patience = 55 },
	{ Id = "limo", Name = "Лимузин", Stars = 4.5, Mult = 3.5, Spots = 16, Patience = 60 },
}

Config.CAR_SPEED = 26 -- скорость по участку
Config.ROAD_SPEED = 46
Config.RUNAWAY_SPEED = 38
Config.RUNAWAY_CHANCE = 0.1
Config.WAX_CHANCE = 0.45 -- доля клиентов, которые просят воск (если есть станция)
Config.QUEUE_MAX = #Config.QUEUE
-- как часто приезжают клиенты (секунд между машинами при одном боксе без работников)
Config.CLIENT_DAY = 150
Config.CLIENT_NIGHT = 180
Config.CLIENT_PER_BAY = 0.8 -- +80% клиентов за каждый следующий готовый бокс
Config.CLIENT_PER_STAFF = 0.15 -- +15% за каждого работника

-- ---------------- время ----------------
Config.DAY_LENGTH = 12 * 60 -- игровые сутки в секундах
Config.DAY_START_HOUR = 8

-- ---------------- уровни игрока ----------------
function Config.xpForLevel(lv: number): number
	return math.floor(60 * lv ^ 1.6)
end
Config.XP_WASH = 12
Config.XP_PAY = 4

-- ---------------- персонал ----------------
Config.Staff = {
	washer = { Name = "Мойщик", Desc = "Моет машины в своём боксе.", Hire = 250, Salary = 35, Level = 3, Max = 6 },
	cashier = { Name = "Кассир", Desc = "Принимает оплату на кассе.", Hire = 180, Salary = 25, Level = 2, Max = 1 },
	cleaner = { Name = "Уборщик", Desc = "Убирает лужи и мусор.", Hire = 160, Salary = 20, Level = 2, Max = 2 },
	guard = { Name = "Охранник", Desc = "Ловит всех, кто хочет уехать без оплаты.", Hire = 350, Salary = 40, Level = 3, Max = 1 },
	manager = { Name = "Менеджер", Desc = "Сам заказывает воду, шампунь и воск на твои деньги. Нужен стенд менеджера.", Hire = 450, Salary = 50, Level = 4, Max = 1, Needs = "manager_desk" },
}
Config.StaffOrder = { "cashier", "cleaner", "washer", "guard", "manager" }

-- Реклама
Config.Ads = {
	{ Name = "Листовки", Price = 80, Minutes = 3, Boost = 1.3 },
	{ Name = "Баннер у дороги", Price = 250, Minutes = 5, Boost = 1.6 },
	{ Name = "Реклама по радио", Price = 700, Minutes = 8, Boost = 2 },
}

-- Сохранение офлайн
Config.OFFLINE_MAX_H = 8
Config.OFFLINE_RATE = 0.25 -- доля обычного дохода в час без игрока

-- ---------------- погода и температура ----------------
Config.TEMP_MIN_OK = 18 -- клиентам комфортно от 18 до 28 °C
Config.TEMP_MAX_OK = 28
Config.AC_MIN, Config.AC_MAX = 14, 30 -- на что можно настроить кондиционер

-- ---------------- автомойка-портал ----------------
Config.AUTOWASH_PRICE = 25000
Config.AUTOWASH_LEVEL = 8
Config.AUTOWASH_STEP = 0.45 -- секунд на пятно

-- шагов обучения (после них открываются квесты)
Config.TUT_STEPS = 8

return Config
