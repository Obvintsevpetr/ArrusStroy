-- Интерфейс игры: прогресс уборки, таймер, монеты, сумка, лопата, подсказки.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)

local player = Players.LocalPlayer
local Hud = {}

local function bar(parent: Instance, position: UDim2, size: UDim2, color: Color3)
	local back = Util.new("Frame", {
		Size = size,
		Position = position,
		BackgroundColor3 = Color3.fromRGB(10, 15, 30),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = parent,
	})
	UIKit.corner(back, 8)
	local fill = Util.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = back,
	})
	UIKit.corner(fill, 8)
	local text = UIKit.label({
		Size = UDim2.new(1, -12, 1, -6),
		Position = UDim2.fromOffset(6, 3),
		ZIndex = 2,
		Text = "",
		Parent = back,
	})
	return back, fill, text
end

function Hud.build(): ScreenGui
	local gui = UIKit.screen("GameHUD")
	UIKit.musicButton(gui)

	-- ---------- Верх: общий прогресс ----------
	local top = UIKit.panel({
		Size = UDim2.fromOffset(460, 92),
		Position = UDim2.new(0.5, 0, 0, 4), -- компас — выше, в строке кнопок Roblox
		AnchorPoint = Vector2.new(0.5, 0),
		Parent = gui,
	})
	UIKit.autoScale(top)
	local title = UIKit.label({
		Size = UDim2.new(1, -20, 0, 28),
		Position = UDim2.fromOffset(10, 6),
		Text = "🎄 Готовим курорт к Новому году",
		TextColor3 = UIKit.GOLD,
		Parent = top,
	})
	local _, progressFill, progressText = bar(top, UDim2.fromOffset(10, 38), UDim2.new(1, -20, 0, 26), UIKit.GREEN)
	local timer = UIKit.label({
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.fromOffset(10, 67),
		Text = "",
		TextColor3 = Color3.fromRGB(190, 215, 255),
		Parent = top,
	})

	local function updateProgress()
		local total = workspace:GetAttribute("SnowTotal") or 1
		local left = workspace:GetAttribute("SnowLeft") or total
		local done = math.clamp(1 - left / math.max(total, 0.001), 0, 1)
		TweenService:Create(progressFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(done, 1) }):Play()
		progressText.Text = ("Снег убран: %d%%  •  квадратов %d / %d"):format(
			math.floor(done * 100),
			workspace:GetAttribute("SquaresDone") or 0,
			workspace:GetAttribute("SquaresTotal") or 0
		)
	end
	workspace:GetAttributeChangedSignal("SquaresDone"):Connect(updateProgress)
	workspace:GetAttributeChangedSignal("SnowLeft"):Connect(updateProgress)
	workspace:GetAttributeChangedSignal("SnowTotal"):Connect(updateProgress)
	updateProgress()

	RunService.Heartbeat:Connect(function()
		local start = workspace:GetAttribute("StartTime")
		if start and not workspace:GetAttribute("Victory") then
			local t = math.max(0, workspace:GetServerTimeNow() - start)
			timer.Text = ("⏱ %02d:%02d"):format(math.floor(t / 60), math.floor(t % 60))
		end
	end)
	workspace:GetAttributeChangedSignal("Victory"):Connect(function()
		title.Text = "🎉 Гости приехали! С Новым годом!"
	end)

	-- ---------- Низ слева: игрок ----------
	local stats = UIKit.panel({
		Size = UDim2.fromOffset(330, 130),
		Position = UDim2.new(0, 12, 1, -12),
		AnchorPoint = Vector2.new(0, 1),
		Parent = gui,
	})
	UIKit.autoScale(stats)
	-- на телефоне внизу слева джойстик — панель игрока переносим наверх слева
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		stats.AnchorPoint = Vector2.new(0, 0)
		stats.Position = UDim2.new(0, 12, 0, 56)
	end
	local coinsLabel = UIKit.label({
		Size = UDim2.new(1, -20, 0, 32),
		Position = UDim2.fromOffset(10, 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UIKit.GOLD,
		Text = "",
		Parent = stats,
	})
	local bagBack, bagFill, bagText = bar(stats, UDim2.fromOffset(10, 44), UDim2.new(1, -20, 0, 30), UIKit.ICE)
	local shovelLabel = UIKit.label({
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.fromOffset(10, 82),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Parent = stats,
	})
	local bagLabel = UIKit.label({
		Size = UDim2.new(1, -20, 0, 18),
		Position = UDim2.fromOffset(10, 107),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 215, 255),
		Text = "",
		Parent = stats,
	})

	-- ---------- Подсказка «сумка полна» ----------
	local fullHint = UIKit.label({
		Size = UDim2.fromOffset(560, 40),
		Position = UDim2.new(0.5, 0, 1, -200),
		AnchorPoint = Vector2.new(0.5, 0),
		Text = "🎒 Сумка полна! Беги на базу к синему кругу — продай снежки",
		TextColor3 = Color3.fromRGB(255, 230, 120),
		Visible = false,
		Parent = gui,
	})
	fullHint.TextStrokeTransparency = 0.2
	UIKit.autoScale(fullHint)

	local function updatePlayer()
		local coins = player:GetAttribute("Coins") or 0
		local snowballs = math.floor(player:GetAttribute("Snowballs") or 0)
		local bag = Config.Bags[player:GetAttribute("Bag") or 1]
		local cap = Config.bagCapacity(player)
		local shovel = Config.Shovels[player:GetAttribute("Shovel") or 1]
		coinsLabel.Text = "💰 " .. Util.format(coins) .. " монет"
		local ratio = math.clamp(snowballs / cap, 0, 1)
		TweenService:Create(bagFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(ratio, 1) }):Play()
		bagFill.BackgroundColor3 = ratio >= 1 and UIKit.ACCENT or UIKit.ICE
		bagText.Text = ("❄ Снежки: %s / %s"):format(Util.format(snowballs), Util.format(cap))
		shovelLabel.Text = ("🧹 %s • ширина %.1f м"):format(shovel.Name, (shovel.Width + (player:GetAttribute("UpW") or 0) * 0.4) / 2)
		bagLabel.Text = "🎒 " .. bag.Name
		fullHint.Visible = ratio >= 1 and not workspace:GetAttribute("Victory")
		bagBack.BackgroundColor3 = ratio >= 1 and Color3.fromRGB(60, 10, 15) or Color3.fromRGB(10, 15, 30)
	end
	for _, attr in ipairs({ "Coins", "Snowballs", "Bag", "Shovel", "UpBag", "UpW", "PassBag" }) do
		player:GetAttributeChangedSignal(attr):Connect(updatePlayer)
	end
	updatePlayer()

	-- мигание подсказки
	task.spawn(function()
		while true do
			if fullHint.Visible then
				TweenService:Create(fullHint, TweenInfo.new(0.4), { TextTransparency = 0.5 }):Play()
				task.wait(0.4)
				TweenService:Create(fullHint, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
			end
			task.wait(0.4)
		end
	end)

	return gui
end

return Hud
