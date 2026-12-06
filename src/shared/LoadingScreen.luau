-- Экран перехода между лобби и курортом: северное сияние, падающий снег, горы,
-- гондола едет по тросу, заголовок, игроки, полоса загрузки и подсказка.
-- Используется лобби (TeleportService:SetTeleportGui) и ReplicatedFirst обоих мест.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LoadingScreen = {}

local TIPS = {
	"Голубая рамка показывает, где лопата снимет снег",
	"Убери 90% квадрата — остаток растает сам",
	"Продавай снежки на синем круге у базы",
	"В шале стоит компьютер улучшений — загляни!",
	"Шире лопата — быстрее уборка",
	"Прогресс сохраняется в выбранную ячейку 💾",
	"У железной дороги спрятаны 8 секретов — ищи золотые лучи!",
	"Купи машину в автосалоне у гаража — она убирает снег широкой полосой!",
}

local function new(className: string, props: { [string]: any }): any
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	inst.Parent = props.Parent
	return inst
end

local function corner(parent: Instance, r: number?)
	new("UICorner", { CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0), Parent = parent })
end

export type Screen = {
	gui: ScreenGui,
	setProgress: (number, string?) -> (),
	fadeOut: () -> (),
}

-- title: «🏔 Горный курорт», sub: подзаголовок, chips: список имён игроков.
function LoadingScreen.create(title: string, sub: string, chips: { string }?): Screen
	local gui = new("ScreenGui", {
		Name = "LoadingScreen",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 100,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local root = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 10, 30),
		BorderSizePixel = 0,
		Parent = gui,
	})
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 14, 45)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(25, 40, 90)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 90, 150)),
		}),
		Rotation = 90,
		Parent = root,
	})

	-- северное сияние: две мягкие ленты, переливаются
	local auroras = {}
	for i, col in ipairs({ Color3.fromRGB(60, 255, 170), Color3.fromRGB(120, 140, 255) }) do
		local band = new("Frame", {
			Size = UDim2.fromScale(1.6, 0.22),
			Position = UDim2.fromScale(0.5, 0.14 + i * 0.07),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = i == 1 and -8 or 6,
			BackgroundColor3 = col,
			BorderSizePixel = 0,
			Parent = root,
		})
		new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Rotation = 90,
			Parent = band,
		})
		auroras[i] = band
	end

	-- горы (повёрнутые квадраты) и снежные шапки
	local function mountain(x: number, size: number, color: Color3, cap: boolean)
		local m = new("Frame", {
			Size = UDim2.fromScale(size, size),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Position = UDim2.new(x, 0, 1, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = root,
		})
		if cap then
			new("Frame", {
				Size = UDim2.fromScale(0.28, 0.28),
				BackgroundColor3 = Color3.fromRGB(235, 242, 255),
				BorderSizePixel = 0,
				Parent = m,
			})
		end
	end
	mountain(0.15, 0.42, Color3.fromRGB(40, 55, 100), true)
	mountain(0.5, 0.5, Color3.fromRGB(48, 66, 118), true)
	mountain(0.85, 0.4, Color3.fromRGB(40, 55, 100), true)
	mountain(0.32, 0.3, Color3.fromRGB(28, 38, 75), false)
	mountain(0.7, 0.32, Color3.fromRGB(28, 38, 75), false)

	-- трос и гондола
	local cable = new("Frame", {
		Size = UDim2.new(1.3, 0, 0, 3),
		Position = UDim2.fromScale(0.5, 0.42),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = -12,
		BackgroundColor3 = Color3.fromRGB(30, 30, 40),
		BorderSizePixel = 0,
		Parent = root,
	})
	local gondola = new("Frame", {
		Size = UDim2.fromOffset(70, 56),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(210, 40, 50),
		BorderSizePixel = 0,
		Parent = root,
	})
	corner(gondola, 10)
	new("Frame", { Size = UDim2.new(0, 3, 0, 22), Position = UDim2.new(0.5, -1, 0, -22), BackgroundColor3 = Color3.fromRGB(30, 30, 40), BorderSizePixel = 0, Parent = gondola })
	for k = 0, 2 do
		local w = new("Frame", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(6 + k * 21, 10),
			BackgroundColor3 = Color3.fromRGB(255, 220, 140),
			BorderSizePixel = 0,
			Parent = gondola,
		})
		corner(w, 4)
	end

	-- падающий снег
	local flakes = {}
	local rng = Random.new()
	for i = 1, 70 do
		local s = rng:NextInteger(3, 7)
		local f = new("Frame", {
			Size = UDim2.fromOffset(s, s),
			Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber()),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = rng:NextNumber(0.1, 0.5),
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = root,
		})
		corner(f)
		flakes[i] = { f = f, v = rng:NextNumber(0.05, 0.12), x = f.Position.X.Scale, y = f.Position.Y.Scale, ph = rng:NextNumber(0, 6) }
	end

	-- текст по центру
	local card = new("Frame", {
		Size = UDim2.fromOffset(560, 250),
		Position = UDim2.fromScale(0.5, 0.6),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = root,
	})
	local titleLabel = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundTransparency = 1,
		Text = title,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(255, 225, 120),
		TextStrokeTransparency = 0.4,
		ZIndex = 3,
		Parent = card,
	})
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 68),
		BackgroundTransparency = 1,
		Text = sub,
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(210, 230, 255),
		ZIndex = 3,
		Parent = card,
	})
	local chipRow = new("Frame", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 108), BackgroundTransparency = 1, ZIndex = 3, Parent = card })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = chipRow })
	for _, name in ipairs(chips or {}) do
		local chip = new("TextLabel", {
			Size = UDim2.fromOffset(120, 28),
			BackgroundColor3 = Color3.fromRGB(30, 60, 110),
			BackgroundTransparency = 0.2,
			Text = "👤 " .. name,
			Font = Enum.Font.GothamMedium,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 3,
			Parent = chipRow,
		})
		corner(chip)
	end
	local barBack = new("Frame", {
		Size = UDim2.new(1, -60, 0, 16),
		Position = UDim2.new(0.5, 0, 0, 154),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(10, 20, 45),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = card,
	})
	corner(barBack)
	new("UIStroke", { Color = Color3.fromRGB(150, 200, 255), Thickness = 1.5, Transparency = 0.4, Parent = barBack })
	local bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(90, 220, 255), BorderSizePixel = 0, ZIndex = 4, Parent = barBack })
	corner(bar)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(90, 230, 255), Color3.fromRGB(130, 255, 170)), Parent = bar })
	local stepLabel = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 176),
		BackgroundTransparency = 1,
		Text = "Загружаем…",
		Font = Enum.Font.Gotham,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(190, 210, 240),
		ZIndex = 3,
		Parent = card,
	})
	local tip = new("TextLabel", {
		Size = UDim2.fromOffset(520, 34),
		Position = UDim2.new(0.5, 0, 0, 212),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(8, 14, 34),
		BackgroundTransparency = 0.25,
		Text = "💡 " .. TIPS[rng:NextInteger(1, #TIPS)],
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(230, 240, 255),
		ZIndex = 3,
		Parent = card,
	})
	corner(tip)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = tip })

	-- анимация
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		for i, band in ipairs(auroras) do
			band.BackgroundTransparency = 0.25 + 0.2 * math.sin(t * (0.8 + i * 0.3))
			band.Position = UDim2.fromScale(0.5 + 0.05 * math.sin(t * 0.3 + i), 0.14 + i * 0.07)
		end
		for _, fl in ipairs(flakes) do
			fl.y += fl.v * dt
			if fl.y > 1.02 then
				fl.y = -0.02
			end
			fl.f.Position = UDim2.fromScale(fl.x + 0.01 * math.sin(t * 1.5 + fl.ph), fl.y)
		end
		-- гондола едет по тросу туда и обратно
		local k = (math.sin(t * 0.35) + 1) / 2
		local vp = root.AbsoluteSize
		local cx, cy = vp.X * 0.5, vp.Y * 0.42
		local len = vp.X * 0.9
		local ang = math.rad(-12)
		local x = cx + (k - 0.5) * len * math.cos(ang)
		local y = cy + (k - 0.5) * len * math.sin(ang)
		gondola.Position = UDim2.fromOffset(x, y + 22)
		titleLabel.Rotation = 1.2 * math.sin(t * 1.3)
	end)

	local screen = {}
	screen.gui = gui
	function screen.setProgress(p: number, text: string?)
		TweenService:Create(bar, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(p, 0, 1), 1) }):Play()
		if text then
			stepLabel.Text = text
		end
	end
	function screen.fadeOut()
		local info = TweenInfo.new(0.6)
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("GuiObject") then
				TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
				if d:IsA("TextLabel") then
					TweenService:Create(d, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				end
			end
		end
		task.delay(0.65, function()
			conn:Disconnect()
			gui:Destroy()
		end)
	end
	local _ = cable
	return screen
end

-- Обычный ход загрузки: шаги с текстом, пока ждём условие ready().
function LoadingScreen.run(screen: Screen, minTime: number, ready: () -> boolean, steps: { string }?)
	local list = steps or { "Прогреваем гондолу…", "Насыпаем снег…", "Зажигаем гирлянды…", "Почти готово…" }
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		local p = math.min(0.95, t / minTime)
		local idx = math.clamp(math.floor(p * #list) + 1, 1, #list)
		screen.setProgress(p, list[idx])
		if t >= minTime and ready() then
			break
		end
		if t > 30 then
			break
		end
		task.wait(0.1)
	end
	screen.setProgress(1, "Готово! ❄")
	task.wait(0.35)
	screen.fadeOut()
end

return LoadingScreen
