-- Клиент ЛОББИ: музыка, снегопад, приветствие и меню ячейки.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Music = require(Shared.Music)
local Snowfall = require(Shared.Snowfall)
local UIKit = require(Shared.UIKit)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local padStateEvent = Remotes.event("PadState")
local padActionEvent = Remotes.event("PadAction")
local notifyEvent = Remotes.event("Notify")

Music.start()
Snowfall.start(280)

local gui = UIKit.screen("LobbyUI")
UIKit.musicButton(gui)

-- Заголовок
UIKit.label({
	Size = UDim2.new(0, 520, 0, 50),
	Position = UDim2.new(0.5, 0, 0, 14),
	AnchorPoint = Vector2.new(0.5, 0),
	Text = "🎄 С наступающим Новым годом! 🎄",
	TextColor3 = UIKit.GOLD,
	Parent = gui,
}).TextStrokeTransparency = 0.3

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

padStateEvent.OnClientEvent:Connect(function(state)
	lastState = state
	if not state then
		panel.Visible = false
		return
	end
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
