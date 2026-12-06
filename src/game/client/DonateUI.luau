-- Магазин доната: большая кнопка «🛒 МАГАЗИН» справа. Открывается плавно и со звуком.
-- Внутри — плитки товаров с закруглёнными углами; «Бездонная сумка» — большая плитка-хит.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)

local player = Players.LocalPlayer
local DonateUI = {}

local FEATURED = "PassBag"
local JELLY = Enum.Font.LuckiestGuy -- пухлый «желейный» мультяшный шрифт
local TILE_W, TILE_H, GAP = 150, 176, 14
local COLORS = {
	PassX2 = { Color3.fromRGB(255, 196, 60), Color3.fromRGB(200, 110, 20) },
	PassBag = { Color3.fromRGB(120, 90, 255), Color3.fromRGB(230, 70, 190) },
	PassSpeed = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(40, 110, 230) },
	PassVip = { Color3.fromRGB(255, 220, 110), Color3.fromRGB(190, 120, 30) },
	Coins1k = { Color3.fromRGB(90, 210, 120), Color3.fromRGB(30, 130, 80) },
	Coins10k = { Color3.fromRGB(70, 200, 200), Color3.fromRGB(30, 110, 150) },
	Coins15k = { Color3.fromRGB(90, 150, 255), Color3.fromRGB(60, 70, 200) },
	Coins20k = { Color3.fromRGB(200, 110, 255), Color3.fromRGB(110, 50, 200) },
	AutoSell = { Color3.fromRGB(255, 120, 90), Color3.fromRGB(210, 50, 80) },
}

