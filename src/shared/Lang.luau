-- Языки: игра написана по-русски, а игрокам с другим языком Roblox тексты
-- автоматически подменяются на английские (интерфейс, вывески, подсказки, сообщения).
-- Ключи — русские строки как в коде; %d / %s / %.1f / %02d — подстановки (порядок тот же).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Lang = {}

local EN: { [string]: string } = {
	-- ---------- гномы и полёт в логово ----------
	["Ха-ха! Как же хорошо, что мы подорвали Деда Мороза — Нового года не будет!"] = "Ha-ha! How great that we blew up Santa — there will be no New Year!",
	["Хи-хи-хи! Наша ракета попала прямо в сани!"] = "Hee-hee-hee! Our rocket hit the sleigh dead on!",
	["Ха-ха-ха! Все подарки теперь наши!"] = "Ha-ha-ha! All the presents are ours now!",
	["Хе-хе! Никто не найдёт зелья!"] = "Heh-heh! Nobody will find the potions!",
	["Хо-хо… то есть ХА-ХА-ХА! 😈"] = "Ho-ho… I mean HA-HA-HA! 😈",
	["Эх… Деда Мороза всё-таки спасли 😠"] = "Ugh… they saved Santa after all 😠",
	["Мы ещё вернёмся! 😤"] = "We'll be back! 😤",
	["Ну вот, праздник состоится… 😒"] = "Great, now the holiday is on… 😒",
	["🚀 Ракета гномов"] = "🚀 The Gnomes' Rocket",
	["🛷 ДОМОЙ, НА КУРОРТ"] = "🛷 HOME TO THE RESORT",
	["Лететь на курорт"] = "Fly to the resort",
	["🏔 ПОЛЁТ В ЛОГОВО ДЕДА МОРОЗА"] = "🏔 FLIGHT TO SANTA'S LAIR",
	["🔒 Пока недоступно"] = "🔒 Not available yet",
	["Слетать в логово"] = "Fly to the lair",
	["✅ Бесплатно"] = "✅ Free",
	["✅ Доступно! Нажми, чтобы полететь"] = "✅ Available! Press to fly",
	["🔒 Пока недоступно — пройди финальную миссию"] = "🔒 Not available yet — finish the final mission",
	["🔒 Пока недоступно — сначала пройди финальную миссию и спаси Деда Мороза"] = "🔒 Not available yet — first finish the final mission and save Santa",
	["Подойди к саням"] = "Walk up to the sleigh",
	["🛷 Летим в логово Деда Мороза!"] = "🛷 Flying to Santa's lair!",
	["🛷 Летим домой, на курорт!"] = "🛷 Flying home to the resort!",
	["Курорт твой: гуляй, летай и исследуй! Полёт в логово открыт 🏔"] = "The resort is yours: walk, fly and explore! The flight to the lair is open 🏔",
	["Гулять дальше ▶"] = "Keep exploring ▶",

	-- ---------- компас ----------
	["С"] = "N",
	["СВ"] = "NE",
	["В"] = "E",
	["ЮВ"] = "SE",
	["Ю"] = "S",
	["ЮЗ"] = "SW",
	["З"] = "W",
	["СЗ"] = "NW",
	["≈ %d м"] = "≈ %d m",

	-- ---------- финальная миссия ----------
	["Золотой полоз"] = "Golden Runner",
	["Звёздный кристалл"] = "Star Crystal",
	["Волшебный колокольчик"] = "Magic Bell",
	["упал за горами на севере, у железной дороги"] = "fell beyond the mountains to the north, by the railway",
	["сверкает у золотой ёлки на востоке"] = "sparkles by the golden tree in the east",
	["звенит на юге, у подножия гор"] = "rings in the south, at the foot of the mountains",
	["Огненное зелье"] = "Fire Potion",
	["Ледяное зелье"] = "Ice Potion",
	["Еловое зелье"] = "Pine Potion",
	["🧝 Домик эльфа"] = "🧝 Elf House",
	["🎅 Дом Деда Мороза"] = "🎅 Santa's House",
	["🚀 Ракета Деда Мороза"] = "🚀 Santa's Rocket",
	["⚗ Лаборатория"] = "⚗ Laboratory",
	["Вылечить Деда Мороза"] = "Heal Santa",
	["Волшебное зелье 🧪"] = "Magic Potion 🧪",
	["Сделать выбор"] = "Make a choice",
	["Разбитые сани"] = "Broken sleigh",
	["Взлететь"] = "Take off",
	["Лететь к Деду Морозу"] = "Fly to Santa",
	["Подобрать"] = "Pick up",
	["🔧 %s нашёл: %s (%d/3)"] = "🔧 %s found: %s (%d/3)",
	["🧪 %s нашёл: %s (%d/3)"] = "🧪 %s found: %s (%d/3)",
	["🛷 Все детали на месте! Беги к саням и взлетай!"] = "🛷 All parts found! Run to the sleigh and take off!",
	["🏠 Весь снег убран! Иди к дому — шале на базе"] = "🏠 All the snow is cleared! Go to the house — the chalet at the base",
	["🔧 Сани не взлетают! Найди 3 детали — подсказки вверху экрана"] = "🔧 The sleigh won't fly! Find 3 parts — hints are at the top of the screen",
	["🏔 Это логово Деда Мороза! Загляни в лабораторию — на столе записка"] = "🏔 This is Santa's lair! Check the laboratory — there's a note on the table",
	["💖 Скорее! Вылечи Деда Мороза волшебным зельем"] = "💖 Hurry! Heal Santa with the magic potion",
	["Взять зелье"] = "Take potion",
	["⚗ Все зелья собраны! Смешай их в котле в лаборатории"] = "⚗ All potions collected! Mix them in the cauldron in the laboratory",
	["Смешать зелья"] = "Mix potions",
	["Котёл"] = "Cauldron",
	["Сначала собери все 3 зелья в домиках на склоне"] = "First collect all 3 potions from the houses on the slope",
	["✨ Волшебное зелье готово! Садись в сани и лети к Деду Морозу"] = "✨ The magic potion is ready! Get in the sleigh and fly to Santa",
	["Сейчас не до полётов — Деду Морозу нужна помощь!"] = "No time for joyrides — Santa needs help!",
	["КОНЕЦ"] = "THE END",
	["В этом году Новый год так и не наступил…\nМожет, в следующий раз ты решишься помочь Деду Морозу?"] = "New Year never came this year…\nMaybe next time you'll dare to help Santa?",
	["Ты спас Деда Мороза — праздник состоялся!"] = "You saved Santa — the holiday is on!",
	["Ты решил остаться дома…"] = "You decided to stay home…",
	["Дед Мороз так и не очнулся."] = "Santa never woke up.",
	["Огни погасли один за другим. Подарки остались лежать в мешке."] = "The lights went out one by one. The presents stayed in the sack.",
	["В этом году праздника не будет…"] = "There will be no holiday this year…",
	["🏠 Весь снег убран!"] = "🏠 All the snow is cleared!",
	["Иди к дому — шале на базе"] = "Go to the house — the chalet at the base",
	["😱 Сани Деда Мороза разбились!"] = "😱 Santa's sleigh has crashed!",
	["Подойди к разбитым саням и сделай выбор"] = "Go to the broken sleigh and make a choice",
	["🔧 Найди детали для саней: %d/3"] = "🔧 Find the sleigh parts: %d/3",
	["🛷 Все детали на месте!"] = "🛷 All parts found!",
	["Садись в сани и взлетай"] = "Get in the sleigh and take off",
	["⚗ Все зелья собраны!"] = "⚗ All potions collected!",
	["Смешай их в котле в лаборатории"] = "Mix them in the cauldron in the laboratory",
	["🏔 Логово Деда Мороза"] = "🏔 Santa's Lair",
	["Загляни в лабораторию — на столе записка"] = "Check the laboratory — there's a note on the table",
	["🧪 Найди зелья: %d/3"] = "🧪 Find the potions: %d/3",
	["Они в домиках эльфов на склоне горы"] = "They're in the elf houses on the mountain slope",
	["🔴 Огненное  •  🔵 Ледяное  •  🟢 Еловое"] = "🔴 Fire  •  🔵 Ice  •  🟢 Pine",
	["✨ Волшебное зелье готово!"] = "✨ The magic potion is ready!",
	["Садись в сани и лети к Деду Морозу"] = "Get in the sleigh and fly to Santa",
	["💖 Спаси Деда Мороза!"] = "💖 Save Santa!",
	["Вылечи его волшебным зельем"] = "Heal him with the magic potion",
	["Дед Мороз без сознания…"] = "Santa is unconscious…",
	["Сани разбиты, Новый год под угрозой. Что ты сделаешь?"] = "The sleigh is broken and New Year is in danger. What will you do?",
	["🏠 Остаться дома\nПраздника в этом году не будет"] = "🏠 Stay home\nThere will be no holiday this year",
	["🛷 Лететь в логово Деда Мороза\nи спасти Новый год!"] = "🛷 Fly to Santa's lair\nand save New Year!",
	["Подойди ближе к саням"] = "Get closer to the sleigh",
	["📜 Записка"] = "📜 Note",
	["Понятно ✔"] = "Got it ✔",
	["😱 Что случилось с Дедом Морозом?!"] = "😱 What happened to Santa?!",
	["🔧 Сани не взлетают… Не хватает деталей!"] = "🔧 The sleigh won't take off… Parts are missing!",
	["✨ Летим в логово Деда Мороза…"] = "✨ Flying to Santa's lair…",
	["✨ Летим спасать Деда Мороза…"] = "✨ Flying to save Santa…",
	["🎅 Дед Мороз спасён! Хо-хо-хо!"] = "🎅 Santa is saved! Ho-ho-ho!",
	["Дорогой друг!\n\nЕсли ты читаешь эту записку — со мной случилась беда, и без волшебного зелья я не проснусь.\n\nВ трёх домиках эльфов на склоне этой горы спрятаны три зелья: 🔴 Огненное, 🔵 Ледяное и 🟢 Еловое. Собери их и смешай в котле здесь, в лаборатории.\n\nПотом садись в мои сани и лети ко мне. Одна капля — и Новый год спасён!\n\nТвой Дед Мороз 🎅"] = "Dear friend!\n\nIf you are reading this note, something bad has happened to me, and I won't wake up without a magic potion.\n\nThree potions are hidden in the three elf houses on the slope of this mountain: 🔴 Fire, 🔵 Ice and 🟢 Pine. Collect them and mix them in the cauldron here in the laboratory.\n\nThen get in my sleigh and fly to me. One drop — and New Year is saved!\n\nYours, Santa 🎅",

	-- ---------- экраны загрузки ----------
	["Голубая рамка показывает, где лопата снимет снег"] = "The blue frame shows where your shovel will clear snow",
	["Убери 90% квадрата — остаток растает сам"] = "Clear 90% of a square — the rest melts by itself",
	["Продавай снежки на синем круге у базы"] = "Sell snowballs on the blue circle at the base",
	["В шале стоит компьютер улучшений — загляни!"] = "There's an upgrade computer in the chalet — check it out!",
	["Шире лопата — быстрее уборка"] = "Wider shovel — faster clearing",
	["Прогресс сохраняется в выбранную ячейку 💾"] = "Progress is saved to your chosen slot 💾",
	["Загружаем…"] = "Loading…",
	["Прогреваем гондолу…"] = "Warming up the gondola…",
	["Насыпаем снег…"] = "Piling up snow…",
	["Зажигаем гирлянды…"] = "Lighting the garlands…",
	["Почти готово…"] = "Almost ready…",
	["Готово! ❄"] = "Ready! ❄",
	["🎄 Новогодний дом"] = "🎄 Holiday House",
	["Возвращаемся в лобби"] = "Returning to the lobby",
	["Добро пожаловать!"] = "Welcome!",
	["Растапливаем камин…"] = "Lighting the fireplace…",
	["Наряжаем ёлку…"] = "Decorating the tree…",
	["Запускаем паровозик…"] = "Starting the toy train…",
	["🏔 Горный курорт"] = "🏔 Mountain Resort",
	["Приватный сервер • 💾 Ячейка сохранения %d"] = "Private server • 💾 Save slot %d",
	["Поднимаемся на гондоле…"] = "Riding up the gondola…",
	["Насыпаем свежий снег…"] = "Piling up fresh snow…",
	["Зажигаем гирлянды на шале…"] = "Lighting the chalet garlands…",
	["Раздаём лопаты…"] = "Handing out shovels…",
	["Бронируем приватный сервер…"] = "Booking a private server…",
	["Собираем команду…"] = "Gathering the team…",
	["Садимся в гондолу…"] = "Boarding the gondola…",
	["Летим в горы…"] = "Flying to the mountains…",
	["💡 %s"] = "💡 %s",
	["👤 %s"] = "👤 %s",

	-- ---------- лопаты и сумки ----------
	["Деревянная лопата"] = "Wooden Shovel",
	["Стальная лопата"] = "Steel Shovel",
	["Широкая лопата"] = "Wide Shovel",
	["Ручной снегоуборщик"] = "Snow Pusher",
	["Снегомёт"] = "Snow Blower",
	["Лопата Деда Мороза"] = "Santa's Shovel",
	["👑 VIP-лопата"] = "👑 VIP Shovel",
	["Холщовая сумка"] = "Canvas Bag",
	["Рюкзак"] = "Backpack",
	["Большой рюкзак"] = "Big Backpack",
	["Сани"] = "Sled",
	["Снежный контейнер"] = "Snow Container",
	["Мешок Деда Мороза"] = "Santa's Sack",
	["Чистит полосу %.1f м"] = "Clears a %.1f m strip",

	-- ---------- улучшения ----------
	["Бонус за квадрат"] = "Square Bonus",
	["Монеты за каждый очищенный квадрат 10×10 м."] = "Coins for every cleared 10×10 m square.",
	["Выплата"] = "Payout",
	["Больше монет за каждый проданный снежок."] = "More coins for every snowball sold.",
	["Сумка"] = "Bag",
	["+25% вместимости любой сумки за уровень."] = "+25% capacity for any bag per level.",
	["Ширина лопаты"] = "Shovel Width",
	["+0.2 м к ширине очистки за уровень."] = "+0.2 m clearing width per level.",
	["Скорость ходьбы"] = "Walk Speed",
	["+10% к скорости ходьбы за уровень."] = "+10% walk speed per level.",
	["+%d 💰 за квадрат"] = "+%d 💰 per square",
	["×%s за снежок"] = "×%s per snowball",
	["+%d%% вместимости"] = "+%d%% capacity",
	["+%.1f м ширины"] = "+%.1f m width",
	["+%d%% скорости"] = "+%d%% speed",
	["🖥 Улучшить снаряжение"] = "🖥 Upgrade Your Gear",
	["приобретено"] = "unlocked",
	["КУПИТЬ"] = "BUY",
	["%s  •  уровень %d / %d"] = "%s  •  level %d / %d",
	["Сейчас: %s  →  %s"] = "Now: %s  →  %s",
	["КУПИТЬ  💰 %s"] = "BUY  💰 %s",
	["Сейчас: %s  •  максимум"] = "Now: %s  •  maxed",
	["МАКС ✔"] = "MAX ✔",

	-- ---------- зоны ----------
	["Двор шале"] = "Chalet Yard",
	["Дорога для гостей"] = "Guest Road",
	["Площадь с ёлкой"] = "Tree Plaza",
	["Каток"] = "Ice Rink",
	["Парковка для автобуса"] = "Bus Parking",
	["%d. %s • %d квадратов"] = "%d. %s • %d squares",
	["Лыжный склон"] = "Ski Slope",
	["Горка для санок"] = "Sledding Hill",
	["Западная аллея"] = "West Alley",
	["Восточная аллея"] = "East Alley",
	["Сад снеговиков"] = "Snowman Garden",
	["Тропа у катка"] = "Rink Trail",
	["Задний двор"] = "Backyard",
	["Дорога к горам"] = "Mountain Road",

	-- ---------- пасхалки ----------
	["Йети"] = "Yeti",
	["Сани Деда Мороза"] = "Santa's Sleigh",
	["Иглу"] = "Igloo",
	["Пингвины"] = "Penguins",
	["Сундук с золотом"] = "Treasure Chest",
	["Снеговик-великан"] = "Giant Snowman",
	["Золотая ёлка"] = "Golden Tree",
	["Ледяной кристалл"] = "Ice Crystal",
	["🎁 Секрет найден: %s! +%s 💰  •  %d / %d"] = "🎁 Secret found: %s! +%s 💰  •  %d / %d",
	["🏆 Все секреты найдены! Бонус +%s 💰"] = "🏆 All secrets found! Bonus +%s 💰",
	["🔍 На горах спрятаны секреты!"] = "🔍 Secrets are hidden on the mountains!",
	["На горах спрятаны 8 секретов — найди все!"] = "8 secrets are hidden on the mountains — find them all!",
	["У железной дороги спрятаны 8 секретов — ищи золотые лучи!"] = "8 secrets are hidden by the railway — look for golden beams!",
	["Купи машину в автосалоне у гаража — она убирает снег широкой полосой!"] = "Buy a vehicle at the garage dealership — it clears a wide strip of snow!",
	["🔍 8 секретов у железной дороги — ищи золотые лучи!"] = "🔍 8 secrets by the railway — look for golden beams!",
	["Снежная долина"] = "Snowy Valley",
	["🎅 ПОЛЁТ С ДЕДОМ МОРОЗОМ"] = "🎅 FLY WITH SANTA",
	["💰 %s монет • один круг над долиной"] = "💰 %s coins • one lap over the valley",
	["Полететь с Дедом Морозом"] = "Fly with Santa",
	["Ты уже в полёте"] = "You are already flying",
	["Подойди к киоску Деда Мороза на базе"] = "Go to Santa's kiosk at the base",
	["🎅 Хо-хо-хо! Летим вокруг долины!"] = "🎅 Ho-ho-ho! Off we fly around the valley!",
	["Свои сани продаются в магазине доната 🛷"] = "Your own sleigh is sold in the donation shop 🛷",
	["Сейчас ты летишь с Дедом Морозом"] = "You are flying with Santa right now",
	["Сначала приземлись"] = "Land first",
	["🛷 Лети туда, куда смотришь  •  Пробел/E — вверх  •  Q/Ctrl — вниз  •  🛷 — приземлиться"] = "🛷 Fly where you look  •  Space/E — up  •  Q/Ctrl — down  •  🛷 — land",
	["🎅 Спасибо, что летал с Дедом Морозом! С Новым годом!"] = "🎅 Thanks for flying with Santa! Happy New Year!",
	["Свои летающие сани: летай над долиной и бери с собой до 3 друзей. Навсегда."] = "Your own flying sleigh: fly over the valley and take up to 3 friends. Forever.",
	["Снежный трактор"] = "Snow Tractor",
	["Снегоход Йети"] = "Yeti Snowmobile",
	["Ледяной вездеход"] = "Ice Crawler",
	["Трактор Йети-великана"] = "Giant Yeti Tractor",
	["🚜 Бункер полон! Вези снег на площадку выгрузки у гаража ⬇"] = "🚜 Hopper full! Drive the snow to the unloading pad by the garage ⬇",
	["Сначала купи машину в автосалоне у гаража"] = "First buy a vehicle at the dealership by the garage",
	["Эта машина уже твоя"] = "You already own this vehicle",
	["Подойди к автосалону у гаража"] = "Go to the dealership by the garage",
	["🚜 АВТОСАЛОН"] = "🚜 DEALERSHIP",
	["Открыть автосалон"] = "Open dealership",
	["Машины для уборки снега"] = "Snow-clearing vehicles",
	["⬇ ВЫГРУЗКА СНЕГА ИЗ МАШИН"] = "⬇ VEHICLE SNOW UNLOADING",
	["🚜 Автосалон"] = "🚜 Dealership",
	["Машина чистит широкую полосу и возит много снега. Выгружай его на оранжевой площадке рядом."] = "A vehicle clears a wide strip and carries lots of snow. Unload it on the orange pad next door.",
	["↔ %s м  •  ⚡ %s м/с  •  ❄ %s"] = "↔ %s m  •  ⚡ %s m/s  •  ❄ %s",
	["Выйти ✔"] = "Exit ✔",
	["Сесть 🚜"] = "Drive 🚜",
	["Выйти [V]"] = "Exit [V]",
	["Сесть [V]"] = "Drive [V]",
	["Выйти"] = "Exit",

	-- ---------- донат ----------
	["×2 монеты"] = "×2 Coins",
	["Вдвое больше монет за каждый снежок. Навсегда."] = "Double coins for every snowball. Forever.",
	["Бездонная сумка"] = "Bottomless Bag",
	["Любая сумка вмещает вдвое больше. Навсегда."] = "Every bag holds twice as much. Forever.",
	["Быстрые ноги"] = "Fast Feet",
	["+30% к скорости ходьбы. Навсегда."] = "+30% walk speed. Forever.",
	["VIP-лопата"] = "VIP Shovel",
	["Золотая лопата шире всех (5.2 м) — сразу. Навсегда."] = "Golden shovel, the widest of all (5.2 m) — right away. Forever.",
	["1 000 монет"] = "1,000 Coins",
	["Монеты сразу в твою ячейку сохранения."] = "Coins go straight to your save slot.",
	["10 000 монет"] = "10,000 Coins",
	["Большая пачка монет в твою ячейку."] = "A big stack of coins for your slot.",
	["15 000 монет"] = "15,000 Coins",
	["Ещё больше монет — на лучшие лопаты."] = "Even more coins — for the best shovels.",
	["20 000 монет"] = "20,000 Coins",
	["Самая выгодная пачка монет."] = "The best-value coin pack.",
	["Авто-продажа"] = "Auto-Sell",
	["10 минут снежки продаются сами, где бы ты ни был."] = "For 10 minutes snowballs sell themselves, wherever you are.",
	["🏪 Магазин"] = "🏪 Shop",
	["⭐ ХИТ"] = "⭐ HOT",
	["Есть ✔"] = "Owned ✔",
	["Скоро в продаже 🎁"] = "Coming soon 🎁",
	["МАГАЗИН"] = "SHOP",
	["🚀 Авто-продажа %d:%02d"] = "🚀 Auto-Sell %d:%02d",
	["%s +%s монет! Спасибо за поддержку ❤"] = "%s +%s coins! Thanks for your support ❤",
	["🚀 Авто-продажа включена на 10 минут!"] = "🚀 Auto-Sell is on for 10 minutes!",
	["%s %s — куплено навсегда! Спасибо ❤"] = "%s %s — yours forever! Thank you ❤",

	-- ---------- магазин базы ----------
	["🛒 Магазин базы"] = "🛒 Base Shop",
	["Ширина очистки %.1f м — за один проход"] = "Clears %.1f m in a single pass",
	["Вмещает %s снежков"] = "Holds %s snowballs",
	["В руках ✔"] = "Equipped ✔",
	["Хуже"] = "Worse",
	["🧹 Лопаты"] = "🧹 Shovels",
	["🎒 Сумки"] = "🎒 Bags",
	["Куплено: %s 🎁"] = "Bought: %s 🎁",
	["У тебя уже есть это или лучше"] = "You already have this or better",
	["Подойди к магазину на базе"] = "Go to the shop at the base",
	["Не хватает %s монет"] = "You need %s more coins",
	["Ошибка"] = "Error",
	["Подойди к компьютеру в шале"] = "Go to the computer in the chalet",
	["Уже максимум ✔"] = "Already maxed ✔",
	["Улучшено: %s — уровень %d ⬆"] = "Upgraded: %s — level %d ⬆",

	-- ---------- карта курорта ----------
	["🖥 УЛУЧШЕНИЯ"] = "🖥 UPGRADES",
	["⬆ УЛУЧШЕНИЯ\nнажми E"] = "⬆ UPGRADES\npress E",
	["Открыть улучшения"] = "Open upgrades",
	["Компьютер улучшений"] = "Upgrade computer",
	["❄ ПРОДАТЬ СНЕЖКИ ❄"] = "❄ SELL SNOWBALLS ❄",
	["🛒 МАГАЗИН"] = "🛒 SHOP",
	["Открыть магазин"] = "Open shop",
	["Лопаты и сумки"] = "Shovels and bags",

	-- ---------- интерфейс курорта ----------
	["🎄 Готовим курорт к Новому году"] = "🎄 Getting the resort ready for the holidays",
	["Снег убран: %d%%  •  квадратов %d / %d"] = "Snow cleared: %d%%  •  squares %d / %d",
	["🎉 Гости приехали! С Новым годом!"] = "🎉 The guests have arrived! Happy New Year!",
	["🎒 Сумка полна! Беги на базу к синему кругу — продай снежки"] = "🎒 Bag full! Run to the blue circle at the base — sell your snowballs",
	["💰 %s монет"] = "💰 %s coins",
	["❄ Снежки: %s / %s"] = "❄ Snowballs: %s / %s",
	["🧹 %s • ширина %.1f м"] = "🧹 %s • width %.1f m",
	["🎒 %s"] = "🎒 %s",
	["▦ Квадрат очищен! +%s ❄ и бонус +%s 💰  •  %s"] = "▦ Square cleared! +%s ❄ and a +%s 💰 bonus  •  %s",
	["▦ Квадрат очищен! +%s ❄  •  %s"] = "▦ Square cleared! +%s ❄  •  %s",
	["Продано %s снежков → +%s 💰"] = "Sold %s snowballs → +%s 💰",
	["🎒 Сумка полна! Неси снежки на базу к синему кругу ❄"] = "🎒 Bag full! Take your snowballs to the blue circle at the base ❄",
	["💾 Загружена ячейка %d"] = "💾 Loaded save slot %d",
	["💾 Новая игра в ячейке %d"] = "💾 New game in save slot %d",
	["Убери снег до приезда гостей! Иди с лопатой по снегу — он убирается полосой ❄"] = "Clear the snow before the guests arrive! Walk over the snow with your shovel — it clears a strip ❄",
	["🎉 Весь снег убран! Гости уже едут!"] = "🎉 All the snow is cleared! The guests are on their way!",
	["🎉 ГОСТИ ПРИЕХАЛИ! 🎉"] = "🎉 THE GUESTS ARE HERE! 🎉",
	["🎉 С НОВЫМ ГОДОМ! 🎉"] = "🎉 HAPPY NEW YEAR! 🎉",
	["Весь снег убран — гости приехали!"] = "All the snow is cleared — the guests have arrived!",
	["⏱ Время: %02d:%02d   •   ❄ Ты убрал: %s м"] = "⏱ Time: %02d:%02d   •   ❄ You cleared: %s m",
	["Возвращение в лобби через %d с"] = "Back to the lobby in %d s",
	["Летим в лобби…"] = "Flying to the lobby…",

	-- ---------- лобби ----------
	["❄ НОВОГОДНИЙ СНЕГОПАД ❄"] = "❄ HOLIDAY SNOWFALL ❄",
	["ЯЧЕЙКА %d"] = "PAD %d",
	["Свободно"] = "Free",
	["Летим в горы! ✈"] = "Off to the mountains! ✈",
	["Старт через %d…"] = "Starting in %d…",
	["Игроков: %d / %d"] = "Players: %d / %d",
	["Хозяин выбирает…"] = "Host is choosing…",
	["Теперь ты хозяин ячейки 👑"] = "You're the pad host now 👑",
	["Подожди: хозяин ячейки ещё выбирает число игроков"] = "Wait: the pad host is still choosing the player count",
	["Эта ячейка заполнена — выбери другую ❄"] = "This pad is full — pick another one ❄",
	["Ты в команде! Ждём остальных"] = "You're on the team! Waiting for the others",
	["В Studio телепорт не работает — открой Game.rbxl и нажми Play. После публикации всё заработает"] = "Teleport doesn't work in Studio — open Game.rbxl and press Play. It works once published",
	["Не получилось запустить игру, попробуй ещё раз"] = "Couldn't start the game, please try again",
	["В ячейке уже больше игроков"] = "There are already more players on this pad",
	["Телепорт не удался, попробуй ещё раз"] = "Teleport failed, please try again",
	["🎄 С наступающим Новым годом! 🎄"] = "🎄 Happy Holidays! 🎄",
	["Встань в ячейку, чтобы начать игру ❄"] = "Step onto a pad to start the game ❄",
	["Ячейка"] = "Pad",
	["Сколько вас будет?"] = "How many players?",
	["✖ Выйти"] = "✖ Leave",
	["💾 Ячейки сохранения"] = "💾 Save Slots",
	["только что"] = "just now",
	["%d мин назад"] = "%d min ago",
	["%d ч назад"] = "%d h ago",
	["%d дн назад"] = "%d d ago",
	["Ячейка %d очищена"] = "Slot %d cleared",
	["Нажми 🗑 ещё раз, чтобы удалить сохранение"] = "Press 🗑 again to delete the save",
	["Ячейка %d%s"] = "Slot %d%s",
	["Пусто — новая игра ❄"] = "Empty — new game ❄",
	["💰 %s  •  🧹 %s"] = "💰 %s  •  🧹 %s",
	["🕒 %s"] = "🕒 %s",
	["✔ %s"] = "✔ %s",
	["⏳ ожидание…"] = "⏳ waiting…",
	["⏳ Ожидание игроков %d / %d — зови друзей в эту ячейку!"] = "⏳ Waiting for players %d / %d — invite friends to this pad!",
	["Игроков %d / %d"] = "Players %d / %d",
	["Хозяин выбирает число игроков…"] = "Host is choosing the player count…",
	["Карусель"] = "Carousel",
	["Колесо обозрения"] = "Ferris wheel",
	["Батут"] = "Trampoline",
	["Ледяная горка"] = "Ice slide",
	["Снежная крепость"] = "Snow fort",
	["Качели"] = "Swings",
	["Салютная установка"] = "Firework launcher",
	["Ёлка с огнями"] = "Lit-up tree",
	["Семья снеговиков"] = "Snowman family",
	["Ларёк с какао"] = "Cocoa stand",
	["☕ Горячее какао"] = "☕ Hot cocoa",
	["🎡 Развлечения для курорта"] = "🎡 Resort attractions",
	["Выбери и поставь возле базы. Убрать — подойди и удерживай E"] = "Pick one and place it near the base. To remove — walk up and hold E",
	["↻ Повернуть"] = "↻ Rotate",
	["✔ Поставить"] = "✔ Place",
	["✖ Отмена"] = "✖ Cancel",
	["Убрать"] = "Remove",
	["Развлечение"] = "Attraction",
	["Слишком далеко от базы"] = "Too far from the base",
	["Больше %d развлечений не поместится"] = "No room for more than %d attractions",
	["Поставлено: %d / %d"] = "Placed: %d / %d",
	["🎉 Поставлено!"] = "🎉 Placed!",
	["🔒 Развлечения откроются после прохождения финальной миссии"] = "🔒 Attractions unlock after the final mission",
	["Ставить развлечения может только хозяин курорта"] = "Only the resort owner can place attractions",
	["Снежная пушка"] = "Snow blaster",
	["Прогони гномов из логова — без крови, только снег!"] = "Chase the gnomes out of the lair — no blood, just snow!",
	["🔒 Сначала прогони гномов из логова"] = "🔒 Chase the gnomes out of the lair first",
	["🚀 Ракета сейчас в полёте — подожди немного"] = "🚀 The rocket is in flight — wait a bit",
	["Подойди к ракете"] = "Walk up to the rocket",
	["В ракете все места заняты"] = "All rocket seats are taken",
	["🚀 Ты в ракете! Скоро старт — зови друзей!"] = "🚀 You're in the rocket! Launch soon — call your friends!",
	["🚀 Ты в ракете! Скоро летим домой"] = "🚀 You're in the rocket! Heading home soon",
	["Лунный совок"] = "Moon scoop",
	["Пылевая щётка"] = "Dust brush",
	["Звёздная щётка"] = "Star brush",
	["Кометная метла"] = "Comet broom",
	["Галактический пылесос"] = "Galactic vacuum",
	["Лунный контейнер"] = "Moon container",
	["Большой контейнер"] = "Big container",
	["Звёздный бак"] = "Star tank",
	["Кометный бак"] = "Comet tank",
	["Галактический бак"] = "Galactic tank",
	["⭐ Улучшения для Луны"] = "⭐ Moon upgrades",
	["Улучшить щётку"] = "Upgrade brush",
	["Улучшить контейнер"] = "Upgrade container",
	["Лунная щётка"] = "Moon brush",
	["⭐ У тебя уже самое лучшее!"] = "⭐ You already have the best!",
	["Не хватает монет"] = "Not enough coins",
	["⭐ Максимум"] = "⭐ Maximum",
	["Чистит лунную пыль"] = "Cleans moon dust",
	["Чистит лунную пыль. Контейнер — на 60 горстей"] = "Clears moon dust. The container holds 60 handfuls",
	["🧹 Держи лунный совок! Чисти пыль и сдавай её в жёлтый круг"] = "🧹 Here's a moon scoop! Clear the dust and drop it off at the yellow circle",
	["🔫 Тебе выдана снежная пушка! Прогони хитрых гномов из логова"] = "🔫 You got a snow blaster! Chase the sneaky gnomes out of the lair",
	["🚀 Все гномы прогнаны! Ангар раскрылся — садись в ракету и лети на Луну!"] = "🚀 All gnomes are gone! The hangar opened — hop in the rocket and fly to the Moon!",
	["❄ Пуф! Гном прогнан (+50 монет). Осталось: %d"] = "❄ Poof! Gnome chased away (+50 coins). Left: %d",
	["🧺 Контейнер полон! Неси лунную пыль на лунную базу к жёлтому кругу"] = "🧺 Container full! Bring the moon dust to the yellow circle at the moon base",
	["🌙 ЛУННАЯ БАЗА"] = "🌙 MOON BASE",
	["🧹 Лунный совок и контейнер"] = "🧹 Moon scoop and container",
	["Взять совок"] = "Take the scoop",
	["Совок и контейнер — бесплатно"] = "Scoop and container — free",
	["🌙 Сдай лунную пыль"] = "🌙 Drop off moon dust",
	["❄ Курорт"] = "❄ Resort",
	["🔭 Видишь Луну на юге? Долети на своих санях (~3 мин) или на ракете гномов из логова!"] = "🔭 See the Moon in the south? Fly there on your own sleigh (~3 min) or on the gnomes' rocket from the lair!",
	["🔒 Секретный ангар гномов"] = "🔒 Gnomes' secret hangar",
	["Сесть в ракету"] = "Board the rocket",
	["🚀 На Луну"] = "🚀 To the Moon",
	["🚀 Домой, в логово"] = "🚀 Home, to the lair",
	["🚀 РАКЕТА ДОМОЙ"] = "🚀 ROCKET HOME",
	["Лунное море"] = "Sea of Moon Dust",
	["%s • %d квадратов"] = "%s • %d squares",
	["🚀 Старт через %d…"] = "🚀 Launch in %d…",
	["🚀 Летим!"] = "🚀 Liftoff!",
	["🌙 Лунная пыль: %d / %d   •   Лунное море: %d / %d"] = "🌙 Moon dust: %d / %d   •   Sea of Moon Dust: %d / %d",
	["Ай! 😵"] = "Ouch! 😵",
	["Пуф! ❄"] = "Poof! ❄",
	["🪂 Выпрыгнуть"] = "🪂 Jump out",
	["🛷 Ты в санях! Пробел — выпрыгнуть"] = "🛷 You're on the sleigh! Space — jump out",
	["В этих санях все места заняты"] = "All seats on this sleigh are taken",
	["🎅 Все места в санях заняты — подожди, скоро освободятся"] = "🎅 All seats are taken — wait a bit, they'll free up soon",
	["Сейчас ты летишь пассажиром"] = "You're riding as a passenger right now",
	["💰 %s • мест: %d"] = "💰 %s • seats: %d",
	["🔒 Все места заняты"] = "🔒 All seats taken",
}

