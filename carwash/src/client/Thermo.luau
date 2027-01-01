-- Прибор-термометр: градусы видны, только когда измеришь. Плохая температура — прибор
-- показывает, что делать (заказать кондиционер). Ещё здесь настройка кондиционеров,
-- круги их действия и анимация автомоек-порталов.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local Art = require(script.Parent.Art)
local Tablet = require(script.Parent.Tablet)
local C = UI.C

local Thermo = {}

local player = Players.LocalPlayer
local gui = UI.gui

-- ---------------- термометр ----------------
local T_MIN, T_MAX = 0, 45
local holder = UI.frame(gui, UDim2.fromOffset(92, 200), UDim2.new(0, -130, 0.5, -100), C.white, 1)
holder.Visible = false
local plate = UI.panel(holder, UDim2.fromOffset(92, 200))
local _ = plate
local tube = UI.frame(holder, UDim2.fromOffset(22, 124), UDim2.fromOffset(18, 16), Color3.fromRGB(230, 240, 250))
UI.corner(tube, 11)
UI.stroke(tube, C.deep, 2, 0.2)
-- зона комфорта
local function yOf(t: number): number
	return 1 - (t - T_MIN) / (T_MAX - T_MIN)
end
local band = UI.frame(tube, UDim2.new(1, 0, yOf(Config.TEMP_MIN_OK) - yOf(Config.TEMP_MAX_OK), 0), UDim2.new(0, 0, yOf(Config.TEMP_MAX_OK), 0), C.green, 0.65)
local _b = band
local fill = UI.frame(tube, UDim2.new(1, -8, 0.5, 0), UDim2.new(0, 4, 0.5, 0), C.red)
fill.AnchorPoint = Vector2.new(0, 0)
UI.corner(fill, 7)
local bulb = UI.frame(holder, UDim2.fromOffset(38, 38), UDim2.fromOffset(10, 132), C.red)
UI.corner(bulb, 19)
UI.stroke(bulb, C.deep, 2, 0.2)
-- деления
for _, t in ipairs({ 0, 10, 20, 30, 40 }) do
	local y = 16 + 124 * yOf(t)
	UI.frame(holder, UDim2.fromOffset(8, 2), UDim2.fromOffset(42, y), C.deep, 0.3)
	local l = UI.text(holder, tostring(t), UDim2.fromOffset(26, 14), UDim2.fromOffset(52, y - 7), C.deep, UI.FONT2)
	l.TextXAlignment = Enum.TextXAlignment.Left
end
local valueText = UI.text(holder, "24°", UDim2.fromOffset(84, 22), UDim2.fromOffset(4, 172), C.deep)
local mood = UI.text(holder, "🙂", UDim2.fromOffset(30, 30), UDim2.fromOffset(52, 136), C.white)

local shown = 10
local reading: number? = nil -- что показал прибор в последний раз
local function colorFor(t: number): Color3
	if t < Config.TEMP_MIN_OK then
		return Color3.fromRGB(70, 150, 255)
	elseif t > Config.TEMP_MAX_OK then
		return Color3.fromRGB(240, 70, 60)
	end
	return Color3.fromRGB(60, 200, 110)
end

