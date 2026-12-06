-- Окно доната: кнопка 🎁 справа вверху. Слева — пропуска навсегда, справа — разовые покупки.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)

local player = Players.LocalPlayer
local DonateUI = {}

function DonateUI.build(parentGui: ScreenGui): Frame
	local window = UIKit.panel({
		Name = "Donate",
		Size = UDim2.fromOffset(760, 470),
		Position = UDim2.fromScale(0.5, 0.52),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 7,
		Parent = parentGui,
	})
	local scale = Util.new("UIScale", { Parent = window })
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, vp.X / 800, vp.Y / 520)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	UIKit.label({
		Size = UDim2.new(1, -80, 0, 40),
		Position = UDim2.fromOffset(16, 10),
		Text = "🎁 Поддержать игру",
		TextXAlignment = Enum.TextXAlignment.Left,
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
	local function column(title: string, xScale: number, list, isPass: boolean)
		UIKit.label({
			Size = UDim2.new(0.5, -24, 0, 28),
			Position = UDim2.new(xScale, 16, 0, 58),
			Text = title,
			Parent = window,
		})
		local scroll = Util.new("ScrollingFrame", {
			Size = UDim2.new(0.5, -24, 1, -100),
			Position = UDim2.new(xScale, 16, 0, 90),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			Parent = window,
		})
		Util.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		for i, item in ipairs(list) do
			local card = Util.new("Frame", {
				Size = UDim2.new(1, -10, 0, 80),
				BackgroundColor3 = isPass and Color3.fromRGB(60, 45, 100) or Color3.fromRGB(35, 60, 95),
				LayoutOrder = i,
				Parent = scroll,
			})
			UIKit.corner(card, 10)
			UIKit.label({ Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(8, 13), Text = item.Icon, Parent = card })
			UIKit.label({
				Size = UDim2.new(1, -190, 0, 28),
				Position = UDim2.fromOffset(68, 8),
				Text = item.Name,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = isPass and UIKit.GOLD or Color3.new(1, 1, 1),
				Parent = card,
			})
			UIKit.label({
				Size = UDim2.new(1, -190, 0, 34),
				Position = UDim2.fromOffset(68, 38),
				Text = item.Desc,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped = true,
				TextColor3 = Color3.fromRGB(200, 220, 255),
				Font = Enum.Font.GothamMedium,
				Parent = card,
			})
			local btn: TextButton
			btn = UIKit.button({
				Size = UDim2.fromOffset(104, 52),
				Position = UDim2.new(1, -114, 0, 14),
				Text = "",
				BackgroundColor3 = UIKit.GREEN,
				Parent = card,
			}, function()
				if isPass and player:GetAttribute(item.Key) then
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
			table.insert(refreshers, function()
				if isPass and player:GetAttribute(item.Key) then
					btn.Text = "Есть ✔"
					btn.BackgroundColor3 = Color3.fromRGB(60, 120, 80)
				else
					btn.Text = "R$ " .. item.Price
					btn.BackgroundColor3 = UIKit.GREEN
				end
			end)
			if isPass then
				player:GetAttributeChangedSignal(item.Key):Connect(function()
					for _, fn in ipairs(refreshers) do
						fn()
					end
				end)
			end
		end
	end
	column("⭐ Навсегда", 0, Config.Passes, true)
	column("⚡ Разовые", 0.5, Config.Products, false)
	for _, fn in ipairs(refreshers) do
		fn()
	end

	-- кнопка 🎁 под кнопкой музыки
	UIKit.button({
		Name = "DonateButton",
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.new(1, -66, 0, 74),
		BackgroundColor3 = Color3.fromRGB(200, 60, 160),
		Text = "🎁",
		Parent = parentGui,
	}, function()
		window.Visible = not window.Visible
	end)

	-- таймер авто-продажи
	local timer = UIKit.label({
		Size = UDim2.fromOffset(170, 30),
		Position = UDim2.new(1, -184, 0, 136),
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