-- ---------------- язык игрока ----------------
local RU_LOCALES = { ru = true, be = true, kk = true }

function Lang.isRu(player: Player?): boolean
	local p = player or Players.LocalPlayer
	local id = p and p.LocaleId or "ru-ru"
	return RU_LOCALES[string.lower(string.sub(id, 1, 2))] == true
end

-- ---------------- разбор шаблонов ----------------
local function hasCyrillic(s: string): boolean
	-- кириллица в UTF-8 начинается с байтов 0xD0 / 0xD1
	return string.find(s, "[\208\209]") ~= nil
end

local MAGIC = "([%^%$%(%)%.%[%]%*%+%-%?])"

type Entry = { pat: string, en: string, kinds: { string }, literal: number, endsWithText: boolean }

local exact: { [string]: string } = {}
local patterns: { Entry } = {}

-- ключ → шаблон Lua; kinds — тип каждой подстановки ("s" — текст, переводим тоже)
local function compile(key: string, en: string)
	local out, kinds, literal = {}, {}, 0
	local i = 1
	local lastWasCapture = false
	while i <= #key do
		local c = string.sub(key, i, i)
		if c == "%" then
			local spec = string.match(key, "^%%[%-%d%.]*[dsf%%]", i)
			if spec == "%%" then
				table.insert(out, "%%")
				literal += 1
				lastWasCapture = false
			elseif spec then
				local kind = string.sub(spec, -1)
				table.insert(kinds, kind)
				table.insert(out, kind == "s" and "(.-)" or kind == "d" and "(%-?%d+)" or "(%-?[%d%.]+)")
				lastWasCapture = kind == "s"
			end
			i += spec and #spec or 1
		else
			table.insert(out, (string.gsub(c, MAGIC, "%%%1")))
			literal += 1
			lastWasCapture = false
			i += 1
		end
	end
	if #kinds == 0 then
		exact[key] = en
	else
		table.insert(patterns, {
			pat = table.concat(out),
			en = en,
			kinds = kinds,
			literal = literal,
			endsWithText = lastWasCapture,
		})
	end
