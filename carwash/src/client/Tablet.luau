-- Планшет: достаётся снизу с разворотом, фон плавно размывается.
-- Разделы: Магазин, Боксы и стены, Персонал, Цены и запасы, Статистика, Реклама, Инструмент и форма.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local Art = require(script.Parent.Art)
local Bought = require(script.Parent.Bought)
local Hints = require(script.Parent.Hints)
local C = UI.C

local Tablet = {}
Tablet.focus = nil :: string?

local player = Players.LocalPlayer
local gui = UI.gui

local ICONS = Art.ICONS

local function json(attr: string, default: any): any
	local raw = player:GetAttribute(attr)
	if type(raw) ~= "string" then
		return default
	end
	local ok, v = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return ok and v or default
end

-- ---------------- корпус планшета ----------------
local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting

local dim = UI.frame(gui, UDim2.fromScale(1, 1), nil, Color3.fromRGB(0, 25, 60), 1)
dim.Visible = false
dim.ZIndex = 10
dim.Active = true

local body = UI.frame(dim, UDim2.new(0, 880, 0, 540), UDim2.new(0.5, 0, 0.5, 0), Color3.fromRGB(25, 30, 40))
body.AnchorPoint = Vector2.new(0.5, 0.5)
body.ZIndex = 11
UI.corner(body, 34)
UI.stroke(body, Color3.fromRGB(80, 90, 110), 4, 0)
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(880, 540)
sizeLimit.Parent = body
local scale = Instance.new("UIScale")
scale.Parent = body
-- камера и кнопка «домой» на корпусе
local cam = UI.frame(body, UDim2.fromOffset(10, 10), UDim2.new(0.5, -5, 0, 8), Color3.fromRGB(60, 70, 90))
UI.corner(cam, 5)

local screen = UI.frame(body, UDim2.new(1, -36, 1, -36), UDim2.fromOffset(18, 18), C.white)
screen.ClipsDescendants = true
UI.corner(screen, 20)
UI.grad(screen, Color3.fromRGB(230, 248, 255), Color3.fromRGB(190, 230, 255), 90)

-- верхняя строка экрана
local status = UI.frame(screen, UDim2.new(1, 0, 0, 46), nil, C.blue)
UI.grad(status, C.sky, C.blue, 0)
local title = UI.text(status, "💧 My Car Wash", UDim2.new(0, 300, 0, 30), UDim2.fromOffset(16, 8), C.white)
title.TextXAlignment = Enum.TextXAlignment.Left
local moneyLbl = UI.text(status, "", UDim2.new(0, 200, 0, 28), UDim2.new(1, -260, 0, 9), C.white)
moneyLbl.TextXAlignment = Enum.TextXAlignment.Right
local closeBtn = UI.button(status, "X", UDim2.fromOffset(36, 34), UDim2.new(1, -46, 0, 6), C.red, Color3.fromRGB(190, 40, 60), function()
	Tablet.close()
end)
local _ = closeBtn

-- вкладки слева
local tabs = UI.frame(screen, UDim2.new(0, 170, 1, -58), UDim2.fromOffset(8, 52), C.white, 1)
UI.list(tabs, 6)
local content = UI.frame(screen, UDim2.new(1, -194, 1, -60), UDim2.fromOffset(186, 52), C.white, 1)

local function scroller(): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Size = UDim2.fromScale(1, 1)
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 8
	s.ScrollBarImageColor3 = C.blue
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	s.Parent = content
	UI.pad(s, 6)
	return s
end

local function clear()
	for _, c in ipairs(content:GetChildren()) do
		c:Destroy()
	end
end

local function msg(ok: boolean, text: string?)
	if text then
		Hud.toast(text, ok and "good" or "bad")
	end
end

local function shop(action: string, a: any, b: any)
	local ok, text = Remotes.func("Shop"):InvokeServer(action, a, b)
	if ok and action == "item" then
		Bought.show(a, Config.Items[a].Price)
	elseif ok and action == "bay" then
		Bought.show("bay", Config.BAY_PRICES[a])
	elseif ok and action == "tool" then
		Bought.show("water", Config.Tools[player:GetAttribute("Tool") or 1].Price, "⬆️")
	else
		msg(ok, text)
	end
	if not ok then
		-- не хватило денег: планшет качает головой
		for k = 1, 6 do
			body.Rotation = (k % 2 == 0 and 1 or -1) * (7 - k) * 0.5
			task.wait(0.04)
		end
		body.Rotation = 0
	end
	return ok
