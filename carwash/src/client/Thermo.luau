-- Термометр внизу экрана, настройка кондиционеров, круги действия кондиционеров
-- и анимация автомоек-порталов.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local C = UI.C

local Thermo = {}

local player = Players.LocalPlayer
local gui = UI.gui

-- ---------------- термометр ----------------
local T_MIN, T_MAX = 0, 45
local holder = UI.frame(gui, UDim2.fromOffset(92, 200), UDim2.new(0, 16, 1, -214), C.white, 1)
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

local shown = 24
local function colorFor(t: number): Color3
	if t < Config.TEMP_MIN_OK then
		return Color3.fromRGB(70, 150, 255)
	elseif t > Config.TEMP_MAX_OK then
		return Color3.fromRGB(240, 70, 60)
	end
	return Color3.fromRGB(60, 200, 110)
end

-- ---------------- панель кондиционера ----------------
local acSet = Remotes.event("AcSet")
local panel = UI.panel(gui, UDim2.fromOffset(330, 170), UDim2.new(0.5, -165, 0.5, -60))
panel.Visible = false
panel.ZIndex = 15
local acTitle = UI.text(panel, "❄️ Кондиционер", UDim2.new(1, -60, 0, 34), UDim2.fromOffset(14, 12), C.deep)
local _t = acTitle
UI.button(panel, "✕", UDim2.fromOffset(34, 34), UDim2.new(1, -46, 0, 12), C.red, Color3.fromRGB(190, 40, 60), function()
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
		local t = player:GetAttribute("Temp") or workspace:GetAttribute("Temp") or 24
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
