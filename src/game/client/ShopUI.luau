-- Магазин лопат и сумок. Открывается у прилавка на базе (кнопка E / нажатие).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)

local buyFunc = Remotes.func("Buy")
local player = Players.LocalPlayer

local ShopUI = {}

function ShopUI.build(parentGui: ScreenGui)
	local window = UIKit.panel({
		Name = "Shop",
		Size = UDim2.fromOffset(720, 440),
		Position = UDim2.fromScale(0.5, 0.52),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 5,
		Parent = parentGui,
	})
	Util.new("UISizeConstraint", { MaxSize = Vector2.new(720, 440), Parent = window })
	-- на маленьких экранах (телефон) уменьшаем окно
	local scale = Util.new("UIScale", { Parent = window })
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, vp.X / 760, vp.Y / 500)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	UIKit.label({
		Size = UDim2.new(1, -80, 0, 40),
		Position = UDim2.fromOffset(16, 10),
		Text = "🛒 Магазин базы",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UIKit.GOLD,
		Parent = window,
	})
	local coinsLabel = UIKit.label({
		Size = UDim2.new(0, 220, 0, 30),
		Position = UDim2.new(1, -290, 0, 15),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = UIKit.GOLD,
		Parent = window,
	})
	UIKit.button({
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(1, -56, 0, 10),
		Text = "✖",
		Parent = window,
	}, function()
		window.Visible = false
	end)

	local refreshers = {}

	local function column(titleText: string, xScale: number, list, kind: string, attr: string)
		UIKit.label({
			Size = UDim2.new(0.5, -24, 0, 30),
			Position = UDim2.new(xScale, 16, 0, 58),
			Text = titleText,
			Parent = window,
		})
		local scroll = Util.new("ScrollingFrame", {
			Size = UDim2.new(0.5, -24, 1, -104),
			Position = UDim2.new(xScale, 16, 0, 94),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			Parent = window,
		})
		Util.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

		for _, item in ipairs(list) do
			local card = Util.new("Frame", {
				Size = UDim2.new(1, -10, 0, 70),
				BackgroundColor3 = Color3.fromRGB(35, 50, 90),
				BorderSizePixel = 0,
				LayoutOrder = item.Id,
				Parent = scroll,
			})
			UIKit.corner(card, 10)
			UIKit.label({
				Size = UDim2.new(1, -130, 0, 28),
				Position = UDim2.fromOffset(10, 6),
				Text = item.Name,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = card,
			})
			local desc
			if kind == "shovel" then
				local area = item.Radius > 0 and ("  •  площадь " .. (item.Radius * 2 + 1) .. "×" .. (item.Radius * 2 + 1)) or "  •  1 клетка"
				desc = ("Снимает %.1f м%s"):format(item.Depth, area)
			else
				desc = ("Вмещает %s снежков"):format(Util.format(item.Capacity))
			end
			UIKit.label({
				Size = UDim2.new(1, -130, 0, 22),
				Position = UDim2.fromOffset(10, 38),
				Text = desc,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Color3.fromRGB(190, 215, 255),
				Parent = card,
			})
			local btn: TextButton
			btn = UIKit.button({
				Size = UDim2.fromOffset(110, 50),
				Position = UDim2.new(1, -120, 0, 10),
				Text = "",
				Parent = card,
			}, function()
				local ok, message = buyFunc:InvokeServer(kind, item.Id)
				UIKit.toast(message, ok and Color3.fromRGB(30, 100, 60) or Color3.fromRGB(110, 30, 40))
				if ok then
					Music.chime(true)
				end
			end)
			table.insert(refreshers, function()
				local owned = (player:GetAttribute(attr) or 1)
				local coins = player:GetAttribute("Coins") or 0
				if owned == item.Id then
					btn.Text = "В руках ✔"
					btn.BackgroundColor3 = Color3.fromRGB(60, 120, 80)
					btn.Active = false
				elseif owned > item.Id then
					btn.Text = "Хуже"
					btn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
					btn.Active = false
				else
					btn.Text = "💰 " .. Util.format(item.Price)
					btn.BackgroundColor3 = coins >= item.Price and UIKit.GREEN or Color3.fromRGB(120, 60, 60)
					btn.Active = true
				end
			end)
		end
	end

	column("🧹 Лопаты", 0, Config.Shovels, "shovel", "Shovel")
	column("🎒 Сумки", 0.5, Config.Bags, "bag", "Bag")

	local function refresh()
		coinsLabel.Text = "💰 " .. Util.format(player:GetAttribute("Coins") or 0)
		for _, fn in ipairs(refreshers) do
			fn()
		end
	end
	for _, attr in ipairs({ "Coins", "Shovel", "Bag" }) do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()

	-- открыть у прилавка
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "ShopPrompt" then
			refresh()
			window.Visible = true
		end
	end)

	-- закрыть, если игрок ушёл от магазина
	local shop: BasePart? = nil
	RunService.Heartbeat:Connect(function()
		if not window.Visible then
			return
		end
		if not shop then
			local map = workspace:FindFirstChild("Map")
			local shopModel = map and map:FindFirstChild("Shop")
			shop = shopModel and shopModel:FindFirstChild("ShopCounter") :: BasePart?
		end
		local root = Util.getRoot(player)
		if root and shop and (root.Position - shop.Position).Magnitude > 22 then
			window.Visible = false
		end
	end)
end

return ShopUI