end

local function biz(action: string, a: any, b: any)
	local ok, text = Remotes.func("Biz"):InvokeServer(action, a, b)
	if ok and action == "hire" then
		Bought.show(a, Config.Staff[a].Hire)
	else
		msg(ok, text)
	end
	return ok
end

-- карточка товара
local function card(parent: Instance, icon: string, name: string, desc: string, price: string, locked: string?, btnText: string, c1: Color3?, onBuy: (() -> ())?, item: string?): Frame
	local f = UI.frame(parent, UDim2.fromOffset(200, 190), nil, C.white, 0.05)
	UI.corner(f, 16)
	UI.stroke(f, Color3.fromRGB(170, 215, 245), 2, 0)
	local ic = UI.frame(f, UDim2.fromOffset(60, 60), UDim2.new(0.5, -30, 0, 8), C.white)
	UI.corner(ic, 30)
	UI.grad(ic, C.aqua, C.sky, 90)
	if item then
		-- вместо значка — сам предмет, как он будет стоять на мойке
		ic.Size = UDim2.fromOffset(88, 84)
		ic.Position = UDim2.new(0.5, -44, 0, 4)
		Art.item(ic, item, UDim2.fromScale(1, 1), nil)
	else
		UI.text(ic, icon, UDim2.new(1, -12, 1, -12), UDim2.fromOffset(6, 6), C.white)
	end
	local y = item and 20 or 0
	UI.text(f, name, UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 70 + y), C.deep)
	local d = UI.text(f, desc, UDim2.new(1, -16, 0, 40 - y / 2), UDim2.fromOffset(8, 92 + y), Color3.fromRGB(70, 95, 130), UI.FONT2)
	d.TextWrapped = true
	if locked then
		local l = UI.text(f, locked, UDim2.new(1, -16, 0, 40), UDim2.new(0, 8, 1, -48), C.grey)
		l.BackgroundTransparency = 0
		l.BackgroundColor3 = Color3.fromRGB(225, 232, 240)
		UI.corner(l, 12)
	else
		UI.button(f, btnText .. "  " .. price, UDim2.new(1, -16, 0, 40), UDim2.new(0, 8, 1, -48), c1 or C.green, (c1 or C.green):Lerp(Color3.new(0, 0, 0), 0.25), onBuy)
	end
	return f
end

local function grid(s: ScrollingFrame)
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(200, 190)
	g.CellPadding = UDim2.fromOffset(10, 10)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = s
end

local function header(parent: Instance, text: string, order: number?): TextLabel
	local t = UI.text(parent, text, UDim2.new(1, -10, 0, 30), nil, C.deep)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.LayoutOrder = order or 0
	return t
end

local lvl = function(): number
	return player:GetAttribute("Level") or 1
end

-- ---------------- разделы ----------------
local Pages = {}
local current = "shop"
local shopCat = "equip"

Pages.shop = function()
	local top = UI.frame(content, UDim2.new(1, 0, 0, 40), nil, C.white, 1)
	UI.list(top, 8, true)
	local cats = { { "equip", "🔧 Оборудование" }, { "decor", "🌴 Декор" }, { "supply", "📦 Запасы" }, { "climate", "❄️ Климат" }, { "staff", "📋 Стенды" } }
	for _, c in ipairs(cats) do
		local on = shopCat == c[1]
		UI.button(top, c[2], UDim2.fromOffset(120, 36), nil, on and C.sky or C.grey, on and C.blue or Color3.fromRGB(120, 135, 160), function()
			shopCat = c[1]
			Tablet.show("shop")
		end)
	end
	local s = scroller()
	s.Size = UDim2.new(1, 0, 1, -46)
	s.Position = UDim2.fromOffset(0, 46)
	grid(s)
	for i, id in ipairs(Config.ItemOrder) do
		local it = Config.Items[id]
		if it.Cat == shopCat then
			local locked = lvl() < (it.Level or 1) and ("🔒 Уровень %d"):format(it.Level) or nil
			local f = card(s, ICONS[id] or "📦", it.Name, it.Desc, UI.money(it.Price), locked, "Купить", nil, function()
				shop("item", id)
			end, id)
			f.LayoutOrder = i
			-- нужное сейчас — в золотой рамке и с рукой-указателем
			if Tablet.focus == id or table.find(Hints.wanted, id) then
				local st = f:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color = C.gold
					st.Thickness = 5
				end
				if Tablet.focus == id or Hints.wanted[1] == id then
					Art.hand(f, UDim2.new(1, -62, 1, -52))
				end
			end
		end
	end
