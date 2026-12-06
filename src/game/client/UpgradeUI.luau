-- Дерево улучшений на компьютере в шале: полукруг веток с номерами уровней,
-- в центре счётчик «N/17 приобретено», снизу панель выбранной ветки с кнопкой «КУПИТЬ».
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)

local upgradeFunc = Remotes.func("Upgrade")
local player = Players.LocalPlayer

local UpgradeUI = {}

local W, H = 860, 520
local CANVAS_Y, CANVAS_H = 50, 350
local CX, CY = 430, 330 -- центр полукруга внутри холста
local R0 = 66
local LOCKED = Color3.fromRGB(45, 55, 80)

local function valueText(key: string, lvl: number): string
	if key == "UpSq" then
		return ("+%d 💰 за квадрат"):format(Config.SQUARE_BONUS[lvl + 1] or 0)
	elseif key == "UpPay" then
		return ("×%s за снежок"):format(tostring(Config.PAY_MULT[lvl + 1] or 1))
	elseif key == "UpBag" then
		return ("+%d%% вместимости"):format(25 * lvl)
	elseif key == "UpW" then
		return ("+%.1f м ширины"):format(0.2 * lvl)
	elseif key == "UpSpd" then
		return ("+%d%% скорости"):format(10 * lvl)
	end
	return ""
end

local function totalLevels(): number
	local n = 0
	for _, u in ipairs(Config.Upgrades) do
		n += #u.Prices
	end
	return n
end