-- ---------------- прибор в руке ----------------
-- пирометр: рукоять, корпус, экранчик с градусами, красный луч
local device = Instance.new("Model")
device.Name = "Thermometer"
local function piece(size: Vector3, off: CFrame, color: Color3, mat: Enum.Material?, ball: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if ball then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p:SetAttribute("Off", off)
	p.Parent = device
	return p
end
local YELLOW, INK = Color3.fromRGB(255, 195, 40), Color3.fromRGB(38, 42, 52)
piece(Vector3.new(0.42, 0.55, 1), CFrame.new(0, 0.3, -0.2), YELLOW)
piece(Vector3.new(0.44, 0.6, 0.6), CFrame.new(0, 0.3, -0.72), YELLOW, nil, true)
piece(Vector3.new(0.36, 0.9, 0.42), CFrame.new(0, -0.25, 0.1) * CFrame.Angles(math.rad(-14), 0, 0), INK)
piece(Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.34, -1.02), INK, nil, true)
piece(Vector3.new(0.14, 0.2, 0.12), CFrame.new(0, -0.02, -0.3), Color3.fromRGB(230, 60, 60))
local screenPart = piece(Vector3.new(0.38, 0.4, 0.04), CFrame.new(0, 0.36, 0.32), Color3.fromRGB(20, 32, 44))
local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Back
sg.LightInfluence = 0
sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
sg.PixelsPerStud = 200
sg.Parent = screenPart
local devText = Instance.new("TextLabel")
devText.Size = UDim2.fromScale(1, 1)
devText.BackgroundTransparency = 1
devText.TextScaled = true
devText.Font = Enum.Font.FredokaOne
devText.TextColor3 = Color3.fromRGB(120, 255, 190)
devText.Text = "--"
devText.Parent = sg
local laser = piece(Vector3.new(0.05, 0.05, 1), CFrame.new(), Color3.fromRGB(255, 50, 50), Enum.Material.Neon)
local wave = Instance.new("Part") -- кольцо замера на полу
wave.Shape = Enum.PartType.Cylinder
wave.Anchored = true
wave.CanCollide = false
wave.CanQuery = false
wave.CastShadow = false
wave.Material = Enum.Material.Neon
wave.Transparency = 1

local function hasAC(): boolean
	local i = player:GetAttribute("Plot")
	local plots = workspace:FindFirstChild("Plots")
	local plot = i and plots and plots:FindFirstChild("Plot" .. i)
	local items = plot and plot:FindFirstChild("Items")
	for _, m in ipairs(items and items:GetChildren() or {}) do
		local id = m:GetAttribute("Id")
		if type(id) == "string" and string.sub(id, 1, 3) == "ac_" then
			return true
		end
	end
	return false
end

-- что делать, если температура плохая: 🥵 ➜ кондиционер ➜ 🙂
local advice = UI.panel(gui, UDim2.fromOffset(420, 190), UDim2.new(0.5, -210, 0.5, -60))
advice.Visible = false
advice.ZIndex = 14
local advRow = UI.frame(advice, UDim2.new(1, -20, 0, 100), UDim2.fromOffset(10, 14), C.white, 1)
UI.list(advRow, 6, true, Enum.HorizontalAlignment.Center).VerticalAlignment = Enum.VerticalAlignment.Center
local advFace = UI.text(advRow, "🥵", UDim2.fromOffset(76, 76), nil, C.white)
UI.text(advRow, "➡️", UDim2.fromOffset(40, 50), nil, C.orange)
local advItem = UI.frame(advRow, UDim2.fromOffset(112, 100), nil, C.white, 0.3)
UI.corner(advItem, 20)
Art.item(advItem, "ac_small", UDim2.fromScale(1, 1))
UI.text(advRow, "➡️", UDim2.fromOffset(40, 50), nil, C.orange)
UI.text(advRow, "🙂", UDim2.fromOffset(76, 76), nil, C.white)
for _, l in ipairs(advRow:GetChildren()) do
	local lim = l:FindFirstChildOfClass("UITextSizeConstraint")
	for i, c in ipairs(advRow:GetChildren()) do
		if c == l and l:IsA("GuiObject") then
			l.LayoutOrder = i
		end
	end
	if lim then
		lim.MaxTextSize = 70
	end
end
local advBuy = UI.button(advice, "🛒 ❄️ " .. UI.money(Config.Items.ac_small.Price), UDim2.fromOffset(280, 54), UDim2.new(0.5, -140, 1, -68), C.green, Color3.fromRGB(30, 160, 90), function()
	advice.Visible = false
	if not hasAC() then
		Tablet.openItem("ac_small")
	end
end)
UI.button(advice, "X", UDim2.fromOffset(36, 36), UDim2.new(1, -46, 0, 10), C.red, Color3.fromRGB(190, 40, 60), function()
	advice.Visible = false
end)