end

Pages.bays = function()
	local s = scroller()
	UI.list(s, 8)
	local bays = player:GetAttribute("Bays") or 1
	header(s, "🏗 Боксы мойки", 0)
	local row = UI.frame(s, UDim2.new(1, -10, 0, 110), nil, C.white, 1)
	row.LayoutOrder = 1
	UI.list(row, 8, true)
	for k = 1, Config.BAYS do
		local f = UI.frame(row, UDim2.fromOffset(102, 106), nil, C.white, 0.05)
		UI.corner(f, 14)
		UI.text(f, ("Бокс %d"):format(k), UDim2.new(1, -8, 0, 24), UDim2.fromOffset(4, 6), C.deep)
		if k <= bays then
			UI.text(f, "✅", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 36), C.green)
		elseif k == bays + 1 then
			UI.button(f, UI.money(Config.BAY_PRICES[k]), UDim2.new(1, -12, 0, 44), UDim2.new(0, 6, 1, -52), C.green, Color3.fromRGB(30, 160, 90), function()
				if shop("bay", k) then
					Tablet.show("bays")
				end
			end)
		else
			UI.text(f, "🔒\nсначала предыдущий", UDim2.new(1, -8, 0, 56), UDim2.fromOffset(4, 40), C.grey)
		end
	end
	-- автомойка-портал
	local auto = json("Auto", {})
	local aRow = UI.frame(s, UDim2.new(1, -10, 0, 52), nil, C.white, 0.1)
	aRow.LayoutOrder = 1
	UI.corner(aRow, 12)
	local aT = UI.text(aRow, ("🤖 Автомойка-портал — %s"):format(UI.money(Config.AUTOWASH_PRICE)), UDim2.new(0, 250, 1, -12), UDim2.fromOffset(10, 6), C.ink)
	aT.TextXAlignment = Enum.TextXAlignment.Left
	if lvl() < Config.AUTOWASH_LEVEL then
		UI.text(aRow, ("🔒 Уровень %d"):format(Config.AUTOWASH_LEVEL), UDim2.fromOffset(200, 30), UDim2.new(1, -212, 0, 11), C.grey)
	else
		local x = 266
		for k = 1, bays do
			local has = auto[tostring(k)]
			UI.button(aRow, has and ("✅ %d"):format(k) or ("Бокс %d"):format(k), UDim2.fromOffset(64, 38), UDim2.fromOffset(x, 7), has and C.green or C.sky, has and Color3.fromRGB(30, 160, 90) or C.blue, function()
				if not has and biz("autowash", k) then
					Tablet.show("bays")
				end
			end)
			x += 70
		end
	end
	local aTip = UI.text(s, "Автомойка сама моет машины в боксе — оборудование не нужно.", UDim2.new(1, -10, 0, 22), nil, Color3.fromRGB(70, 95, 130), UI.FONT2)
	aTip.LayoutOrder = 1
	if bays > 1 then
		header(s, "🧱 Стены между боксами", 2)
	end
	local walls = json("Walls", {})
	for sIdx = 2, bays do
		local r = UI.frame(s, UDim2.new(1, -10, 0, 50), nil, C.white, 0.1)
		r.LayoutOrder = 2 + sIdx
		UI.corner(r, 12)
		local name = ("Между боксами %d и %d"):format(sIdx - 1, sIdx)
		local have = walls[tostring(sIdx)]
		local t = UI.text(r, name, UDim2.new(0, 200, 1, -14), UDim2.fromOffset(10, 7), C.ink)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local x = 214
		for _, w in ipairs(Config.Walls) do
			local on = have == w.Id
			UI.button(r, (on and "✓ " or "") .. w.Name .. (on and "" or (" " .. UI.money(w.Price))), UDim2.fromOffset(122, 38), UDim2.fromOffset(x, 6), on and C.green or C.sky, on and Color3.fromRGB(30, 160, 90) or C.blue, function()
				if not on and biz("wall", sIdx, w.Id) then
					Tablet.show("bays")
				end
			end)
			x += 128
		end
		if have then
			UI.button(r, "X", UDim2.fromOffset(38, 38), UDim2.fromOffset(x, 6), C.red, Color3.fromRGB(190, 40, 60), function()
				biz("wall", sIdx, "")
				Tablet.show("bays")
			end)
		end
	end
