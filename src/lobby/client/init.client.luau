-- Клиент ЛОББИ: музыка, снегопад, приветствие и меню ячейки.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
require(Shared.Lang).start() -- английский для игроков не из России
require(Shared.Fonts).start() -- единый шрифт Nunito (как Gagalin)
local Music = require(Shared.Music)
local Snowfall = require(Shared.Snowfall)
local UIKit = require(Shared.UIKit)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)
local LoadingScreen = require(Shared.LoadingScreen)
local Config = require(Shared.Config)
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

local padStateEvent = Remotes.event("PadState")
local padActionEvent = Remotes.event("PadAction")
local notifyEvent = Remotes.event("Notify")

Music.start()
local _ = Snowfall -- в доме снег не идёт
require(Shared.Aurora).start()

local gui = UIKit.screen("LobbyUI")
UIKit.musicButton(gui)

-- Заголовок
local lobbyTitle = UIKit.label({
	Size = UDim2.new(0, 520, 0, 50),
	Position = UDim2.new(0.5, 0, 0, 14),
	AnchorPoint = Vector2.new(0.5, 0),
	Text = "🎄 С наступающим Новым годом! 🎄",
	TextColor3 = UIKit.GOLD,
	Parent = gui,
})
lobbyTitle.TextStrokeTransparency = 0.3
UIKit.autoScale(lobbyTitle)

task.delay(1.5, function()
	UIKit.toast("Встань в ячейку, чтобы начать игру ❄", nil, 6)
end)

notifyEvent.OnClientEvent:Connect(function(text)
	UIKit.toast(text)
end)

-- ---------------- Меню ячейки ----------------
local panel = UIKit.panel({
	Name = "PadPanel",
	Size = UDim2.fromOffset(440, 210),
	Position = UDim2.new(0.5, 0, 1, -24),
	AnchorPoint = Vector2.new(0.5, 1),
	Visible = false,
	Parent = gui,
})
UIKit.autoScale(panel)

local title = UIKit.label({
	Size = UDim2.new(1, -20, 0, 36),
	Position = UDim2.fromOffset(10, 8),
	Text = "Ячейка",
	TextColor3 = UIKit.GOLD,
	Parent = panel,
})

local question = UIKit.label({
	Size = UDim2.new(1, -20, 0, 26),
	Position = UDim2.fromOffset(10, 46),
	Text = "Сколько вас будет?",
	Parent = panel,
})

local sizeRow = Util.new("Frame", {
	Size = UDim2.new(1, -20, 0, 50),
	Position = UDim2.fromOffset(10, 78),
	BackgroundTransparency = 1,
	Parent = panel,
})
Util.new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 10),
	Parent = sizeRow,
})

local status = UIKit.label({
	Size = UDim2.new(1, -20, 0, 26),
	Position = UDim2.fromOffset(10, 78),
	Text = "",
	TextColor3 = Color3.fromRGB(200, 230, 255),
	Parent = panel,
})

local sizeButtons = {}
local lastState: { [string]: any }? = nil

local function refreshButtons()
	if not lastState then
		return
	end
	for n, btn in pairs(sizeButtons) do
		local selected = lastState.size == n
		btn.BackgroundColor3 = selected and UIKit.GREEN or Color3.fromRGB(50, 70, 120)
	end
end

local maxParty = 4
for n = 1, maxParty do
	sizeButtons[n] = UIKit.button({
		Size = UDim2.fromOffset(72, 46),
		Text = n == 1 and "1 👤" or (tostring(n) .. " 👥"),
		BackgroundColor3 = Color3.fromRGB(50, 70, 120),
		LayoutOrder = n,
		Parent = sizeRow,
	}, function()
		padActionEvent:FireServer("size", n)
	end)
end

local bottomRow = Util.new("Frame", {
	Size = UDim2.new(1, -20, 0, 50),
	Position = UDim2.new(0, 10, 1, -58),
	BackgroundTransparency = 1,
	Parent = panel,
})
Util.new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 12),
	Parent = bottomRow,
})

-- список мест в команде: кто уже зашёл и кого ждём
local slotsRow = Util.new("Frame", {
	Size = UDim2.new(1, -20, 0, 34),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = panel,
})
Util.new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 6),
	Parent = slotsRow,
})
local slotLabels = {}
for i = 1, maxParty do
	slotLabels[i] = Util.new("TextLabel", {
		Size = UDim2.fromOffset(100, 30),
		BackgroundColor3 = Color3.fromRGB(35, 50, 90),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		LayoutOrder = i,
		Parent = slotsRow,
	})
	Util.new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = slotLabels[i] })
end

