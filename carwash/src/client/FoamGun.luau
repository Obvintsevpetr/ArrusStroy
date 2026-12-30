-- Пенный пистолет: красивая круглая кнопка внизу справа. Когда кто-то уезжает без оплаты,
-- кнопка пульсирует. Нажми её (или X) — включится прицел, затем кликни/тапни по машине.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage.Shared
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local Hud = require(script.Parent.Hud)
local C = UI.C

local FoamGun = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local foamEvent = Remotes.event("Foam")
local gui = UI.gui

local RANGE = 170

-- ---------------- кнопка ----------------
local holder = Instance.new("Frame")
holder.BackgroundTransparency = 1
holder.Size = UDim2.fromOffset(112, 132)
holder.Position = UDim2.new(1, -136, 1, -150)
holder.Parent = gui

-- пульсирующее свечение
local glow = UI.frame(holder, UDim2.fromOffset(112, 112), nil, C.red, 0.5)
UI.corner(glow, 56)
glow.Visible = false

local btn = Instance.new("TextButton")
btn.AutoButtonColor = false
btn.Text = ""
btn.Size = UDim2.fromOffset(96, 96)
btn.Position = UDim2.fromOffset(8, 8)
btn.BackgroundColor3 = C.white
btn.Parent = holder
UI.corner(btn, 48)
UI.grad(btn, Color3.fromRGB(120, 230, 255), Color3.fromRGB(20, 110, 210), 120)
local ring = UI.stroke(btn, C.white, 4, 0)
local shine = UI.frame(btn, UDim2.fromOffset(60, 22), UDim2.fromOffset(18, 8), C.white, 0.6)
UI.corner(shine, 11)

-- рисованный пистолет из деталей интерфейса
local gun = UI.frame(btn, UDim2.fromOffset(64, 48), UDim2.fromOffset(16, 26), C.white, 1)
local barrel = UI.frame(gun, UDim2.fromOffset(42, 14), UDim2.fromOffset(16, 8), C.gold)
UI.corner(barrel, 6)
UI.stroke(barrel, C.deep, 2)
local tank = UI.frame(gun, UDim2.fromOffset(22, 18), UDim2.fromOffset(20, -10), Color3.fromRGB(240, 250, 255))
UI.corner(tank, 9)
UI.stroke(tank, C.deep, 2)
local foamIn = UI.frame(tank, UDim2.new(1, -6, 0.6, 0), UDim2.new(0, 3, 0.4, -2), C.aqua)
UI.corner(foamIn, 6)
local grip = UI.frame(gun, UDim2.fromOffset(14, 26), UDim2.fromOffset(18, 18), Color3.fromRGB(40, 45, 60))
grip.Rotation = 12
UI.corner(grip, 5)
UI.stroke(grip, C.deep, 2)
local muzzle = UI.frame(gun, UDim2.fromOffset(12, 18), UDim2.fromOffset(54, 6), C.red)
UI.corner(muzzle, 5)
UI.stroke(muzzle, C.deep, 2)
-- пузырьки у дула
for i = 1, 3 do
	local b = UI.frame(gun, UDim2.fromOffset(6 + i * 2, 6 + i * 2), UDim2.fromOffset(64 + i * 4, -2 - i * 7), C.white, 0.1)
	UI.corner(b, 10)
end

local label = UI.text(holder, "Пена [X]", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 108), C.white)
local lst = Instance.new("UIStroke")
lst.Thickness = 2
lst.Color = C.deep
lst.Parent = label

local count = UI.badge(btn)
count.Size = UDim2.fromOffset(28, 28)

local scale = Instance.new("UIScale")
scale.Parent = holder

-- ---------------- прицел ----------------
local aiming = false
local aimGui = UI.frame(gui, UDim2.fromOffset(70, 70), nil, C.white, 1)
aimGui.AnchorPoint = Vector2.new(0.5, 0.5)
aimGui.Visible = false
aimGui.ZIndex = 30
local aimRing = UI.frame(aimGui, UDim2.fromScale(1, 1), nil, C.white, 1)
UI.corner(aimRing, 35)
UI.stroke(aimRing, C.red, 4, 0)
for _, r in ipairs({ { 0.5, 0, 4, 18 }, { 0.5, 1, 4, 18 }, { 0, 0.5, 18, 4 }, { 1, 0.5, 18, 4 } }) do
	local l = UI.frame(aimGui, UDim2.fromOffset(r[3], r[4]), UDim2.fromScale(r[1], r[2]), C.red)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
end
local aimHint = UI.text(gui, "🎯 Кликни по машине-беглецу!", UDim2.fromOffset(360, 34), UDim2.new(0.5, -180, 0, 140), C.gold)
local ast = Instance.new("UIStroke")
ast.Thickness = 2.5
ast.Color = C.deep
ast.Parent = aimHint
aimHint.Visible = false