end

Pages.staff = function()
	local s = scroller()
	grid(s)
	local staff = json("Staff", {})
	for i, id in ipairs(Config.StaffOrder) do
		local c = Config.Staff[id]
		local st = staff[id] or { n = 0, lv = 1 }
		local locked = lvl() < c.Level and ("🔒 Уровень %d"):format(c.Level) or nil
		local f = card(s, ICONS[id], c.Name .. (st.n > 0 and (" ×%d"):format(st.n) or ""), c.Desc .. ("\nЗарплата $%d/день"):format(c.Salary), UI.money(c.Hire), locked, "Нанять", nil, function()
			if biz("hire", id) then
				Tablet.show("staff")
			end
		end)
		f.LayoutOrder = i
		if st.n > 0 and not locked then
			f.Size = UDim2.fromOffset(200, 190)
			local lvT = UI.text(f, ("Ур. %d"):format(st.lv), UDim2.fromOffset(50, 20), UDim2.fromOffset(6, 6), C.blue)
			local _ = lvT
			UI.button(f, "📈", UDim2.fromOffset(36, 32), UDim2.new(1, -84, 0, 6), C.gold, C.orange, function()
				if biz("train", id) then
					Tablet.show("staff")
				end
			end)
			UI.button(f, "X", UDim2.fromOffset(36, 32), UDim2.new(1, -42, 0, 6), C.red, Color3.fromRGB(190, 40, 60), function()
				biz("fire", id)
				Tablet.show("staff")
			end)
		end
	end
end

Pages.prices = function()
	local s = scroller()
	UI.list(s, 10)
	local prices = json("Prices", { wash = 20, wax = 15 })
	local stock = json("Stock", { Water = 0, Shampoo = 0, Wax = 0 })
	header(s, "💲 Цены на услуги", 0)
	for i, key in ipairs({ "wash", "wax" }) do
		local sv = Config.Services[key]
		local r = UI.frame(s, UDim2.new(1, -10, 0, 56), nil, C.white, 0.1)
		r.LayoutOrder = i
		UI.corner(r, 12)
		local t = UI.text(r, ("%s (обычно %s)"):format(sv.Name, UI.money(sv.Normal)), UDim2.new(0, 260, 1, -16), UDim2.fromOffset(12, 8), C.ink)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local val = UI.text(r, UI.money(prices[key] or sv.Normal), UDim2.fromOffset(90, 36), UDim2.fromOffset(380, 10), C.deep)
		local function change(dv: number)
			local nv = math.clamp((prices[key] or sv.Normal) + dv, sv.Min, sv.Max)
			prices[key] = nv
			val.Text = UI.money(nv)
			shop("price", key, nv)
		end
		UI.button(r, "−5", UDim2.fromOffset(46, 38), UDim2.fromOffset(280, 9), C.sky, C.blue, function()
			change(-5)
		end)
		UI.button(r, "−1", UDim2.fromOffset(40, 38), UDim2.fromOffset(332, 9), C.sky, C.blue, function()
			change(-1)
		end)
		UI.button(r, "+1", UDim2.fromOffset(40, 38), UDim2.fromOffset(476, 9), C.sky, C.blue, function()
			change(1)
		end)
		UI.button(r, "+5", UDim2.fromOffset(46, 38), UDim2.fromOffset(522, 9), C.sky, C.blue, function()
			change(5)
		end)
	end
	local tip = UI.text(s, "Дорого — меньше клиентов и хуже отзывы. Дёшево — больше клиентов, но меньше прибыль.", UDim2.new(1, -10, 0, 36), nil, Color3.fromRGB(70, 95, 130), UI.FONT2)
	tip.LayoutOrder = 3
	tip.TextWrapped = true
	header(s, "📦 Запасы на складе", 4)
	local rows = { { "Water", "💧 Вода", "water_box" }, { "Shampoo", "🧴 Шампунь", "shampoo_box" }, { "Wax", "🕯️ Воск", "wax_box" } }
	for i, r0 in ipairs(rows) do
		local key, name, item = r0[1], r0[2], r0[3]
		local it = Config.Items[item]
		local r = UI.frame(s, UDim2.new(1, -10, 0, 56), nil, C.white, 0.1)
		r.LayoutOrder = 4 + i
		UI.corner(r, 12)
		local n = stock[key] or 0
		local t = UI.text(r, ("%s: %d"):format(name, n), UDim2.new(0, 250, 1, -16), UDim2.fromOffset(12, 8), n < 10 and C.red or C.ink)
		t.TextXAlignment = Enum.TextXAlignment.Left
		if lvl() >= (it.Level or 1) then
			UI.button(r, ("Заказать %s — %s"):format(it.Name, UI.money(it.Price)), UDim2.fromOffset(300, 40), UDim2.new(1, -312, 0, 8), C.green, Color3.fromRGB(30, 160, 90), function()
				shop("item", item)
			end)
		else
			UI.text(r, ("🔒 Уровень %d"):format(it.Level), UDim2.fromOffset(200, 30), UDim2.new(1, -212, 0, 13), C.grey)
		end
	end
	local tip2 = UI.text(s, "Заказ приезжает коробкой на площадку доставки — распакуй её. Менеджер заказывает сам.", UDim2.new(1, -10, 0, 36), nil, Color3.fromRGB(70, 95, 130), UI.FONT2)
	tip2.LayoutOrder = 9
	tip2.TextWrapped = true
