-- Экран игрока: верхняя панель (деньги, день, температура), кнопки слева и снизу,
-- сообщения, обучение со стрелкой, квесты, настройки, отчёт за день.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Lang = require(Shared.Lang)
local UI = require(script.Parent.UI)
local C = UI.C

local Hud = {}

local player = Players.LocalPlayer
local gui = UI.gui

Hud.onTablet = nil :: (() -> ())?
Hud.onBuild = nil :: (() -> ())?
Hud.settings = { autoFP = true, sound = true, hints = true }

-- ---------------- всплывающие сообщения ----------------
local toastHolder = UI.frame(gui, UDim2.new(0, 420, 0, 300), UDim2.new(0.5, -210, 0, 92), C.white, 1)
UI.list(toastHolder, 6, false, Enum.HorizontalAlignment.Center)

local KIND = {
	good = { C.green, Color3.fromRGB(30, 160, 90) },
	bad = { C.red, Color3.fromRGB(190, 40, 60) },
	money = { C.gold, C.orange },
	info = { C.sky, C.blue },
}

function Hud.toast(text: string, kind: string?)
	local k = KIND[kind or "info"] or KIND.info
	local f = UI.frame(toastHolder, UDim2.new(1, 0, 0, 44), nil, C.white)
	UI.corner(f, 14)
	UI.grad(f, k[1], k[2], 90)
	UI.stroke(f, C.white, 2, 0.15)
	local t = UI.text(f, text, UDim2.new(1, -20, 1, -8), UDim2.fromOffset(10, 4), C.white)
	local s = Instance.new("UIStroke")
	s.Thickness = 1.5
	s.Color = Color3.fromRGB(0, 30, 60)
	s.Transparency = 0.5
	s.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.6
	sc.Parent = f
	UI.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	UI.play(kind == "bad" and "bad" or kind == "money" and "coin" or "ping")
	local kids = toastHolder:GetChildren()
	local count = 0
	for _, c in ipairs(kids) do
		if c:IsA("Frame") then
			count += 1
		end
	end
	if count > 4 then
		for _, c in ipairs(kids) do
			if c:IsA("Frame") then
				c:Destroy()
				break
			end
		end
	end
	task.delay(3.6, function()
		if f.Parent then
			UI.tween(f, 0.3, { BackgroundTransparency = 1 })
			UI.tween(t, 0.3, { TextTransparency = 1 })
			task.wait(0.3)
			f:Destroy()
		end
	end)
end

-- ---------------- летящий текст в мире ----------------
local function float(pos: Vector3, text: string, color: Color3)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.one * 0.2
	a.CFrame = CFrame.new(pos)
	a.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 60)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 200
	bb.Parent = a
	local t = UI.text(bb, text, UDim2.fromScale(1, 1), nil, color)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(20, 40, 60)
	s.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = t
	UI.tween(sc, 0.35, { Scale = 1.2 }, Enum.EasingStyle.Back)
	UI.tween(a, 1.8, { CFrame = CFrame.new(pos + Vector3.new(0, 6, 0)) })
	task.delay(1.2, function()
		UI.tween(t, 0.6, { TextTransparency = 1 })
		UI.tween(s, 0.6, { Transparency = 1 })
	end)
	game:GetService("Debris"):AddItem(a, 2)
end
Hud.float = float

-- ---------------- верхняя панель ----------------
local top = UI.frame(gui, UDim2.new(0, 560, 0, 58), UDim2.new(0.5, -280, 0, 12), C.white, 1)
UI.list(top, 10, true, Enum.HorizontalAlignment.Center)

local function chip(icon: string, w: number, c1: Color3, c2: Color3): TextLabel
	local f = UI.frame(top, UDim2.new(0, w, 1, 0), nil, C.white)
	UI.corner(f, 18)
	UI.grad(f, c1, c2, 90)
	UI.stroke(f, C.white, 3, 0)
	local ic = UI.text(f, icon, UDim2.new(0, 40, 0, 40), UDim2.new(0, 8, 0.5, -20), C.white)
	local _ = ic
	local t = UI.text(f, "", UDim2.new(1, -56, 0, 34), UDim2.new(0, 50, 0.5, -17), C.white)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(0, 40, 80)
	s.Transparency = 0.4
	s.Parent = t
	return t
end

local moneyText = chip("💵", 200, Color3.fromRGB(90, 220, 120), Color3.fromRGB(30, 160, 90))
local dayText = chip("☀️", 190, C.sky, C.blue)
local tempText = chip("🌡️", 130, Color3.fromRGB(255, 190, 80), C.orange)
Hud.tempLabel = tempText

