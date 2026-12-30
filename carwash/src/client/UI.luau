-- Набор элементов интерфейса в «водном» стиле: бирюза, голубой, белый, мягкие тени.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local UI = {}

UI.C = {
	deep = Color3.fromRGB(10, 70, 140),
	blue = Color3.fromRGB(25, 130, 230),
	sky = Color3.fromRGB(80, 190, 255),
	teal = Color3.fromRGB(20, 200, 210),
	aqua = Color3.fromRGB(120, 240, 245),
	white = Color3.fromRGB(255, 255, 255),
	ink = Color3.fromRGB(20, 45, 80),
	soft = Color3.fromRGB(235, 248, 255),
	green = Color3.fromRGB(50, 205, 110),
	red = Color3.fromRGB(240, 75, 80),
	gold = Color3.fromRGB(255, 205, 60),
	orange = Color3.fromRGB(255, 150, 40),
	grey = Color3.fromRGB(150, 165, 185),
}
local C = UI.C

UI.FONT = Enum.Font.FredokaOne
UI.FONT2 = Enum.Font.GothamBold

UI.mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local player = Players.LocalPlayer
UI.gui = Instance.new("ScreenGui")
UI.gui.Name = "CarWashUI"
UI.gui.ResetOnSpawn = false
UI.gui.IgnoreGuiInset = true
UI.gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
UI.gui.Parent = player:WaitForChild("PlayerGui")

-- ---------------- звуки ----------------
-- общая группа: через неё идут все звуки игры
UI.master = Instance.new("SoundGroup")
UI.master.Name = "CarWash"
UI.master.Volume = 1
UI.master.Parent = SoundService