end

Pages.stats = function()
	local s = scroller()
	UI.list(s, 8)
	local rating = player:GetAttribute("Rating") or 0
	local stars = string.rep("★", math.floor(rating + 0.25)) .. string.rep("☆", 5 - math.floor(rating + 0.25))
	local big = UI.text(s, ("%s  %.1f"):format(stars, rating), UDim2.new(1, -10, 0, 44), nil, C.gold)
	big.LayoutOrder = 0
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = C.deep
	st.Parent = big
	local statsBox = UI.frame(s, UDim2.new(1, -10, 0, 80), nil, C.white, 0.1)
	statsBox.LayoutOrder = 1
	UI.corner(statsBox, 12)
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.new(0.33, -6, 0, 34)
	g.CellPadding = UDim2.fromOffset(6, 6)
	g.Parent = statsBox
	UI.pad(statsBox, 4)
	local fields = {
		("👍 Лайки: %d"):format(player:GetAttribute("Likes") or 0),
		("⭐ Уровень: %d"):format(lvl()),
		("📅 День: %d"):format(workspace:GetAttribute("Day") or 1),
		("📦 Боксов: %d"):format(player:GetAttribute("Bays") or 1),
		("🔧 Инструмент: %d"):format(player:GetAttribute("Tool") or 1),
		("💵 %s"):format(UI.money(player:GetAttribute("Money") or 0)),
	}
	for _, f in ipairs(fields) do
		UI.text(statsBox, f, UDim2.new(), nil, C.ink)
	end
	header(s, "💬 Отзывы клиентов", 2)
	local reviews = json("Reviews", {})
	if #reviews == 0 then
		local t = UI.text(s, "Пока отзывов нет — помой первую машину!", UDim2.new(1, -10, 0, 30), nil, C.grey)
		t.LayoutOrder = 3
	end
	for i, r in ipairs(reviews) do
		local f = UI.frame(s, UDim2.new(1, -10, 0, 50), nil, C.white, 0.05)
		f.LayoutOrder = 3 + i
		UI.corner(f, 12)
		local full = math.floor(r.s)
		local half = r.s - full >= 0.5
		local starT = UI.text(f, string.rep("★", full) .. (half and "½" or ""), UDim2.fromOffset(110, 26), UDim2.fromOffset(10, 12), r.s >= 4 and C.gold or r.s >= 3 and C.orange or C.red)
		starT.TextXAlignment = Enum.TextXAlignment.Left
		local t = UI.text(f, r.t, UDim2.new(1, -220, 1, -12), UDim2.fromOffset(124, 6), C.ink, UI.FONT2)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextWrapped = true
		UI.text(f, ("день %d"):format(r.d or 1), UDim2.fromOffset(80, 20), UDim2.new(1, -90, 0.5, -10), C.grey)
	end