local measuring = false
local token = 0
local pose = 0 -- насколько поднята рука с прибором
local ARM: { [string]: CFrame } = {
	RightShoulder = CFrame.Angles(math.rad(85), 0, 0),
	["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(86)),
}

local function measure()
	if measuring or player:GetAttribute("Carrying") or not player.Character then
		return
	end
	measuring = true
	token += 1
	local my = token
	advice.Visible = false
	reading = nil
	devText.Text = "--"
	laser.Transparency = 0.25
	device.Parent = workspace
	-- три писка, кольцо расходится по полу
	for k = 1, 3 do
		UI.play("click")
		devText.Text = string.rep("•", k)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			wave.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, math.rad(90))
			wave.Size = Vector3.new(0.06, 2, 2)
			wave.Color = C.aqua
			wave.Transparency = 0.35
			wave.Parent = workspace
			UI.tween(wave, 0.5, { Size = Vector3.new(0.06, 15, 15), Transparency = 1 })
		end
		task.wait(0.5)
	end
	local t = player:GetAttribute("Temp") or workspace:GetAttribute("Temp") or 24
	reading = t
	shown = 10
	laser.Transparency = 1
	devText.Text = ("%d°"):format(math.floor(t + 0.5))
	local hot, cold = t > Config.TEMP_MAX_OK, t < Config.TEMP_MIN_OK
	devText.TextColor3 = hot and Color3.fromRGB(255, 120, 100) or cold and Color3.fromRGB(120, 200, 255) or Color3.fromRGB(120, 255, 190)
	UI.play(if hot or cold then "bad" else "ping")
	holder.Visible = true
	holder.Position = UDim2.new(0, -130, 0.5, -100)
	UI.tween(holder, 0.4, { Position = UDim2.new(0, 112, 0.5, -100) }, Enum.EasingStyle.Back)
	if (hot or cold) and player:GetAttribute("Plot") then
		advFace.Text = hot and "🥵" or "🥶"
		if hasAC() then
			-- кондиционер уже есть — его надо настроить
			advBuy.Text = Art.keys() and "❄️ 🔧 [T]" or "❄️ 🔧"
		elseif (player:GetAttribute("Level") or 1) < Config.Items.ac_small.Level then
			advBuy.Text = ("🔒 ⭐ %d"):format(Config.Items.ac_small.Level)
		else
			advBuy.Text = "🛒 ❄️ " .. UI.money(Config.Items.ac_small.Price)
		end
		advice.Visible = true
		local sc = advice:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Parent = advice
		sc.Scale = 0.5
		UI.tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	measuring = false
	task.wait(6)
	if token ~= my then
		return
	end
	UI.tween(holder, 0.3, { Position = UDim2.new(0, -130, 0.5, -100) })
	device.Parent = nil
	task.wait(0.3)
	if token == my then
		holder.Visible = false
		reading = nil
	end
end

-- прибор держится в правой руке (или перед камерой от первого лица)
local function hold(dt: number)
	local on = device.Parent ~= nil
	pose = math.clamp(pose + (on and dt or -dt) * 6, 0, 1)
	if not on then
		return
	end
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local arm = ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm")) :: BasePart?
	local cam = workspace.CurrentCamera.CFrame
	if not root or not arm then
		return
	end
	local base
	if (cam.Position - (root.Position + Vector3.new(0, 1.5, 0))).Magnitude < 1.6 then
		base = cam * CFrame.new(0.9, -0.8, -1.7)
	else
		base = CFrame.new(arm.Position) * root.CFrame.Rotation * CFrame.new(0, 0.1, -0.55)
	end
	for _, p in ipairs(device:GetChildren()) do
		if p:IsA("BasePart") and p ~= laser then
			p.CFrame = base * (p:GetAttribute("Off") :: CFrame)
		end
	end
	local a = (base * CFrame.new(0, 0.34, -1.2)).Position
	local b = (base * CFrame.new(0, -2.2, -11)).Position
	laser.Size = Vector3.new(0.05, 0.05, (b - a).Magnitude)
	laser.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- ---------------- панель кондиционера ----------------