UIKit.button({
	Size = UDim2.fromOffset(150, 46),
	Text = "✖ Выйти",
	LayoutOrder = 2,
	Parent = bottomRow,
}, function()
	padActionEvent:FireServer("leave")
end)

-- ---------------- Ячейки сохранения (справа от меню ячейки) ----------------
local slotsFunc = Remotes.func("Slots")
local slotActionEvent = Remotes.event("SlotAction")

local slotsPanel = UIKit.panel({
	Name = "SavePanel",
	Size = UDim2.fromOffset(318, 300),
	Position = UDim2.new(0.5, 232, 1, -24),
	AnchorPoint = Vector2.new(0, 1),
	Visible = false,
	Parent = gui,
})
UIKit.autoScale(slotsPanel)
-- панель сохранений держится справа от меню ячейки при любом масштабе
local function placeSlots()
	slotsPanel.Position = UDim2.new(0.5, math.floor(232 * UIKit.screenScale()), 1, -24)
end
placeSlots()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placeSlots)
UIKit.label({
	Size = UDim2.new(1, -20, 0, 30),
	Position = UDim2.fromOffset(10, 8),
	Text = "💾 Ячейки сохранения",
	TextColor3 = UIKit.GOLD,
	Parent = slotsPanel,
})
local slotCards = {}
local pendingDelete: number? = nil
local refreshSlots: () -> ()