end

Pages.ads = function()
	local s = scroller()
	grid(s)
	local untilT = player:GetAttribute("AdUntil") or 0
	local left = untilT - os.time()
	for i, ad in ipairs(Config.Ads) do
		local icon = i == 1 and "📄" or i == 2 and "📢" or "📻"
		local locked = left > 0 and ("Идёт реклама: %d мин"):format(math.ceil(left / 60)) or nil
		local f = card(s, icon, ad.Name, ("Клиентов ×%.1f на %d мин."):format(ad.Boost, ad.Minutes), UI.money(ad.Price), locked, "Запустить", C.orange, function()
			if biz("ad", i) then
				Tablet.show("ads")
			end
		end)
		f.LayoutOrder = i
	end
end

local UNIFORMS = {
	{ "Без формы", 1, Color3.fromRGB(200, 200, 200) },
	{ "Бирюзовая", 2, Color3.fromRGB(30, 190, 200) },
	{ "Синяя", 4, Color3.fromRGB(30, 100, 220) },
	{ "Оранжевая", 6, Color3.fromRGB(255, 140, 30) },
	{ "Золотая", 10, Color3.fromRGB(255, 205, 60) },
}

Pages.tools = function()
	local s = scroller()
	UI.list(s, 8)
	header(s, "🔫 Инструмент для мойки", 0)
	local tool = player:GetAttribute("Tool") or 1
	local row = UI.frame(s, UDim2.new(1, -10, 0, 196), nil, C.white, 1)
	row.LayoutOrder = 1
	UI.list(row, 8, true)
	for i, t in ipairs(Config.Tools) do
		local have = i <= tool
		local nextOne = i == tool + 1
		local locked = (not have and not nextOne) and "🔒 Сначала предыдущий" or (have and "✅ Есть" or nil)
		local f = card(row, i == 1 and "🚿" or i == 2 and "💦" or i == 3 and "🔫" or "🌊", t.Name, ("Скорость ×%.1f, широкая струя"):format(t.Speed), UI.money(t.Price), locked, "Купить", nil, function()
			if shop("tool") then
				Tablet.show("tools")
			end
		end)
		f.Size = UDim2.fromOffset(152, 190)
	end
	header(s, "👕 Форма", 2)
	local row2 = UI.frame(s, UDim2.new(1, -10, 0, 120), nil, C.white, 1)
	row2.LayoutOrder = 3
	UI.list(row2, 8, true)
	local cur = player:GetAttribute("Uniform") or 1
	for i, u in ipairs(UNIFORMS) do
		local f = UI.frame(row2, UDim2.fromOffset(118, 116), nil, C.white, 0.05)
		UI.corner(f, 14)
		local sw = UI.frame(f, UDim2.fromOffset(44, 44), UDim2.new(0.5, -22, 0, 8), u[3])
		UI.corner(sw, 22)
		UI.stroke(sw, C.white, 3)
		UI.text(f, u[1], UDim2.new(1, -8, 0, 20), UDim2.fromOffset(4, 54), C.deep)
		if lvl() < u[2] then
			UI.text(f, ("🔒 Ур. %d"):format(u[2]), UDim2.new(1, -8, 0, 26), UDim2.new(0, 4, 1, -32), C.grey)
		elseif cur == i then
			UI.text(f, "✅ Надета", UDim2.new(1, -8, 0, 26), UDim2.new(0, 4, 1, -32), C.green)
		else
			UI.button(f, "Надеть", UDim2.new(1, -12, 0, 32), UDim2.new(0, 6, 1, -38), C.sky, C.blue, function()
				biz("uniform", i)
				task.delay(0.3, function()
					Tablet.show("tools")
				end)
			end)
		end
	end
end