-- уровень и опыт под верхней панелью
local lvl = UI.frame(gui, UDim2.new(0, 300, 0, 22), UDim2.new(0.5, -150, 0, 74), C.deep, 0.25)
UI.corner(lvl, 11)
UI.stroke(lvl, C.white, 2, 0.2)
local lvlFill = UI.frame(lvl, UDim2.new(0, 0, 1, 0), nil, C.white)
UI.corner(lvlFill, 11)
UI.grad(lvlFill, C.aqua, C.teal, 0)
local lvlText = UI.text(lvl, "", UDim2.new(1, 0, 1, -2), UDim2.fromOffset(0, 1), C.white)
lvlText.ZIndex = 2

local shownMoney = 0
local function updMoney()
	local m = player:GetAttribute("Money") or 0
	local old = shownMoney
	shownMoney = m
	moneyText.Text = UI.money(m)
	if m > old and old > 0 then
		local sc = moneyText.Parent:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Parent = moneyText.Parent
		sc.Scale = 1.12
		UI.tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end
player:GetAttributeChangedSignal("Money"):Connect(updMoney)
updMoney()

local function updLevel()
	local lv = player:GetAttribute("Level") or 1
	local xp = player:GetAttribute("XP") or 0
	local need = Config.xpForLevel(lv)
	lvlText.Text = ("⭐ Уровень %d   %d / %d"):format(lv, xp, need)
	UI.tween(lvlFill, 0.3, { Size = UDim2.new(math.clamp(xp / need, 0.04, 1), 0, 1, 0) })
end
player:GetAttributeChangedSignal("Level"):Connect(updLevel)
player:GetAttributeChangedSignal("XP"):Connect(updLevel)
updLevel()

local function updDay()
	local day = workspace:GetAttribute("Day") or 1
	local clock = workspace:GetAttribute("Clock") or 8
	local h = math.floor(clock)
	local m = math.floor((clock - h) * 60 / 10) * 10
	dayText.Text = ("День %d · %s"):format(day, string.format("%02d:%02d", h, m))
	local icon = dayText.Parent:FindFirstChildOfClass("TextLabel")
	if icon then
		icon.Text = workspace:GetAttribute("Night") and "🌙" or "☀️"
	end
end
workspace:GetAttributeChangedSignal("Clock"):Connect(updDay)
updDay()

local function updTemp()
	local t = player:GetAttribute("Temp") or workspace:GetAttribute("Temp") or 24
	tempText.Text = ("%d°C"):format(math.floor(t + 0.5))
end
player:GetAttributeChangedSignal("Temp"):Connect(updTemp)
workspace:GetAttributeChangedSignal("Temp"):Connect(updTemp)
updTemp()

-- ---------------- кнопки ----------------
local left = UI.frame(gui, UDim2.new(0, 90, 0, 380), UDim2.new(0, 14, 0.5, -230), C.white, 1)
UI.list(left, 8)

local questPanel: Frame
local settingsPanel: Frame
local questBtn, questHolder = UI.round(left, "📜", "Квесты", 66, UDim2.new(), Color3.fromRGB(255, 200, 80), C.orange, function()
	settingsPanel.Visible = false
	questPanel.Visible = not questPanel.Visible
end)
local questBadge = UI.badge(questBtn)
questHolder.Visible = false

UI.round(left, "🏠", "Домой", 66, UDim2.new(), Color3.fromRGB(120, 230, 160), Color3.fromRGB(30, 170, 100), function()
	Remotes.event("Home"):FireServer()
end)
local _, buildHolder = UI.round(left, "🔨", "Стройка [B]", 66, UDim2.new(), Color3.fromRGB(255, 190, 120), Color3.fromRGB(235, 110, 60), function()
	if Hud.onBuild then
		Hud.onBuild()
	end
end)
buildHolder.Visible = false
player:GetAttributeChangedSignal("Plot"):Connect(function()
	buildHolder.Visible = player:GetAttribute("Plot") ~= nil
end)
buildHolder.Visible = player:GetAttribute("Plot") ~= nil
UI.round(left, "⚙️", "Настройки", 66, UDim2.new(), Color3.fromRGB(190, 205, 225), Color3.fromRGB(110, 130, 160), function()
	questPanel.Visible = false
	settingsPanel.Visible = not settingsPanel.Visible
end)

