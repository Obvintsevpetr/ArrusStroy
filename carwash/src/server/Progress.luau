-- Обучение (пошаговое, со стрелкой-указателем) и квесты: сюжетная цепочка + 3 ежедневных.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Lang = require(Shared.Lang)
local Plots = require(script.Parent.Plots)
local Data = require(script.Parent.Data)
local Notify = require(script.Parent.Notify)

local Progress = {}

-- ---------------- обучение ----------------
-- Шаги. Цель (Target) — куда показывает стрелка: "plot" | "tablet" | "delivery" | "bay" | "box" | "car" | "register"
Progress.TUT = {
	{ Text = "Выбери себе мойку: подойди к синей вывеске «Свободный участок» и нажми E", Target = "plot" },
	{ Text = "Открой планшет (кнопка внизу или клавиша Q) → Магазин → купи «Аппарат высокого давления»", Target = "tablet" },
	{ Text = "Коробка приехала на жёлтую площадку доставки. Подойди и возьми её (E)", Target = "delivery" },
	{ Text = "Отнеси коробку в БОКС 1 и нажми «Положить» (G) сбоку от жёлтой линии", Target = "bay" },
	{ Text = "Распакуй коробку (F). Потом предмет можно двигать кнопкой 🔨 Стройка", Target = "box" },
	{ Text = "Теперь купи «Пеногенератор» и «Стойку с тряпками» и так же поставь их в бокс", Target = "tablet" },
	{ Text = "Бокс готов! Жди первую машину. Подойди к ней — инструмент сам появится в руках. Мой пятна по этапам", Target = "car" },
	{ Text = "Водитель пошёл платить. Подойди к кассе в офисе и прими оплату (E)", Target = "register" },
}
Progress.TUT_DONE = #Progress.TUT