end

for key, en in pairs(EN) do
	compile(key, en)
end
-- сначала более длинные (конкретные) шаблоны
table.sort(patterns, function(a, b)
	return a.literal > b.literal
end)
local exactList = {}
for key in pairs(exact) do
	table.insert(exactList, key)
end
table.sort(exactList, function(a, b)
	return #a > #b
end)

local translate: (string, number?) -> string

-- подставить захваченные значения в английский шаблон
local function fill(en: string, caps: { string }, kinds: { string }, depth: number): string
	local n = 0
	return (
		string.gsub(en, "%%[%-%d%.]*[dsf%%]", function(spec)
			if spec == "%%" then
				return "%"
			end
			n += 1
			local v = caps[n] or ""
			if kinds[n] == "s" then
				v = translate(v, depth + 1)
			end
			return v
		end)
	)
end

translate = function(text: string, depth: number?): string
	local d = depth or 0
	if d > 4 or text == "" or not hasCyrillic(text) then
		return text
	end
	local hit = exact[text]
	if hit then
		return hit
	end
	-- целиком по шаблону
	for _, e in ipairs(patterns) do
		local caps = { string.match(text, "^" .. e.pat .. "$") }
		if #caps > 0 then
			return fill(e.en, caps, e.kinds, d)
		end
	end
	-- части строки: известные фразы внутри
	local out = text
	for _, e in ipairs(patterns) do
		if not hasCyrillic(out) then
			break
		end
		local onlyNumbers = not table.find(e.kinds, "s")
		if onlyNumbers then
			out = string.gsub(out, e.pat, function(...)
				return fill(e.en, { ... }, e.kinds, d)
			end)
		end
	end
	for _, key in ipairs(exactList) do
		if not hasCyrillic(out) then
			break
		end
		if #key >= 4 then
			out = string.gsub(out, (string.gsub(key, MAGIC, "%%%1")), (string.gsub(exact[key], "%%", "%%%%")))
		end
	end
	return out