local acSet = Remotes.event("AcSet")
local panel = UI.panel(gui, UDim2.fromOffset(330, 170), UDim2.new(0.5, -165, 0.5, -60))
panel.Visible = false
panel.ZIndex = 15
local acTitle = UI.text(panel, "❄️ Кондиционер", UDim2.new(1, -60, 0, 34), UDim2.fromOffset(14, 12), C.deep)
local _t = acTitle
UI.button(panel, "X", UDim2.fromOffset(34, 34), UDim2.new(1, -46, 0, 12), C.red, Color3.fromRGB(190, 40, 60), function()
	panel.Visible = false
end)
local acValue = UI.text(panel, "22°C", UDim2.fromOffset(120, 50), UDim2.new(0.5, -60, 0, 54), C.blue)
local acInfo = UI.text(panel, "", UDim2.new(1, -24, 0, 22), UDim2.fromOffset(12, 108), Color3.fromRGB(70, 95, 130), UI.FONT2)
local current: Model? = nil
local function setVal(v: number)
	if not current then
		return
	end
	v = math.clamp(v, Config.AC_MIN, Config.AC_MAX)
	current:SetAttribute("Set", v) -- сразу на экране; сервер подтвердит
	acValue.Text = ("%d°C"):format(v)
	acSet:FireServer(current, v)
end
UI.button(panel, "−", UDim2.fromOffset(56, 50), UDim2.fromOffset(30, 54), C.sky, C.blue, function()
	if current then
		setVal((current:GetAttribute("Set") or 22) - 1)
	end
end)
UI.button(panel, "+", UDim2.fromOffset(56, 50), UDim2.new(1, -86, 0, 54), Color3.fromRGB(255, 160, 90), C.red, function()
	if current then
		setVal((current:GetAttribute("Set") or 22) + 1)
	end
end)
local presets = UI.frame(panel, UDim2.new(1, -24, 0, 30), UDim2.new(0, 12, 1, -38), C.white, 1)
UI.list(presets, 6, true, Enum.HorizontalAlignment.Center)
for _, v in ipairs({ 18, 21, 24, 27 }) do
	UI.button(presets, ("%d°"):format(v), UDim2.fromOffset(66, 28), nil, C.aqua, C.teal, function()
		setVal(v)
	end)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "AcSetup" then
		return
	end
	local m = prompt:FindFirstAncestorOfClass("Model")
	if not m then
		return
	end
	current = m
	local it = Config.Items[m:GetAttribute("Id")]
	acInfo.Text = it and ("Радиус %d · мощность ±%d°C · комфорт 18–28°C"):format(it.Radius, it.Power) or ""
	acValue.Text = ("%d°C"):format(m:GetAttribute("Set") or 22)
	panel.Visible = true
	local sc = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = panel
	sc.Scale = 0.6
	UI.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end)

-- ---------------- круги действия кондиционеров ----------------
local rings: { [Model]: Part } = {}

local function ringFor(m: Model)
	local it = Config.Items[m:GetAttribute("Id") or ""]
	if not it or not it.Radius or rings[m] then
		return
	end
	local r = Instance.new("Part")
	r.Shape = Enum.PartType.Cylinder
	r.Anchored = true
	r.CanCollide = false
	r.CanQuery = false
	r.CastShadow = false
	r.Material = Enum.Material.Neon
	r.Transparency = 1
	r.Size = Vector3.new(0.05, it.Radius * 2, it.Radius * 2)
	r.Parent = workspace
	rings[m] = r
	m.AncestryChanged:Connect(function()
		if not m.Parent then
			r:Destroy()
			rings[m] = nil
		end
	end)
end

local function watchItems(folder: Instance)
	for _, c in ipairs(folder:GetChildren()) do
		if c:IsA("Model") then
			task.defer(ringFor, c)
		end
	end
	folder.ChildAdded:Connect(function(c)
		if c:IsA("Model") then
			task.defer(ringFor, c)
		end
	end)