local TABS = {
	{ "shop", "🛒 Магазин" },
	{ "bays", "🏗 Боксы" },
	{ "staff", "👷 Персонал" },
	{ "prices", "💲 Цены и запасы" },
	{ "stats", "📊 Статистика" },
	{ "ads", "📣 Реклама" },
	{ "tools", "🔧 Инструмент" },
}
local tabButtons: { [string]: TextButton } = {}
for i, t in ipairs(TABS) do
	local b = UI.button(tabs, t[2], UDim2.new(1, 0, 0, 52), nil, C.sky, C.blue, function()
		Tablet.show(t[1])
	end)
	b.Parent.LayoutOrder = i
	tabButtons[t[1]] = b
end

function Tablet.show(page: string)
	current = page
	clear()
	for id, b in pairs(tabButtons) do
		if id == page then
			UI.setButtonColors(b, C.aqua, C.teal)
		else
			UI.setButtonColors(b, C.sky, C.blue)
		end
	end
	if Pages[page] then
		Pages[page]()
	end
end

-- ---------------- открытие / закрытие ----------------
Tablet.isOpen = false
local busy = false

local function fitScale()
	local vs = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(1, vs.X / 940, vs.Y / 600)
end

function Tablet.open()
	if Tablet.isOpen or busy then
		return
	end
	if not player:GetAttribute("Plot") then
		Hud.toast("Сначала займи участок — подойди к синей вывеске", "bad")
		return
	end
	busy = true
	Tablet.isOpen = true
	fitScale()
	-- открываем сразу там, где лежит нужное
	if #Hints.wanted > 0 then
		current, shopCat = "shop", Config.Items[Hints.wanted[1]].Cat
	end
	Tablet.show(current)
	dim.Visible = true
	dim.BackgroundTransparency = 1
	blur.Enabled = true
	blur.Size = 0
	-- планшет «выезжает» снизу и разворачивается к игроку
	body.Position = UDim2.new(0.5, 0, 1.6, 0)
	body.Rotation = -28
	UI.play("ping")
	UI.tween(blur, 0.45, { Size = 18 })
	UI.tween(dim, 0.45, { BackgroundTransparency = 0.55 })
	UI.tween(body, 0.55, { Position = UDim2.new(0.5, 0, 0.5, 0), Rotation = 0 }, Enum.EasingStyle.Back)
	task.delay(0.55, function()
		busy = false
	end)
end

function Tablet.close()
	if not Tablet.isOpen or busy then
		return
	end
	busy = true
	UI.tween(blur, 0.35, { Size = 0 })
	UI.tween(dim, 0.35, { BackgroundTransparency = 1 })
	UI.tween(body, 0.4, { Position = UDim2.new(0.5, 0, 1.6, 0), Rotation = 20 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.4, function()
		dim.Visible = false
		blur.Enabled = false
		Tablet.isOpen = false
		Tablet.focus = nil
		busy = false
	end)
end

-- открыть магазин на нужном предмете (например, кондиционер после замера)
function Tablet.openItem(id: string)
	local it = Config.Items[id]
	if not it then
		return
	end
	Tablet.focus = id
	current, shopCat = "shop", it.Cat
	if Tablet.isOpen then
		Tablet.show("shop")
	else
		Tablet.open()
	end
end

function Tablet.toggle()
	if Tablet.isOpen then
		Tablet.close()
	else
		Tablet.open()
	end
end

local function updMoney()
	moneyLbl.Text = UI.money(player:GetAttribute("Money") or 0)
end
player:GetAttributeChangedSignal("Money"):Connect(updMoney)
updMoney()

-- живое обновление открытой страницы
for _, attr in ipairs({ "Stock", "Staff", "Reviews", "Level", "Bays", "Auto", "Walls" }) do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if Tablet.isOpen and not busy and (current == "prices" or current == "staff" or current == "stats" or current == "bays") then
			local sc = content:FindFirstChildOfClass("ScrollingFrame")
			local pos = sc and sc.CanvasPosition
			Tablet.show(current)
			local sc2 = content:FindFirstChildOfClass("ScrollingFrame")
			if sc2 and pos then
				sc2.CanvasPosition = pos
			end
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == Enum.KeyCode.Escape and Tablet.isOpen then
		Tablet.close()
	end
end)

function Tablet.start()
	Hud.onTablet = Tablet.toggle
	Hints.onTablet = function()
		return Tablet.isOpen
	end
end

return Tablet