local function ago(t: number): string
	if not t or t <= 0 then
		return ""
	end
	local d = os.time() - t
	if d < 60 then
		return "только что"
	elseif d < 3600 then
		return ("%d мин назад"):format(d // 60)
	elseif d < 86400 then
		return ("%d ч назад"):format(d // 3600)
	end
	return ("%d дн назад"):format(d // 86400)
end

for i = 1, 3 do
	local card = Util.new("TextButton", {
		Size = UDim2.new(1, -20, 0, 78),
		Position = UDim2.fromOffset(10, 44 + (i - 1) * 84),
		BackgroundColor3 = Color3.fromRGB(35, 50, 90),
		AutoButtonColor = true,
		Text = "",
		Parent = slotsPanel,
	})
	UIKit.corner(card, 10)
	local stroke = UIKit.stroke(card, UIKit.GOLD, 3)
	local head = UIKit.label({
		Size = UDim2.new(1, -60, 0, 24),
		Position = UDim2.fromOffset(10, 4),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local lines = {}
	for k = 1, 3 do
		lines[k] = Util.new("TextLabel", {
			Size = UDim2.new(1, -20, 0, 15),
			Position = UDim2.fromOffset(10, 13 + k * 15),
			BackgroundTransparency = 1,
			Text = "",
			Font = Enum.Font.GothamMedium,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(200, 220, 255),
			Parent = card,
		})
	end
	local del = UIKit.button({
		Size = UDim2.fromOffset(40, 30),
		Position = UDim2.new(1, -46, 0, 4),
		Text = "🗑",
		BackgroundColor3 = Color3.fromRGB(90, 40, 50),
		Parent = card,
	}, function()
		if pendingDelete == i then
			pendingDelete = nil
			slotActionEvent:FireServer("delete", i)
			UIKit.toast(("Ячейка %d очищена"):format(i))
		else
			pendingDelete = i
			UIKit.toast("Нажми 🗑 ещё раз, чтобы удалить сохранение")
			task.delay(3, function()
				if pendingDelete == i then
					pendingDelete = nil
					refreshSlots()
				end
			end)
		end
		refreshSlots()
	end)
	card.Activated:Connect(function()
		slotActionEvent:FireServer("select", i)
	end)
	slotCards[i] = { card = card, stroke = stroke, head = head, lines = lines, del = del }
end

local slotData: any = nil
refreshSlots = function()
	if not slotData then
		return
	end
	for i, c in ipairs(slotCards) do
		local s = slotData.slots[i]
		local sel = slotData.selected == i
		c.stroke.Transparency = sel and 0 or 1
		c.card.BackgroundColor3 = sel and Color3.fromRGB(45, 75, 130) or Color3.fromRGB(35, 50, 90)
		c.head.Text = ("Ячейка %d%s"):format(i, sel and "  ✔" or "")
		c.del.Visible = s and not s.empty
		c.del.BackgroundColor3 = pendingDelete == i and UIKit.ACCENT or Color3.fromRGB(90, 40, 50)
		if not s or s.empty then
			c.lines[1].Text = "Пусто — новая игра ❄"
			c.lines[2].Text = ""
			c.lines[3].Text = ""
		else
			local sh = Config.Shovels[s.shovel] or Config.Shovels[1]
			c.lines[1].Text = ("💰 %s  •  🧹 %s"):format(Util.format(s.coins), sh.Name)
			c.lines[2].Text = ("▦ %d/%d  •  ⬆ %d/17  •  🎁 %d/%d  •  🏆 %d"):format(s.done, Config.TOTAL_SQUARES, s.ups, s.eggs or 0, #Config.Eggs, s.wins)
			c.lines[3].Text = "🕒 " .. ago(s.t)
		end
	end
end

local function loadSlots()
	local ok, data = pcall(function()
		return slotsFunc:InvokeServer()
	end)
	if ok and data then
		slotData = data
		refreshSlots()
	end
end
slotActionEvent.OnClientEvent:Connect(loadSlots)

-- ---------------- Экран перехода в приватную игру ----------------
local transition: any = nil
local function showTransition(state)
	if transition then
		return
	end
	local names = state.names or { Players.LocalPlayer.DisplayName }
	transition = LoadingScreen.create("🏔 Горный курорт", ("Приватный сервер • 💾 Ячейка сохранения %d"):format(state.slot or 1), names)
	pcall(function()
		TeleportService:SetTeleportGui(transition.gui)
	end)
	transition.gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local scr = transition
	task.spawn(function()
		LoadingScreen.run(scr, 4.5, function()
			return false
		end, { "Бронируем приватный сервер…", "Собираем команду…", "Садимся в гондолу…", "Летим в горы…" })
	end)
end
local function hideTransition()
	if transition then
		transition.fadeOut()
		transition = nil
	end
end

padStateEvent.OnClientEvent:Connect(function(state)
	lastState = state
	if not state then
		panel.Visible = false
		slotsPanel.Visible = false
		hideTransition()
		return
	end
	if state.teleporting then
		showTransition(state)
	end
	if not slotsPanel.Visible then
		loadSlots()
	end
	slotsPanel.Visible = true
	panel.Visible = true
	title.Text = ("Ячейка %d%s"):format(state.pad, state.isOwner and "  👑" or "")

	-- кнопки выбора количества — только у хозяина и только до старта отсчёта
	local canChoose = state.isOwner and not state.countdown and not state.teleporting
	sizeRow.Visible = canChoose
	question.Visible = canChoose
	-- места команды: ✔ имя — уже в ячейке, ⏳ — ждём игрока
	local waitSlots = state.size and state.size > 1
	slotsRow.Visible = waitSlots and true or false
	if waitSlots then
		for i, lbl in ipairs(slotLabels) do
			lbl.Visible = i <= state.size
			local name = state.names and state.names[i]
			lbl.Text = name and ("✔ " .. name) or "⏳ ожидание…"
			lbl.BackgroundColor3 = name and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(35, 50, 90)
		end
	end
	for n, btn in pairs(sizeButtons) do
		btn.Visible = n <= (state.max or maxParty)
	end

	if state.teleporting then
		status.Text = "Летим в горы! ✈"
	elseif state.countdown then
		status.Text = ("Старт через %d…"):format(state.countdown)
	elseif state.size then
		if state.count < state.size then
			status.Text = ("⏳ Ожидание игроков %d / %d — зови друзей в эту ячейку!"):format(state.count, state.size)
		else
			status.Text = ("Игроков %d / %d"):format(state.count, state.size)
		end
	else
		status.Text = state.isOwner and "" or "Хозяин выбирает число игроков…"
	end
	-- статус показываем под кнопками выбора, если они видны
	local y = canChoose and 128 or 78
	status.Position = UDim2.fromOffset(10, y)
	slotsRow.Position = UDim2.fromOffset(10, y + 36)
	local extra = waitSlots and 40 or 0
	panel.Size = UDim2.fromOffset(440, (canChoose and 220 or 170) + extra)
	refreshButtons()
end)

-- ---------------- Паровозик вокруг ёлки ----------------
task.spawn(function()
	local RunService = game:GetService("RunService")
	local lobby = workspace:WaitForChild("Lobby")
	local train = lobby:WaitForChild("Train", 30)
	if not train then
		return
	end
	local cx, cz, R = train:GetAttribute("CenterX"), train:GetAttribute("CenterZ"), train:GetAttribute("Radius")
	local cars = {}
	for _, car in ipairs(train:GetChildren()) do
		if car:IsA("Model") and car.PrimaryPart then
			table.insert(cars, car)
		end
	end
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.35
		for _, car in ipairs(cars) do
			local a = angle - (car:GetAttribute("Order") or 0) * 0.23
			local p = Vector3.new(cx + math.cos(a) * R, 1.6, cz + math.sin(a) * R)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			car:PivotTo(CFrame.lookAt(p, p + tangent))
		end
	end)
end)