end

-- ---------------- автомойки ----------------
local function gantries(): { Model }
	local out = {}
	local plots = workspace:FindFirstChild("Plots")
	if plots then
		for _, plot in ipairs(plots:GetChildren()) do
			local bays = plot:FindFirstChild("Bays")
			if bays then
				for _, bay in ipairs(bays:GetChildren()) do
					local g = bay:FindFirstChild("Gantry")
					if g then
						table.insert(out, g)
					end
				end
			end
		end
	end
	return out
end

function Thermo.start()
	Hud.onMeasure = function()
		task.spawn(measure)
	end
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.V then
			task.spawn(measure)
		end
	end)
	-- рука с прибором поднята вперёд поверх анимации ходьбы
	RunService.PreSimulation:Connect(function()
		if pose <= 0 or not player.Character then
			return
		end
		for _, d in ipairs(player.Character:GetDescendants()) do
			local cf = ARM[d.Name]
			if cf and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then
				(d :: any).Transform = ((d :: any).Transform :: CFrame):Lerp(cf, pose)
			end
		end
	end)
	local plots = workspace:WaitForChild("Plots")
	for _, plot in ipairs(plots:GetChildren()) do
		local items = plot:WaitForChild("Items", 10)
		if items then
			watchItems(items)
		end
	end
	local acc = 0
	local gList: { Model } = {}
	RunService.RenderStepped:Connect(function(dt)
		-- термометр
		hold(dt)
		-- клиентам жарко или холодно — кнопка прибора просит замер
		Hud.thermoBadge.Visible = player:GetAttribute("ClimateBad") ~= nil and reading == nil
		local t = reading or shown
		shown += (t - shown) * math.min(1, dt * 3)
		local col = colorFor(shown)
		local y = math.clamp(yOf(shown), 0, 1)
		fill.Position = UDim2.new(0, 4, y, 0)
		fill.Size = UDim2.new(1, -8, 1 - y, 6)
		fill.BackgroundColor3 = col
		bulb.BackgroundColor3 = col
		valueText.Text = ("%.1f°C"):format(shown)
		mood.Text = shown > Config.TEMP_MAX_OK and "🥵" or shown < Config.TEMP_MIN_OK and "🥶" or "🙂"
		-- круги кондиционеров видны, когда стоишь рядом
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		for m, r in pairs(rings) do
			local it = Config.Items[m:GetAttribute("Id") or ""]
			local pos = m:GetPivot().Position
			r.CFrame = CFrame.new(pos.X, pos.Y + 0.08, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
			local near = root and it and (root.Position - pos).Magnitude < it.Radius + 8
			local set = m:GetAttribute("Set") or 22
			local out = workspace:GetAttribute("Temp") or 24
			r.Color = set < out and Color3.fromRGB(120, 200, 255) or Color3.fromRGB(255, 160, 90)
			r.Transparency = near and 0.88 or 1
		end
		-- порталы: ездят вдоль машины и крутят щётки
		acc += dt
		if acc > 2 then
			acc = 0
			gList = gantries()
		end
		local now = workspace:GetServerTimeNow()
		for _, g in ipairs(gList) do
			local frame = g:FindFirstChild("Frame") :: Model?
			if frame and frame.PrimaryPart and g.PrimaryPart then
				local on = g:GetAttribute("On") == true
				local base = g.PrimaryPart.CFrame
				local spray = frame.PrimaryPart:FindFirstChild("Spray", true) :: ParticleEmitter?
				if spray then
					spray.Rate = on and 40 or 0
				end
				if on then
					local phase = (now - (g:GetAttribute("T0") or now)) * 0.9
					frame:PivotTo(base * CFrame.new(0, 0, math.sin(phase) * 8))
					for _, r in ipairs(frame:GetChildren()) do
						if r.Name == "Roller" and r:IsA("BasePart") then
							r.CFrame = r.CFrame * CFrame.Angles(dt * 12, 0, 0)
						end
					end
				end
			end
		end
	end)
end

return Thermo