-- большая кнопка планшета внизу
local tabletBtn = UI.round(gui, "📱", "Планшет [Q]", 84, UDim2.new(0.5, -42, 1, -118), C.aqua, C.blue, function()
	if Hud.onTablet then
		Hud.onTablet()
	end
end)
Hud.tabletButton = tabletBtn
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.KeyCode == Enum.KeyCode.Q and Hud.onTablet then
		Hud.onTablet()
	end
end)

-- ---------------- квесты ----------------
questPanel = UI.panel(gui, UDim2.new(0, 360, 0, 380), UDim2.new(0, 110, 0.5, -190))
questPanel.Visible = false
UI.text(questPanel, "📜 Квесты", UDim2.new(1, -60, 0, 40), UDim2.fromOffset(16, 14), C.deep)
UI.button(questPanel, "X", UDim2.fromOffset(36, 36), UDim2.new(1, -48, 0, 14), C.red, Color3.fromRGB(190, 40, 60), function()
	questPanel.Visible = false
end)
local qList = UI.frame(questPanel, UDim2.new(1, -28, 1, -70), UDim2.fromOffset(14, 60), C.white, 1)
UI.list(qList, 8)

local function questRow(title: string, text: string, p: number, n: number, reward: number, claimed: boolean, onClaim: () -> ())
	local row = UI.frame(qList, UDim2.new(1, 0, 0, 66), nil, C.white, 0.15)
	UI.corner(row, 14)
	local tt = UI.text(row, title, UDim2.new(1, -120, 0, 16), UDim2.fromOffset(10, 4), C.blue, UI.FONT2)
	tt.TextXAlignment = Enum.TextXAlignment.Left
	local d = UI.text(row, text, UDim2.new(1, -120, 0, 22), UDim2.fromOffset(10, 20), C.ink)
	d.TextXAlignment = Enum.TextXAlignment.Left
	local bar = UI.frame(row, UDim2.new(1, -120, 0, 14), UDim2.fromOffset(10, 46), Color3.fromRGB(200, 225, 245))
	UI.corner(bar, 7)
	local fill = UI.frame(bar, UDim2.new(math.clamp(p / n, 0, 1), 0, 1, 0), nil, C.white)
	UI.corner(fill, 7)
	UI.grad(fill, C.aqua, C.teal, 0)
	UI.text(bar, ("%s / %s"):format(tostring(math.floor(math.min(p, n))), tostring(n)), UDim2.fromScale(1, 1), nil, C.deep, UI.FONT2)
	if claimed then
		UI.text(row, "✅", UDim2.fromOffset(90, 40), UDim2.new(1, -100, 0.5, -20), C.green)
	elseif p >= n then
		UI.button(row, ("Забрать\n$%d"):format(reward), UDim2.fromOffset(96, 50), UDim2.new(1, -104, 0.5, -25), C.green, Color3.fromRGB(30, 160, 90), onClaim)
	else
		UI.text(row, ("💵 $%d"):format(reward), UDim2.fromOffset(96, 30), UDim2.new(1, -104, 0.5, -15), C.orange)
	end
end

local function claimQuest(which: any)
	local ok, msg = Remotes.func("Quest"):InvokeServer(which)
	if msg then
		Hud.toast(msg, ok and "money" or "bad")
	end
end