end

-- Перевести строку для игрока (на клиенте — для себя).
function Lang.t(text: string, player: Player?): string
	if Lang.isRu(player) then
		return text
	end
	return translate(text)
end

-- ---------------- автоперевод интерфейса на клиенте ----------------
local watched = setmetatable({}, { __mode = "k" })

local function hookText(obj: Instance, prop: string)
	local function apply()
		local v = (obj :: any)[prop]
		if type(v) == "string" and hasCyrillic(v) then
			local tr = translate(v)
			if tr ~= v then
				(obj :: any)[prop] = tr
			end
		end
	end
	apply()
	obj:GetPropertyChangedSignal(prop):Connect(apply)
end

local function watch(obj: Instance)
	if watched[obj] then
		return
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then
		watched[obj] = true
		hookText(obj, "Text")
	elseif obj:IsA("ProximityPrompt") then
		watched[obj] = true
		hookText(obj, "ActionText")
		hookText(obj, "ObjectText")
	end
end

local started = false
function Lang.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	if Lang.isRu() then
		return
	end
	local function cover(root: Instance)
		for _, d in ipairs(root:GetDescendants()) do
			watch(d)
		end
		root.DescendantAdded:Connect(watch)
	end
	cover(Players.LocalPlayer:WaitForChild("PlayerGui"))
	cover(workspace)
end

return Lang