local function sound(id: string, volume: number, pitch: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.Parent = SoundService
	return s
end

function DonateUI.build(parentGui: ScreenGui): Frame
	local openSound = sound("rbxasset://sounds/electronicpingshort.wav", 0.6, 1.25)
	local clickSound = sound("rbxasset://sounds/button.wav", 0.5, 1.1)

	-- затемнение фона
	local dim = Util.new("Frame", {
		Name = "DonateDim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 20,
		Parent = parentGui,
	})

	local window = Util.new("Frame", {
		Name = "Donate",
		Size = UDim2.fromOffset(846, 590),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(16, 22, 44),
		Visible = false,
		ZIndex = 21,
		Parent = parentGui,
	})
	UIKit.corner(window, 24)
	Util.new("UIStroke", { Color = Color3.fromRGB(150, 190, 255), Thickness = 2, Transparency = 0.4, Parent = window })
	Util.new("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(70, 60, 140), Color3.fromRGB(255, 255, 255)),
		Rotation = 90,
		Parent = window,
	})
	local scale = Util.new("UIScale", { Parent = window })
	local function fitScale(): number
		local vp = workspace.CurrentCamera.ViewportSize
		return math.min(1, vp.X / 890, vp.Y / 630)
	end

	-- шапка
	UIKit.label({
		Size = UDim2.new(0, 400, 0, 34),
		Position = UDim2.fromOffset(24, 18),
		Text = "🏪 Магазин",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UIKit.GOLD,
		ZIndex = 22,
		Parent = window,
	})
	local coins = UIKit.label({
		Size = UDim2.new(0, 220, 0, 23),
		Position = UDim2.new(1, -300, 0, 26),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = UIKit.GOLD,
		ZIndex = 22,
		Parent = window,
	})
	local function refreshCoins()
		coins.Text = "💰 " .. Util.format(player:GetAttribute("Coins") or 0)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(refreshCoins)
	refreshCoins()

	local close: () -> ()
	local closeBtn = UIKit.button({
		Size = UDim2.fromOffset(46, 46),
		Position = UDim2.new(1, -64, 0, 14),
		Text = "✖",
		ZIndex = 22,
		Parent = window,
	}, function()
		close()
	end)
	closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 70)

	local grid = Util.new("ScrollingFrame", {
		Size = UDim2.new(1, -40, 1, -84),
		Position = UDim2.fromOffset(20, 72),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.fromOffset(0, 3 * TILE_H + 2 * GAP + 6),
		ZIndex = 22,
		Parent = window,
	})

	local refreshers = {}

	-- одна плитка товара
	local function tile(item, isPass: boolean, x: number, y: number, w: number, h: number, big: boolean)
		local cols = COLORS[item.Key] or { Color3.fromRGB(80, 120, 200), Color3.fromRGB(40, 60, 140) }
		local card = Util.new("TextButton", {
			Name = item.Key,
			Size = UDim2.fromOffset(w, h),
			Position = UDim2.fromOffset(x + w / 2, y + h / 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			AutoButtonColor = false,
			Text = "",
			ZIndex = 23,
			Parent = grid,
		})
		UIKit.corner(card, big and 26 or 18)
		Util.new("UIGradient", { Color = ColorSequence.new(cols[1], cols[2]), Rotation = 60, Parent = card })
		local stroke = Util.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.6, Parent = card })
		local cardScale = Util.new("UIScale", { Parent = card })

		if big then
			local badge = UIKit.label({
				Size = UDim2.fromOffset(110, 32),
				Position = UDim2.fromOffset(16, 14),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(255, 70, 90),
				Text = "⭐ ХИТ",
				ZIndex = 25,
				Parent = card,
			})
			UIKit.corner(badge, 16)
		end
		UIKit.label({
			Size = big and UDim2.fromOffset(120, 120) or UDim2.fromOffset(56, 56),
			Position = UDim2.new(0.5, 0, 0, big and 50 or 16),
			AnchorPoint = Vector2.new(0.5, 0),
			Text = item.Icon,
			ZIndex = 24,
			Parent = card,
		})
		local name = UIKit.label({
			Size = UDim2.new(1, -16, 0, big and 31 or 20),
			Position = UDim2.new(0, 8, 0, big and 196 or 82),
			Text = item.Name,
			ZIndex = 24,
			Parent = card,
		})
		name.TextStrokeTransparency = 0.5
		local desc = UIKit.label({
			Size = UDim2.new(1, -20, 0, big and 40 or 24),
			Position = UDim2.new(0, 10, 0, big and 236 or 106),
			Text = item.Desc,
			TextWrapped = true,
			Font = Enum.Font.GothamMedium,
			TextColor3 = Color3.fromRGB(245, 245, 255),
			ZIndex = 24,
			Parent = card,
		})
		desc.TextTransparency = 0.1
		local priceBtn = Util.new("TextLabel", {
			Size = UDim2.new(1, -24, 0, big and 38 or 26),
			Position = UDim2.new(0.5, 0, 1, big and -16 or -10),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = Color3.fromRGB(30, 200, 110),
			Text = "",
			Font = UIKit.FONT,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 24,
			Parent = card,
		})
		UIKit.corner(priceBtn, big and 23 or 15)
		Util.new("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), Parent = priceBtn })

		local function owned(): boolean
			return isPass and player:GetAttribute(item.Key) == true
		end
		table.insert(refreshers, function()
			if owned() then
				priceBtn.Text = "Есть ✔"
				priceBtn.BackgroundColor3 = Color3.fromRGB(70, 90, 110)
			else
				priceBtn.Text = "R$ " .. item.Price
				priceBtn.BackgroundColor3 = Color3.fromRGB(30, 200, 110)
			end
		end)
		if isPass then
			player:GetAttributeChangedSignal(item.Key):Connect(function()
				for _, fn in ipairs(refreshers) do
					fn()
				end
			end)
		end

		-- наведение: плитка чуть увеличивается и светится
		card.MouseEnter:Connect(function()
			TweenService:Create(cardScale, TweenInfo.new(0.15), { Scale = 1.05 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 0 }):Play()
		end)
		card.MouseLeave:Connect(function()
			TweenService:Create(cardScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 0.6 }):Play()
		end)
		card.Activated:Connect(function()
			clickSound:Play()
			cardScale.Scale = 0.95
			TweenService:Create(cardScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			if owned() then
				return
			end
			if item.Id == 0 then
				UIKit.toast("Скоро в продаже 🎁")
				return
			end
			if isPass then
				MarketplaceService:PromptGamePassPurchase(player, item.Id)
			else
				MarketplaceService:PromptProductPurchase(player, item.Id)
			end
		end)
	end

	-- раскладка: большая плитка слева (2×2), остальные — обычные квадраты
	local items = {}
	local featured
	for _, p in ipairs(Config.Passes) do
		if p.Key == FEATURED then
			featured = p
		else
			table.insert(items, { p, true })
		end
	end
	for _, p in ipairs(Config.Products) do
		table.insert(items, { p, false })
	end
	if featured then
		tile(featured, true, 0, 0, TILE_W * 2 + GAP, TILE_H * 2 + GAP, true)
	end
	local slots = {}
	for row = 0, 1 do
		for col = 2, 4 do
			table.insert(slots, { col, row })
		end
	end
	for row = 2, 4 do
		for col = 0, 4 do
			table.insert(slots, { col, row })
		end
	end
	local lastRow = 0
	for i, it in ipairs(items) do
		local s = slots[i]
		lastRow = math.max(lastRow, s[2])
		tile(it[1], it[2], s[1] * (TILE_W + GAP), s[2] * (TILE_H + GAP), TILE_W, TILE_H, false)
	end
	grid.CanvasSize = UDim2.fromOffset(0, (lastRow + 1) * (TILE_H + GAP) + 6)
	for _, fn in ipairs(refreshers) do
		fn()
	end

	-- плавное открытие / закрытие
	local opened = false
	local function open()
		if opened then
			return
		end
		opened = true
		openSound:Play()
		refreshCoins()
		window.Visible = true
		dim.Visible = true
		local target = fitScale()
		scale.Scale = target * 0.8
		window.Position = UDim2.new(0.5, 0, 0.5, 30)
		window.BackgroundTransparency = 0.4
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target }):Play()
		TweenService:Create(window, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 0,
		}):Play()
		TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 0.45 }):Play()
	end
	close = function()
		if not opened then
			return
		end
		opened = false
		clickSound:Play()
		local target = scale.Scale
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = target * 0.85 }):Play()
		TweenService:Create(dim, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		task.delay(0.2, function()
			if not opened then
				window.Visible = false
				dim.Visible = false
			end
		end)
	end

	-- кнопка «МАГАЗИН» справа по центру экрана
	local shopBtn = Util.new("TextButton", {
		Name = "DonateShopButton",
		Size = UDim2.fromOffset(86, 86),
		Position = UDim2.new(1, -16, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		Parent = parentGui,
	})
	UIKit.corner(shopBtn, 20)
	Util.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 90, 170), Color3.fromRGB(140, 70, 255)), Rotation = 45, Parent = shopBtn })
	Util.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Transparency = 0.2, Parent = shopBtn })
	UIKit.label({ Size = UDim2.new(1, 0, 0, 42), Position = UDim2.fromOffset(0, 7), Text = "🏪", Parent = shopBtn })
	local shopText = UIKit.label({ Size = UDim2.new(1, -10, 0, 18), Position = UDim2.new(0, 5, 1, -27), Text = "МАГАЗИН", Parent = shopBtn })
	-- подсказка клавиши на компьютере
	local keyHint = UIKit.label({
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(0, -8, 0, -8),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(20, 25, 50),
		Text = "B",
		Visible = UserInputService.KeyboardEnabled,
		Parent = shopBtn,
	})
	UIKit.corner(keyHint, 8)
	shopText.TextStrokeTransparency = 0.4
	local btnScale = UIKit.autoScale(shopBtn)
	shopBtn.MouseEnter:Connect(function()
		TweenService:Create(btnScale, TweenInfo.new(0.15), { Scale = UIKit.screenScale() * 1.08 }):Play()
	end)
	shopBtn.MouseLeave:Connect(function()
		TweenService:Create(btnScale, TweenInfo.new(0.15), { Scale = UIKit.screenScale() }):Play()
	end)
	shopBtn.Activated:Connect(function()
		if opened then
			close()
		else
			open()
		end
	end)
	-- на компьютере магазин открывается клавишей B
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.B then
			return
		end
		if opened then
			close()
		else
			open()
		end
	end)

	-- лёгкое «дыхание» кнопки, чтобы её замечали
	task.spawn(function()
		while shopBtn.Parent do
			if not opened then
				TweenService:Create(shopBtn, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { Rotation = 4 }):Play()
				task.wait(0.9)
				TweenService:Create(shopBtn, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { Rotation = -4 }):Play()
			end
			task.wait(0.9)
		end
	end)

	-- «желейный» шрифт для всего магазина (описания остаются простым шрифтом для читаемости)
	for _, root in ipairs({ window, shopBtn }) do
		for _, d in ipairs(root:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Font ~= Enum.Font.GothamMedium then
				d.Font = JELLY
			end
		end
	end

	-- таймер авто-продажи
	local timer = UIKit.label({
		Size = UDim2.fromOffset(190, 30),
		Position = UDim2.new(1, -16, 0.5, 70),
		AnchorPoint = Vector2.new(1, 0),
		Text = "",
		TextColor3 = Color3.fromRGB(120, 255, 180),
		Visible = false,
		Parent = parentGui,
	})
	timer.TextStrokeTransparency = 0.3
	RunService.Heartbeat:Connect(function()
		local left = (player:GetAttribute("AutoSellUntil") or 0) - workspace:GetServerTimeNow()
		timer.Visible = left > 0
		if left > 0 then
			timer.Text = ("🚀 Авто-продажа %d:%02d"):format(left // 60, math.floor(left % 60))
		end
	end)

	return window
end

return DonateUI