local function updQuests()
	for _, c in ipairs(qList:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local raw = player:GetAttribute("Quests")
	local tut = player:GetAttribute("Tut") or 0
	questHolder.Visible = tut >= Config.TUT_STEPS
	if not raw then
		return
	end
	local ok, q = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok then
		return
	end
	local ready = false
	if q.cur then
		local c = q.cur
		local p = c.p or 0
		questRow(("Сюжет %d/%d"):format(q.story, q.total), c.text:format(c.n), p, c.n, c.r, false, function()
			claimQuest("story")
		end)
		ready = ready or p >= c.n
	else
		UI.text(qList, "🏆 Все сюжетные задания выполнены!", UDim2.new(1, 0, 0, 30), nil, C.green)
	end
	local sep = UI.text(qList, "Ежедневные задания", UDim2.new(1, 0, 0, 22), nil, C.blue)
	sep.LayoutOrder = 0
	for i, dq in ipairs(q.daily or {}) do
		questRow("Ежедневное", dq.text:format(dq.n), dq.p, dq.n, dq.r, dq.c, function()
			claimQuest(i)
		end)
		ready = ready or (dq.p >= dq.n and not dq.c)
	end
	questBadge.Visible = ready
end
player:GetAttributeChangedSignal("Quests"):Connect(updQuests)
player:GetAttributeChangedSignal("Tut"):Connect(updQuests)
updQuests()

-- ---------------- настройки ----------------
settingsPanel = UI.panel(gui, UDim2.new(0, 330, 0, 250), UDim2.new(0, 110, 0.5, -125))
settingsPanel.Visible = false
UI.text(settingsPanel, "⚙️ Настройки", UDim2.new(1, -60, 0, 40), UDim2.fromOffset(16, 14), C.deep)
UI.button(settingsPanel, "X", UDim2.fromOffset(36, 36), UDim2.new(1, -48, 0, 14), C.red, Color3.fromRGB(190, 40, 60), function()
	settingsPanel.Visible = false
end)
local sList = UI.frame(settingsPanel, UDim2.new(1, -28, 1, -70), UDim2.fromOffset(14, 62), C.white, 1)
UI.list(sList, 10)
local function toggle(label: string, key: string)
	local b: TextButton
	local function upd()
		local on = Hud.settings[key]
		b.Text = label .. (on and ": ВКЛ" or ": ВЫКЛ")
		if on then
			UI.setButtonColors(b, C.green, Color3.fromRGB(30, 160, 90))
		else
			UI.setButtonColors(b, C.grey, Color3.fromRGB(110, 125, 145))
		end
	end
	b = UI.button(sList, label, UDim2.new(1, 0, 0, 44), nil, C.green, C.green, function()
		Hud.settings[key] = not Hud.settings[key]
		UI.setSound(Hud.settings.sound)
		upd()
	end)
	upd()
end
toggle("Вид от первого лица при мойке", "autoFP")
toggle("Звуки", "sound")
toggle("Подсказки обучения", "hints")

-- ---------------- обучение ----------------
local tutPanel = UI.panel(gui, UDim2.new(0, 520, 0, 78), UDim2.new(0.5, -260, 0, 104))
local tutNum = UI.text(tutPanel, "1", UDim2.fromOffset(46, 46), UDim2.new(0, 12, 0.5, -23), C.white)
tutNum.BackgroundTransparency = 0
tutNum.BackgroundColor3 = C.blue
UI.corner(tutNum, 23)
local tutText = UI.text(tutPanel, "", UDim2.new(1, -80, 1, -16), UDim2.fromOffset(68, 8), C.ink)
tutText.TextXAlignment = Enum.TextXAlignment.Left
tutText.TextWrapped = true
tutPanel.Visible = false

-- стрелка в мире над целью и луч от игрока
local arrowPart = Instance.new("Part")
arrowPart.Anchored = true
arrowPart.CanCollide = false
arrowPart.CanQuery = false
arrowPart.Transparency = 1
arrowPart.Size = Vector3.one
arrowPart.Parent = workspace
local arrowGui = Instance.new("BillboardGui")
arrowGui.Size = UDim2.fromOffset(90, 90)
arrowGui.AlwaysOnTop = true
arrowGui.Parent = arrowPart
local arrowText = UI.text(arrowGui, "⬇", UDim2.fromScale(1, 1), nil, C.gold)
local arrowStroke = Instance.new("UIStroke")
arrowStroke.Thickness = 4
arrowStroke.Color = C.deep
arrowStroke.Parent = arrowText
local att0 = Instance.new("Attachment")
local att1 = Instance.new("Attachment")
att1.Parent = arrowPart
local beam = Instance.new("Beam")
beam.Attachment0 = att0
beam.Attachment1 = att1
beam.Width0 = 0.6
beam.Width1 = 0.6
beam.FaceCamera = true
beam.Color = ColorSequence.new(C.gold)
beam.LightEmission = 0.6
beam.Transparency = NumberSequence.new(0.35)
beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
beam.TextureMode = Enum.TextureMode.Static
beam.TextureLength = 2
beam.TextureSpeed = 2
beam.Parent = arrowPart

local function updTut()
	local tut = player:GetAttribute("Tut") or 0
	local hasPlot = player:GetAttribute("Plot") ~= nil
	local text = player:GetAttribute("TutText")
	if not hasPlot then
		text = "Выбери себе мойку: подойди к синей вывеске «Свободный участок» и нажми E"
	end
	local show = Hud.settings.hints and (not hasPlot or tut < Config.TUT_STEPS) and text ~= nil and not player:GetAttribute("Building")
	tutPanel.Visible = show
	-- сообщения показываем под подсказкой обучения, а не за ней
	toastHolder.Position = UDim2.new(0.5, -210, 0, show and 194 or 92)
	if show then
		tutNum.Text = tostring(hasPlot and tut + 1 or 1)
		tutText.Text = text
	end
end
player:GetAttributeChangedSignal("Tut"):Connect(function()
	updTut()
	local sc = tutPanel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = tutPanel
	sc.Scale = 1.15
	UI.tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end)
player:GetAttributeChangedSignal("TutText"):Connect(updTut)
player:GetAttributeChangedSignal("Building"):Connect(updTut)
player:GetAttributeChangedSignal("Plot"):Connect(updTut)
updTut()

RunService.RenderStepped:Connect(function()
	local target = player:GetAttribute("TutTarget")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local show = tutPanel.Visible and typeof(target) == "Vector3"
	arrowGui.Enabled = show
	beam.Enabled = show and root ~= nil
	if show then
		local bob = math.sin(os.clock() * 4) * 0.8
		arrowPart.CFrame = CFrame.new(target + Vector3.new(0, 5 + bob, 0))
		if root and att0.Parent ~= root then
			att0.Parent = root
		end
		-- луч не нужен, если уже рядом
		if root then
			beam.Enabled = (root.Position - target).Magnitude > 12
		end
	end
end)

-- ---------------- окно (отчёт, офлайн, запрос помощи) ----------------
function Hud.popup(title: string, lines: { string }, buttons: { { string } }?, cb: ((number) -> ())?)
	local blocker = UI.frame(gui, UDim2.fromScale(1, 1), nil, Color3.fromRGB(0, 20, 50), 0.5)
	blocker.ZIndex = 20
	local p = UI.panel(blocker, UDim2.new(0, 420, 0, 120 + #lines * 32), UDim2.new(0.5, -210, 0.5, -(60 + #lines * 16)))
	p.ZIndex = 21
	UI.text(p, title, UDim2.new(1, -30, 0, 40), UDim2.fromOffset(15, 14), C.deep)
	for i, l in ipairs(lines) do
		local t = UI.text(p, l, UDim2.new(1, -40, 0, 28), UDim2.fromOffset(20, 56 + (i - 1) * 32), C.ink)
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	local sc = Instance.new("UIScale")
	sc.Scale = 0.5
	sc.Parent = p
	UI.tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	local btns = buttons or { { "Отлично!" } }
	local w = (400 - 10 * (#btns - 1)) / #btns
	for i, b in ipairs(btns) do
		local color = b[2] == "no" and C.red or C.green
		UI.button(p, b[1], UDim2.fromOffset(w - 20, 46), UDim2.new(0, 20 + (i - 1) * (w + 10) - (i > 1 and 10 or 0), 1, -60), color, color:Lerp(Color3.new(0, 0, 0), 0.25), function()
			blocker:Destroy()
			if cb then
				cb(i)
			end
		end)
	end
end

Remotes.event("DayReport").OnClientEvent:Connect(function(r)
	local profit = r.earned - r.spent
	Hud.popup(("🌅 Итоги дня %d"):format(r.day), {
		("🚗 Помыто машин: %d"):format(r.cars),
		("💵 Заработано: %s"):format(UI.money(r.earned)),
		("🧾 Потрачено: %s"):format(UI.money(r.spent)),
		("👷 Зарплаты: %s"):format(UI.money(r.salary)),
		(profit >= 0 and "📈 Прибыль: %s" or "📉 Убыток: %s"):format(UI.money(math.abs(profit))),
		("⭐ Рейтинг: %.1f"):format(r.rating),
	})
	if r.fired then
		Hud.toast("Не хватило денег на зарплату — один работник ушёл", "bad")
	end
end)

Remotes.event("Offline").OnClientEvent:Connect(function(money, hours)
	Hud.popup("💤 Пока тебя не было", {
		("Мойка работала %.1f ч."):format(hours),
		("Заработано: %s"):format(UI.money(money)),
	})
end)

Remotes.event("HelpAsk").OnClientEvent:Connect(function(userId, name)
	Hud.popup("🧽 Просьба о помощи", { ("%s хочет помогать мыть машины"):format(name), "на твоей мойке. Разрешить?" }, { { "Разрешить" }, { "Отказать", "no" } }, function(i)
		Remotes.event("HelpAnswer"):FireServer(userId, i == 1)
	end)
end)

Remotes.event("Notify").OnClientEvent:Connect(function(text, kind)
	Hud.toast(text, kind)
end)
Remotes.event("Float").OnClientEvent:Connect(function(pos, text, color)
	float(pos, text, color)
	if string.find(text, "%$") then
		UI.play("coin")
	end
end)

function Hud.start()
	Lang.start()
end

return Hud
