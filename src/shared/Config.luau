-- ============================================================
--  ВСЕ НАСТРОЙКИ ИГРЫ — В ЭТОМ ФАЙЛЕ.
--  Меняешь числа здесь — меняется баланс во всей игре.
-- ============================================================
local Config = {}

-- ID мест. Заполни после публикации (см. README.md, шаг 5).
Config.LOBBY_PLACE_ID = 0
Config.GAME_PLACE_ID = 0

-- Музыка. Вставь ID новогоднего трека из Creator Store,
-- например "rbxassetid://1234567890".
-- Если оставить пусто (или трек не загрузится) — играет встроенная
-- мелодия «Jingle Bells» на колокольчиках.
Config.MUSIC_ID = ""
Config.MUSIC_VOLUME = 0.5

-- ---------------- Лобби ----------------
Config.PAD_COUNT = 4 -- сколько ячеек в лобби
Config.MAX_PARTY = 4 -- максимум игроков в одной приватной игре
Config.PAD_RADIUS = 6.5 -- радиус ячейки (в стадах)
Config.COUNTDOWN_FULL = 5 -- отсчёт, когда ячейка заполнилась
Config.COUNTDOWN_FORCE = 3 -- отсчёт после кнопки «Начать сейчас»

-- ---------------- Снег ----------------
Config.STUDS_PER_METER = 2 -- 1 игровой метр снега = 2 стада высоты
Config.TILE = 4 -- размер одной клетки снега (стады)
Config.SNOWBALLS_PER_METER = 10 -- за каждый метр убранного снега +10 снежков
Config.COINS_PER_SNOWBALL = 1 -- цена одного снежка при продаже
Config.DIG_COOLDOWN = 0.3 -- секунд между взмахами лопатой
Config.DIG_RANGE = 24 -- как далеко можно копать (стады)
Config.RETURN_TO_LOBBY_AFTER = 40 -- через сколько секунд после победы вернуть в лобби

-- ---------------- Лопаты ----------------
-- Depth  — сколько метров снега снимает за один взмах
-- Radius — 0 = одна клетка, 1 = квадрат 3x3, 2 = квадрат 5x5
Config.Shovels = {
	{ Id = 1, Name = "Деревянная лопата", Depth = 0.3, Radius = 0, Price = 0,
		Color = Color3.fromRGB(160, 110, 65), Material = Enum.Material.Wood },
	{ Id = 2, Name = "Стальная лопата", Depth = 0.5, Radius = 0, Price = 100,
		Color = Color3.fromRGB(170, 175, 185), Material = Enum.Material.Metal },
	{ Id = 3, Name = "Широкая лопата", Depth = 0.5, Radius = 1, Price = 400,
		Color = Color3.fromRGB(70, 130, 220), Material = Enum.Material.SmoothPlastic },
	{ Id = 4, Name = "Ручной снегоуборщик", Depth = 0.8, Radius = 1, Price = 1200,
		Color = Color3.fromRGB(230, 90, 40), Material = Enum.Material.Metal },
	{ Id = 5, Name = "Снегомёт", Depth = 1.2, Radius = 2, Price = 3000,
		Color = Color3.fromRGB(40, 200, 120), Material = Enum.Material.Metal },
	{ Id = 6, Name = "Лопата Деда Мороза", Depth = 2.0, Radius = 2, Price = 7000,
		Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Neon },
}

-- ---------------- Сумки ----------------
Config.Bags = {
	{ Id = 1, Name = "Холщовая сумка", Capacity = 50, Price = 0 },
	{ Id = 2, Name = "Рюкзак", Capacity = 120, Price = 75 },
	{ Id = 3, Name = "Большой рюкзак", Capacity = 300, Price = 300 },
	{ Id = 4, Name = "Сани", Capacity = 700, Price = 1000 },
	{ Id = 5, Name = "Снежный контейнер", Capacity = 1600, Price = 2500 },
	{ Id = 6, Name = "Мешок Деда Мороза", Capacity = 4000, Price = 6000 },
}

-- ---------------- Зоны со снегом ----------------
-- Center — центр зоны, Tiles — {клеток по X, клеток по Z}, Depth — средняя глубина (м)
-- Hole — радиус круга без снега в центре (там стоит большая ёлка)
Config.Zones = {
	{ Name = "Двор шале", Center = Vector3.new(0, 0, 62), Tiles = { 16, 10 }, Depth = 0.9,
		Floor = Enum.Material.Cobblestone, FloorColor = Color3.fromRGB(125, 115, 110) },
	{ Name = "Дорога для гостей", Center = Vector3.new(0, 0, 144), Tiles = { 10, 20 }, Depth = 1.4,
		Floor = Enum.Material.Asphalt, FloorColor = Color3.fromRGB(70, 70, 78) },
	{ Name = "Площадь с ёлкой", Center = Vector3.new(-104, 0, 62), Tiles = { 18, 18 }, Depth = 1.8,
		Floor = Enum.Material.Pavement, FloorColor = Color3.fromRGB(150, 135, 120), Hole = 11 },
	{ Name = "Каток", Center = Vector3.new(104, 0, 62), Tiles = { 16, 16 }, Depth = 2.2,
		Floor = Enum.Material.Ice, FloorColor = Color3.fromRGB(170, 215, 245) },
	{ Name = "Парковка для автобуса", Center = Vector3.new(0, 0, 232), Tiles = { 20, 12 }, Depth = 2.6,
		Floor = Enum.Material.Asphalt, FloorColor = Color3.fromRGB(60, 60, 68) },
}

return Config