local function sync(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	local step = Progress.TUT[d.tut + 1]
	player:SetAttribute("TutText", step and step.Text or nil)
	player:SetAttribute("Tut", d.tut)
	local q = Progress.STORY[d.quests.story]
	local cur = q and { t = q.t, n = q.n, r = q.r, text = q.text, p = d.quests.prog } or nil
	player:SetAttribute("Quests", HttpService:JSONEncode({ story = d.quests.story, total = #Progress.STORY, cur = cur, daily = d.quests.daily }))
end
Progress.sync = sync

function Progress.tutStep(player: Player): number
	local d = Data.get(player)
	return d and d.tut or 0
end

-- перейти к шагу (только вперёд)
local function advance(player: Player, from: number)
	local d = Data.get(player)
	if not d or d.tut ~= from then
		return
	end
	d.tut = from + 1
	if d.tut == Progress.TUT_DONE then
		Notify.send(player, "🎉 Обучение пройдено! Слева появилась кнопка «Квесты»", "good")
		Data.addMoney(player, 150, "tutorial")
	end
	-- шаг «купи остальное» сам пропускаем, если всё уже стоит
	if d.tut == 5 then
		local plot = Plots.byOwner[player]
		if plot and Plots.bayReady(plot, 1) then
			d.tut = 6
		end
	end
	sync(player)
end

-- ---------------- квесты ----------------
-- t: wash | pay | earn | caught | clean | buy_decor | bay | rating | level | wax | tool
Progress.STORY = {
	{ t = "wash", n = 3, r = 120, text = "Помой %d машины" },
	{ t = "clean", n = 3, r = 80, text = "Убери %d лужи или мусор" },
	{ t = "buy_decor", n = 2, r = 120, text = "Поставь %d предмета декора" },
	{ t = "earn", n = 500, r = 200, text = "Заработай $%d" },
	{ t = "bay", n = 2, r = 300, text = "Построй бокс №%d" },
	{ t = "wash", n = 15, r = 350, text = "Помой %d машин" },
	{ t = "rating", n = 4, r = 400, text = "Подними рейтинг до %d★" },
	{ t = "caught", n = 1, r = 250, text = "Останови беглеца пеной (%d)" },
	{ t = "tool", n = 2, r = 400, text = "Улучши инструмент до %d уровня" },
	{ t = "wax", n = 5, r = 450, text = "Покрой воском %d машин" },
	{ t = "bay", n = 3, r = 900, text = "Построй бокс №%d" },
	{ t = "earn", n = 5000, r = 1000, text = "Заработай $%d" },
	{ t = "level", n = 10, r = 1500, text = "Достигни %d уровня" },
	{ t = "bay", n = 4, r = 2500, text = "Построй бокс №%d" },
	{ t = "wash", n = 150, r = 3000, text = "Помой %d машин" },
	{ t = "rating", n = 5, r = 5000, text = "Подними рейтинг до %d★" },
}
-- «Достиженческие» цели: прогресс — текущее значение, а не счётчик
local ABSOLUTE = { bay = true, rating = true, tool = true, level = true }

local DAILY_POOL = {
	{ t = "wash", n = 8, r = 150, text = "Помой %d машин" },
	{ t = "wash", n = 15, r = 300, text = "Помой %d машин" },
	{ t = "pay", n = 10, r = 160, text = "Прими %d оплат на кассе" },
	{ t = "earn", n = 800, r = 250, text = "Заработай $%d" },
	{ t = "earn", n = 2000, r = 500, text = "Заработай $%d" },
	{ t = "clean", n = 6, r = 120, text = "Убери %d луж или мусора" },
	{ t = "caught", n = 1, r = 200, text = "Останови беглеца пеной (%d)" },
	{ t = "wax", n = 4, r = 220, text = "Покрой воском %d машин" },
	{ t = "buy_decor", n = 1, r = 100, text = "Поставь %d предмет декора" },
}

local function storyQuest(d: any): any?
	return Progress.STORY[d.quests.story]
end
Progress.storyQuest = storyQuest

local function today(): number
	return math.floor(os.time() / 86400)
end

local function rollDaily(d: any)
	local idx = {}
	for i = 1, #DAILY_POOL do
		table.insert(idx, i)
	end
	local out = {}
	for _ = 1, 3 do
		local k = table.remove(idx, math.random(1, #idx))
		local q = DAILY_POOL[k]
		-- нельзя две одинаковых цели
		for j = #idx, 1, -1 do
			if DAILY_POOL[idx[j]].t == q.t then
				table.remove(idx, j)
			end
		end
		table.insert(out, { t = q.t, n = q.n, r = q.r, text = q.text, p = 0, c = false })
	end
	d.quests.daily = out
	d.quests.day = today()
end

function Progress.ensureDaily(player: Player)
	local d = Data.get(player)
	if d and (d.quests.day ~= today() or #d.quests.daily == 0) then
		rollDaily(d)
		sync(player)
	end
end

local function absValue(player: Player, t: string): number
	local d = Data.get(player)
	local plot = Plots.byOwner[player]
	if t == "bay" then
		return d.bays
	elseif t == "rating" then
		return plot and plot.folder:GetAttribute("Rating") or 0
	elseif t == "tool" then
		return d.tool
	elseif t == "level" then
		return d.level
	end
	return 0
end

-- Событие прогресса квестов
function Progress.event(player: Player?, t: string, amount: number?)
	if not player then
		return
	end
	local d = Data.get(player)
	if not d or d.tut < Progress.TUT_DONE then
		return
	end
	local a = amount or 1
	local changed = false
	local q = storyQuest(d)
	if q and q.t == t then
		if ABSOLUTE[t] then
			d.quests.prog = absValue(player, t)
		else
			d.quests.prog += a
		end
		changed = true
	end
	for _, dq in ipairs(d.quests.daily) do
		if dq.t == t and not dq.c then
			dq.p = math.min(dq.n, dq.p + a)
			changed = true
		end
	end
	if changed then
		sync(player)
	end
end

-- проверить абсолютные цели (после покупок, роста рейтинга и т.п.)
function Progress.check(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	local q = storyQuest(d)
	if q and ABSOLUTE[q.t] then
		local v = absValue(player, q.t)
		if v ~= d.quests.prog then
			d.quests.prog = v
			sync(player)
		end
	end
end

local function claim(player: Player, which: any): (boolean, string?)
	local d = Data.get(player)
	if not d or d.tut < Progress.TUT_DONE then
		return false, nil
	end
	if which == "story" then
		local q = storyQuest(d)
		if not q then
			return false, nil
		end
		local prog = ABSOLUTE[q.t] and absValue(player, q.t) or d.quests.prog
		if prog < q.n then
			return false, "Задание ещё не выполнено"
		end
		Data.addMoney(player, q.r, "quest")
		Data.addXP(player, 25)
		d.quests.story += 1
		d.quests.prog = 0
		local nq = storyQuest(d)
		if nq and ABSOLUTE[nq.t] then
			d.quests.prog = absValue(player, nq.t)
		end
		sync(player)
		return true, ("🏆 Награда: $%d"):format(q.r)
	elseif type(which) == "number" then
		local dq = d.quests.daily[which]
		if not dq or dq.c or dq.p < dq.n then
			return false, "Задание ещё не выполнено"
		end
		dq.c = true
		Data.addMoney(player, dq.r, "daily")
		Data.addXP(player, 15)
		sync(player)
		return true, ("🏆 Награда: $%d"):format(dq.r)
	end
	return false, nil
end

-- ---------------- связь с игровыми системами ----------------
function Progress.onClaim(player: Player)
	advance(player, 0)
end

function Progress.onBought(player: Player, id: string)
	if id == "water" then
		advance(player, 1)
	end
end

function Progress.onPicked(player: Player, _id: string)
	advance(player, 2)
end

function Progress.onDropped(player: Player, _id: string, bay: number)
	if bay > 0 then
		advance(player, 3)
	end
end

-- передвинул предмет в режиме строительства: вдруг бокс теперь собран
function Progress.onMoved(player: Player, _id: string, _bay: number)
	local d = Data.get(player)
	local plot = Plots.byOwner[player]
	if d and d.tut == 5 and plot and Plots.bayReady(plot, 1) then
		advance(player, 5)
	end
end

function Progress.onUnpacked(player: Player, id: string, _bay: number)
	local d = Data.get(player)
	if not d then
		return
	end
	if d.tut == 4 then
		advance(player, 4)
	end
	if d.tut == 5 then
		local plot = Plots.byOwner[player]
		if plot and Plots.bayReady(plot, 1) then
			advance(player, 5)
		end
	elseif d.tut == 3 then
		-- распаковал, не дожидаясь подсказки
		d.tut = 5
		sync(player)
	end
	local it = Config.Items[id]
	if it and it.Cat == "decor" then
		Progress.event(player, "buy_decor")
	end
end

function Progress.onWashed(player: Player?, car: any)
	local owner = car.plot.owner
	if owner then
		advance(owner, 6)
		Progress.event(owner, "wash")
		if car.wax then
			Progress.event(owner, "wax")
		end
	end
	local _ = player
end

function Progress.onPaid(player: Player?, car: any)
	local owner = car.plot.owner
	if owner then
		advance(owner, 7)
		Progress.event(owner, "pay")
	end
	local _ = player
end

function Progress.onMoney(player: Player, amount: number, _reason: string?)
	if amount > 0 then
		Progress.event(player, "earn", amount)
	end
end

-- Куда показывает стрелка обучения (точка мира) — клиент читает атрибут TutTarget
function Progress.updateTarget(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	local step = Progress.TUT[d.tut + 1]
	local plot = Plots.byOwner[player]
	local target: Vector3? = nil
	if step and plot then
		if step.Target == "delivery" then
			target = Plots.toWorld(plot, Config.DELIVERY.X, Config.DELIVERY.Z, Plots.FLOOR + 2)
		elseif step.Target == "bay" then
			target = Plots.toWorld(plot, Config.bayX(1) + Config.CAR_HALF_W + 2.4, Config.BAY_STOP_Z, Plots.FLOOR + 1)
		elseif step.Target == "box" then
			for _, b in ipairs(plot.boxes:GetChildren()) do
				if b:GetAttribute("Placed") then
					target = b:GetPivot().Position
				end
			end
		elseif step.Target == "car" then
			for _, c in ipairs(plot.cars:GetChildren()) do
				local st = c:GetAttribute("State")
				if st == "wash" or st == "bay" then
					target = c:GetPivot().Position + Vector3.new(0, 4, 0)
				end
			end
			if not target then
				target = Plots.toWorld(plot, Config.bayX(1), Config.BAY_STOP_Z, Plots.FLOOR + 4)
			end
		elseif step.Target == "register" then
			target = plot.register.Position
		end
	elseif step and step.Target == "plot" then
		-- ближайший свободный участок
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local best, bd = nil, math.huge
		for _, p in ipairs(Plots.list) do
			if not p.owner then
				local pos = Plots.toWorld(p, -30, 1.5, Plots.FLOOR + 4)
				local dist = root and (root.Position - pos).Magnitude or 0
				if dist < bd then
					best, bd = pos, dist
				end
			end
		end
		target = best
	end
	if player:GetAttribute("TutTarget") ~= target then
		player:SetAttribute("TutTarget", target)
	end
end

function Progress.start()
	Remotes.func("Quest").OnServerInvoke = function(player, which)
		local ok, msg = claim(player, which)
		return ok, msg and Lang.t(msg, player) or nil
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in pairs(Plots.byOwner) do
				Progress.updateTarget(player)
				Progress.check(player)
			end
			for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
				if not Plots.byOwner[player] then
					Progress.updateTarget(player)
				end
			end
		end
	end)
end

return Progress