function UpgradeUI.build(parentGui: ScreenGui)
	local window = UIKit.panel({
		Name = "Upgrades",
		Size = UDim2.fromOffset(W, H),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 18, 38),
		BackgroundTransparency = 0.03,
		Visible = false,
		ZIndex = 6,
		Parent = parentGui,
	})
	local scale = Util.new("UIScale", { Parent = window })
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, vp.X / (W + 40), vp.Y / (H + 40))
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	Util.new("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(40, 60, 110), Color3.fromRGB(255, 255, 255)),
		Rotation = 90,
		Parent = window,
	})

	UIKit.label({
		Size = UDim2.new(0, 420, 0, 36),
		Position = UDim2.fromOffset(18, 10),
		Text = "🖥 Улучшить снаряжение",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(120, 230, 255),
		Parent = window,
	})
	local coinsLabel = UIKit.label({
		Size = UDim2.new(0, 220, 0, 30),
		Position = UDim2.new(1, -290, 0, 14),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = UIKit.GOLD,
		Parent = window,
	})
	UIKit.button({
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(1, -56, 0, 8),
		Text = "✖",
		Parent = window,
	}, function()
		window.Visible = false
	end)

	local canvas = Util.new("Frame", {
		Size = UDim2.fromOffset(W, CANVAS_H),
		Position = UDim2.fromOffset(0, CANVAS_Y),
		BackgroundTransparency = 1,
		Parent = window,
	})

	-- центр: счётчик
	local hub = Util.new("Frame", {
		Size = UDim2.fromOffset(R0 * 2 - 16, R0 * 2 - 16),
		Position = UDim2.fromOffset(CX, CY),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(20, 40, 80),
		ZIndex = 3,
		Parent = canvas,
	})
	Util.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hub })
	Util.new("UIStroke", { Color = Color3.fromRGB(120, 230, 255), Thickness = 3, Parent = hub })
	local hubText = UIKit.label({
		Size = UDim2.new(1, -18, 0.5, 0),
		Position = UDim2.fromScale(0.5, 0.36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "0/17",
		ZIndex = 4,
		Parent = hub,
	})
	UIKit.label({
		Size = UDim2.new(1, -16, 0.22, 0),
		Position = UDim2.fromScale(0.5, 0.7),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "приобретено",
		TextColor3 = Color3.fromRGB(180, 210, 255),
		ZIndex = 4,
		Parent = hub,
	})

	local function line(a: Vector2, b: Vector2): Frame
		local d = b - a
		return Util.new("Frame", {
			Size = UDim2.fromOffset(d.Magnitude, 4),
			Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = math.deg(math.atan2(d.Y, d.X)),
			BorderSizePixel = 0,
			BackgroundColor3 = LOCKED,
			ZIndex = 1,
			Parent = canvas,
		})
	end

	-- нижняя панель выбранной ветки
	local detail = Util.new("Frame", {
		Size = UDim2.new(1, -32, 0, 104),
		Position = UDim2.new(0, 16, 1, -116),
		BackgroundColor3 = Color3.fromRGB(22, 32, 60),
		Parent = window,
	})
	UIKit.corner(detail, 12)
	UIKit.stroke(detail, Color3.fromRGB(120, 230, 255), 2)
	local dIcon = UIKit.label({ Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(14, 17), Text = "", Parent = detail })
	local dName = UIKit.label({
		Size = UDim2.new(1, -330, 0, 32),
		Position = UDim2.fromOffset(96, 10),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UIKit.GOLD,
		Parent = detail,
	})
	local dDesc = UIKit.label({
		Size = UDim2.new(1, -330, 0, 24),
		Position = UDim2.fromOffset(96, 44),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 220, 255),
		Parent = detail,
	})
	local dVal = UIKit.label({
		Size = UDim2.new(1, -330, 0, 24),
		Position = UDim2.fromOffset(96, 72),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(120, 230, 255),
		Parent = detail,
	})
	local selected = Config.Upgrades[1]
	local refresh: () -> ()
	local buyBtn = UIKit.button({
		Size = UDim2.fromOffset(210, 70),
		Position = UDim2.new(1, -224, 0, 17),
		Text = "КУПИТЬ",
		BackgroundColor3 = UIKit.GREEN,
		Parent = detail,
	}, function()
		local ok, message = upgradeFunc:InvokeServer(selected.Key)
		UIKit.toast(message, ok and Color3.fromRGB(30, 100, 60) or Color3.fromRGB(110, 30, 40))
		if ok then
			Music.chime(true)
		end
	end)

	-- ветки
	type NodeUI = { btn: TextButton, stroke: UIStroke, line: Frame }
	local branches: { { u: any, nodes: { NodeUI }, title: TextLabel } } = {}
	for _, u in ipairs(Config.Upgrades) do
		local n = #u.Prices
		local step = n >= 6 and 36 or 50
		local a = math.rad(u.Angle)
		local dir = Vector2.new(math.cos(a), -math.sin(a))
		local c = Vector2.new(CX, CY)
		local prev = c + dir * (R0 - 10)
		local nodes = {}
		for k = 1, n do
			local p = c + dir * (R0 + step * k - 8)
			local ln = line(prev, p)
			prev = p
			local btn = Util.new("TextButton", {
				Size = UDim2.fromOffset(32, 32),
				Position = UDim2.fromOffset(p.X, p.Y),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = LOCKED,
				Text = tostring(k),
				TextColor3 = Color3.new(1, 1, 1),
				Font = UIKit.FONT,
				TextSize = 18,
				AutoButtonColor = true,
				ZIndex = 3,
				Parent = canvas,
			})
			Util.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = btn })
			local st = Util.new("UIStroke", { Color = Color3.fromRGB(90, 110, 150), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = btn })
			btn.Activated:Connect(function()
				selected = u
				refresh()
			end)
			table.insert(nodes, { btn = btn, stroke = st, line = ln })
		end
		-- подпись ветки за последним узлом
		local tp = c + dir * (R0 + step * n + 44)
		local title = UIKit.label({
			Size = UDim2.fromOffset(150, 40),
			Position = UDim2.fromOffset(math.clamp(tp.X, 80, W - 80), math.max(tp.Y, 22)),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Text = u.Icon .. " " .. u.Name,
			TextColor3 = u.Color,
			ZIndex = 3,
			Parent = canvas,
		})
		title.TextStrokeTransparency = 0.4
		table.insert(branches, { u = u, nodes = nodes, title = title })
	end

	refresh = function()
		local coins = player:GetAttribute("Coins") or 0
		coinsLabel.Text = "💰 " .. Util.format(coins)
		local bought = 0
		for _, br in ipairs(branches) do
			local lvl = player:GetAttribute(br.u.Key) or 0
			bought += lvl
			for k, node in ipairs(br.nodes) do
				local owned = k <= lvl
				local nextOne = k == lvl + 1
				node.btn.BackgroundColor3 = owned and br.u.Color or LOCKED
				node.line.BackgroundColor3 = owned and br.u.Color or LOCKED
				node.stroke.Color = nextOne and Color3.new(1, 1, 1) or (owned and br.u.Color or Color3.fromRGB(90, 110, 150))
				node.stroke.Thickness = (br.u == selected and nextOne) and 4 or 2
			end
			br.title.TextTransparency = br.u == selected and 0 or 0.25
		end
		hubText.Text = ("%d/%d"):format(bought, totalLevels())

		local u = selected
		local lvl = player:GetAttribute(u.Key) or 0
		local price = u.Prices[lvl + 1]
		dIcon.Text = u.Icon
		dName.Text = ("%s  •  уровень %d / %d"):format(u.Name, lvl, #u.Prices)
		dDesc.Text = u.Desc
		if price then
			dVal.Text = ("Сейчас: %s  →  %s"):format(valueText(u.Key, lvl), valueText(u.Key, lvl + 1))
			buyBtn.Text = "КУПИТЬ  💰 " .. Util.format(price)
			buyBtn.BackgroundColor3 = coins >= price and UIKit.GREEN or Color3.fromRGB(120, 60, 60)
			buyBtn.Active = true
		else
			dVal.Text = "Сейчас: " .. valueText(u.Key, lvl) .. "  •  максимум"
			buyBtn.Text = "МАКС ✔"
			buyBtn.BackgroundColor3 = Color3.fromRGB(70, 90, 110)
			buyBtn.Active = false
		end
	end

	player:GetAttributeChangedSignal("Coins"):Connect(refresh)
	for _, u in ipairs(Config.Upgrades) do
		player:GetAttributeChangedSignal(u.Key):Connect(refresh)
	end
	refresh()

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "UpgradePrompt" then
			refresh()
			window.Visible = true
			fit()
			local target = scale.Scale
			scale.Scale = target * 0.9
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = target }):Play()
		end
	end)

	-- закрыть, если игрок отошёл от компьютера
	RunService.Heartbeat:Connect(function()
		if not window.Visible then
			return
		end
		local map = workspace:FindFirstChild("Map")
		local pc = map and map:FindFirstChild("UpgradeComputer", true) :: BasePart?
		local root = Util.getRoot(player)
		if root and pc and (root.Position - pc.Position).Magnitude > 20 then
			window.Visible = false
		end
	end)
end

return UpgradeUI