local function snd(id: string, vol: number, pitch: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch
	s.SoundGroup = UI.master
	s.Parent = SoundService
	return s
end
local sounds = {
	click = snd("rbxasset://sounds/button.wav", 0.5, 1.1),
	ping = snd("rbxasset://sounds/electronicpingshort.wav", 0.5, 1.2),
	coin = snd("rbxassetid://9113728049", 0.6, 1.1),
	bad = snd("rbxasset://sounds/electronicpingshort.wav", 0.4, 0.6),
}
UI.soundOn = true
function UI.setSound(on: boolean)
	UI.soundOn = on
	UI.master.Volume = on and 1 or 0
end
function UI.play(name: string)
	if UI.soundOn and sounds[name] then
		sounds[name]:Play()
	end
end

-- ---------------- базовые элементы ----------------
function UI.corner(parent: Instance, r: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 14)
	c.Parent = parent
	return c
end

function UI.stroke(parent: Instance, color: Color3?, th: number?, tr: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or C.white
	s.Thickness = th or 2
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UI.grad(parent: Instance, a: Color3, b: Color3, rot: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rot or 90
	g.Parent = parent
	return g
end

function UI.pad(parent: Instance, p: number)
	local u = Instance.new("UIPadding")
	u.PaddingLeft = UDim.new(0, p)
	u.PaddingRight = UDim.new(0, p)
	u.PaddingTop = UDim.new(0, p)
	u.PaddingBottom = UDim.new(0, p)
	u.Parent = parent
end

function UI.list(parent: Instance, gap: number, horizontal: boolean?, align: Enum.HorizontalAlignment?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, gap)
	l.FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	l.SortOrder = Enum.SortOrder.LayoutOrder
	if align then
		l.HorizontalAlignment = align
	end
	l.Parent = parent
	return l
end

function UI.frame(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?, tr: number?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos or UDim2.new()
	f.BackgroundColor3 = color or C.white
	f.BackgroundTransparency = tr or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function UI.text(parent: Instance, text: string, size: UDim2, pos: UDim2?, color: Color3?, font: Enum.Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos or UDim2.new()
	t.Text = text
	t.TextColor3 = color or C.white
	t.Font = font or UI.FONT
	t.TextScaled = true
	t.RichText = true
	t.Parent = parent
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize = 30
	lim.Parent = t
	return t
end

-- «водяная» панель: градиент, блик сверху, белая обводка
function UI.panel(parent: Instance, size: UDim2, pos: UDim2?): Frame
	local f = UI.frame(parent, size, pos, C.white)
	UI.corner(f, 20)
	UI.grad(f, Color3.fromRGB(235, 250, 255), Color3.fromRGB(195, 232, 255), 90)
	UI.stroke(f, C.white, 3, 0.1)
	local shine = UI.frame(f, UDim2.new(1, -24, 0, 10), UDim2.fromOffset(12, 6), C.white, 0.45)
	UI.corner(shine, 6)
	return f
end

-- Надпись кнопки отдельным слоем: UIGradient самой кнопки красит и её текст,
-- из-за чего белые буквы сливались с фоном. Код может менять b.Text и b.TextColor3 как обычно.
local function caption(b: TextButton, maxSize: number?, outline: Color3?)
	local l = Instance.new("TextLabel")
	l.Name = "Caption"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.TextScaled = true
	l.RichText = b.RichText
	l.Font = b.Font
	l.Text = b.Text
	l.TextColor3 = b.TextColor3
	l.Active = false
	l.Parent = b
	if maxSize then
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = maxSize
		lim.Parent = l
	end
	if outline then
		local st = Instance.new("UIStroke")
		st.Thickness = 1.5
		st.Color = outline
		st.Transparency = 0.45
		st.Parent = l
	end
	b.TextTransparency = 1
	b:GetPropertyChangedSignal("Text"):Connect(function()
		l.Text = b.Text
	end)
	b:GetPropertyChangedSignal("TextColor3"):Connect(function()
		l.TextColor3 = b.TextColor3
	end)
end

-- кнопка с градиентом, тенью и «пружинкой» при нажатии
function UI.button(parent: Instance, text: string, size: UDim2, pos: UDim2?, c1: Color3?, c2: Color3?, onClick: (() -> ())?): TextButton
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = size
	holder.Position = pos or UDim2.new()
	holder.Parent = parent
	local shadow = UI.frame(holder, UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 4), Color3.fromRGB(0, 40, 90), 0.55)
	UI.corner(shadow, 14)
	local b = Instance.new("TextButton")
	b.Name = "Button"
	b.AutoButtonColor = false
	b.Size = UDim2.fromScale(1, 1)
	b.BackgroundColor3 = C.white
	b.Text = text
	b.TextColor3 = C.white
	b.Font = UI.FONT
	b.TextScaled = true
	b.RichText = true
	b.Parent = holder
	UI.corner(b, 14)
	UI.grad(b, c1 or C.sky, c2 or C.blue, 90)
	UI.stroke(b, C.white, 2, 0.2)
	local tsc = Instance.new("UITextSizeConstraint")
	tsc.MaxTextSize = 26
	tsc.Parent = b
	local tp = Instance.new("UIPadding")
	tp.PaddingLeft = UDim.new(0, 8)
	tp.PaddingRight = UDim.new(0, 8)
	tp.PaddingTop = UDim.new(0, 4)
	tp.PaddingBottom = UDim.new(0, 4)
	tp.Parent = b
	caption(b, 26, C.ink)
	local ts = Instance.new("UIScale")
	ts.Parent = holder
	b.MouseEnter:Connect(function()
		TweenService:Create(ts, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(ts, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(ts, TweenInfo.new(0.06), { Scale = 0.93 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(ts, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	if onClick then
		b.Activated:Connect(function()
			UI.play("click")
			onClick()
		end)
	end
	return b
end

function UI.setButtonColors(b: TextButton, c1: Color3, c2: Color3)
	local g = b:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new(c1, c2)
	end
end

-- круглая кнопка-иконка (боковые и нижние кнопки HUD)
function UI.round(parent: Instance, icon: string, label: string, size: number, pos: UDim2, c1: Color3, c2: Color3, onClick: () -> ()): (TextButton, Frame)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size + 18)
	holder.Position = pos
	holder.Parent = parent
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = C.white
	b.Text = icon
	b.TextScaled = true
	b.Font = UI.FONT
	b.TextColor3 = C.white
	b.Parent = holder
	UI.corner(b, size)
	UI.grad(b, c1, c2, 90)
	UI.stroke(b, C.white, 3, 0)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, size * 0.18)
	p.PaddingBottom = UDim.new(0, size * 0.18)
	p.Parent = b
	caption(b, nil, nil)
	local t = UI.text(holder, label, UDim2.new(1, 24, 0, 18), UDim2.new(0, -12, 0, size), C.white)
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = C.deep
	st.Parent = t
	local ts = Instance.new("UIScale")
	ts.Parent = holder
	b.MouseEnter:Connect(function()
		TweenService:Create(ts, TweenInfo.new(0.12), { Scale = 1.08 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(ts, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		UI.play("click")
		ts.Scale = 0.88
		TweenService:Create(ts, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		onClick()
	end)
	return b, holder
end

-- маленький красный значок на кнопке
function UI.badge(parent: Instance): TextLabel
	local t = UI.text(parent, "!", UDim2.fromOffset(22, 22), UDim2.new(1, -16, 0, -4), C.white)
	t.BackgroundTransparency = 0
	t.BackgroundColor3 = C.red
	t.ZIndex = 5
	UI.corner(t, 11)
	UI.stroke(t, C.white, 2)
	t.Visible = false
	return t
end

function UI.money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return "$" .. (out:gsub("^ ", ""))
end

function UI.tween(obj: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

return UI