local function runaways(): { Model }
	local out = {}
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return out
	end
	for _, plot in ipairs(plots:GetChildren()) do
		local cars = plot:FindFirstChild("Cars")
		if cars then
			for _, c in ipairs(cars:GetChildren()) do
				if c:IsA("Model") and c:GetAttribute("State") == "runaway" then
					table.insert(out, c)
				end
			end
		end
	end
	return out
end

local function setAim(on: boolean)
	aiming = on
	aimGui.Visible = on
	aimHint.Visible = on
	UserInputService.MouseIconEnabled = not on
	ring.Color = on and C.gold or C.white
end

-- ---------------- выстрел ----------------
local function splat(pos: Vector3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	e.Size = NumberSequence.new(1.5, 4)
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Speed = NumberRange.new(8, 16)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = p
	e:Emit(40)
	Sfx.at(p, "splat", 0.9)
	game:GetService("Debris"):AddItem(p, 2)
end

local cooldown = 0

local function shoot(screenPos: Vector2)
	if os.clock() < cooldown then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	cooldown = os.clock() + 0.6
	local ray = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	-- цель: беглец, ближайший к лучу прицела
	local target: Model? = nil
	local best = 14
	for _, c in ipairs(runaways()) do
		local pos = c:GetPivot().Position
		local along = (pos - ray.Origin):Dot(ray.Direction)
		if along > 0 then
			local closest = ray.Origin + ray.Direction * along
			local miss = (closest - pos).Magnitude
			if miss < best and (pos - root.Position).Magnitude < RANGE then
				best = miss
				target = c
			end
		end
	end
	local from = (root.CFrame * CFrame.new(1, 1.5, -1.5)).Position
	local aimPoint = target and target:GetPivot().Position or (ray.Origin + ray.Direction * 80)
	-- пенный шар
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 1.8
	ball.Color = Color3.fromRGB(250, 252, 255)
	ball.Material = Enum.Material.SmoothPlastic
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CFrame = CFrame.new(from)
	ball.Parent = workspace
	local trail = Instance.new("ParticleEmitter")
	trail.Texture = "rbxasset://textures/particles/smoke_main.dds"
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	trail.Size = NumberSequence.new(1, 0)
	trail.Lifetime = NumberRange.new(0.3)
	trail.Rate = 60
	trail.Speed = NumberRange.new(0)
	trail.Parent = ball
	scale.Scale = 0.85
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.spawn(function()
		local pos = from
		local speed = 170
		local t0 = os.clock()
		while os.clock() - t0 < 1.5 do
			local dt = RunService.Heartbeat:Wait()
			local goal = target and target.Parent and target:GetPivot().Position + Vector3.new(0, 1.5, 0) or aimPoint
			local dir = goal - pos
			if dir.Magnitude <= speed * dt + 1 then
				pos = goal
				break
			end
			pos += dir.Unit * speed * dt
			ball.CFrame = CFrame.new(pos)
		end
		ball:Destroy()
		splat(pos)
		if target and target.Parent and target:GetAttribute("State") == "runaway" then
			foamEvent:FireServer(target:GetAttribute("Id"), target:GetPivot().Position)
		elseif not target then
			Hud.toast("Мимо! Целься в машину-беглеца", "info")
		end
	end)
end

btn.Activated:Connect(function()
	UI.play("click")
	if #runaways() == 0 then
		Hud.toast("Сейчас никто не убегает. Кнопка замигает, когда кто-то уедет без оплаты", "info")
		return
	end
	setAim(not aiming)
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if input.KeyCode == Enum.KeyCode.X and not gp then
		if #runaways() > 0 then
			setAim(not aiming)
		end
		return
	end
	if aiming and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		if gp then
			return
		end
		local p = input.Position
		shoot(Vector2.new(p.X, p.Y))
	end
end)

function FoamGun.start()
	RunService.RenderStepped:Connect(function()
		local list = runaways()
		local n = #list
		count.Visible = n > 0
		count.Text = tostring(n)
		glow.Visible = n > 0
		if n > 0 then
			local k = (math.sin(os.clock() * 7) + 1) / 2
			glow.Size = UDim2.fromOffset(112 + k * 26, 112 + k * 26)
			glow.Position = UDim2.fromOffset(-k * 13, -k * 13)
			glow.BackgroundTransparency = 0.35 + k * 0.5
			if not aiming then
				scale.Scale = 1 + k * 0.08
			end
		elseif aiming then
			setAim(false)
		end
		if aiming then
			local m = UserInputService:GetMouseLocation()
			aimGui.Position = UDim2.fromOffset(m.X, m.Y)
			aimGui.Rotation = os.clock() * 60
		end
	end)
end

return FoamGun
