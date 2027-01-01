-- Мойка от первого лица. Подходишь к машине в боксе — камера сама переходит в вид
-- от первого лица, в руках появляется нужный инструмент (меняется по этапу сам).
-- Зажми ЛКМ (или кнопку «Мыть» на телефоне) и наводи на пятна.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local Hud = require(script.Parent.Hud)
local Grime = require(script.Parent.Grime)
local C = UI.C

local WashView = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local washEvent = Remotes.event("Wash")

local ENTER_DIST = 15
local LEAVE_DIST = 20

-- ---------------- модели инструментов в руках ----------------
local M = Enum.Material

local function vp(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, extra: any?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	if extra then
		for k, v in pairs(extra) do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local CYL = Enum.PartType.Cylinder
local SKIN = Color3.fromRGB(240, 196, 160)
local GLOVE = Color3.fromRGB(40, 170, 220)

local function egg(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = vp(parent, size, cf, color, mat)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- рука в перчатке
local function hand(m: Model, cf: CFrame)
	-- ладонь, пальцы, манжета и рукав из округлых деталей
	egg(m, Vector3.new(0.62, 0.52, 0.85), cf, GLOVE)
	for i = 0, 3 do
		egg(m, Vector3.new(0.2, 0.34, 0.26), cf * CFrame.new(-0.3, 0.12, -0.28 + i * 0.18), GLOVE)
	end
	egg(m, Vector3.new(0.22, 0.22, 0.46), cf * CFrame.new(0.26, 0.22, -0.2) * CFrame.Angles(0, math.rad(-20), 0), GLOVE)
	vp(m, Vector3.new(0.28, 0.6, 0.6), cf * CFrame.new(0, 0, 0.42) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 255, 255), M.SmoothPlastic, CYL)
	vp(m, Vector3.new(1.1, 0.36, 0.36), cf * CFrame.new(0.04, -0.06, 0.98) * CFrame.Angles(0, math.rad(87), math.rad(3)), SKIN, M.SmoothPlastic, CYL)
end

local TOOL_TINT = {
	Color3.fromRGB(255, 200, 40), -- 1 жёлтый
	Color3.fromRGB(30, 190, 210), -- 2 бирюзовый
	Color3.fromRGB(230, 60, 70), -- 3 красный
	Color3.fromRGB(150, 80, 240), -- 4 фиолетовый
}

-- Каждая модель строится вокруг точки (0,0,0) = место у камеры; вперёд — -Z.
-- Возвращает модель и точку сопла (Attachment) для струи.
local function buildTool(kind: string, level: number): (Model, Attachment?)
	local m = Instance.new("Model")
	m.Name = "Viewmodel"
	local tint = TOOL_TINT[level] or TOOL_TINT[1]
	local nozzle: Attachment? = nil
	local base = CFrame.new(1.25, -1.15, -2.2) * CFrame.Angles(0, math.rad(4), 0)
	if kind == "hose" or kind == "foam" then
		-- пистолет-мойка: рукоять, корпус, курок, длинная трубка-копьё
		local body = vp(m, Vector3.new(0.5, 0.62, 1.5), base, tint, M.SmoothPlastic)
		vp(m, Vector3.new(1.1, 0.46, 0.46), base * CFrame.new(0, -0.62, 0.42) * CFrame.Angles(math.rad(-14), 0, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(35, 40, 50), M.SmoothPlastic, CYL)
		-- скруглённые торцы корпуса, манометр, винты, гибкий шланг
		egg(m, Vector3.new(0.5, 0.62, 0.5), base * CFrame.new(0, 0, 0.75), tint)
		egg(m, Vector3.new(0.5, 0.62, 0.7), base * CFrame.new(0, 0, -0.75), tint)
		vp(m, Vector3.new(0.12, 0.42, 0.42), base * CFrame.new(-0.27, 0.05, 0.25), Color3.fromRGB(240, 244, 248), M.SmoothPlastic, CYL)
		vp(m, Vector3.new(0.03, 0.2, 0.03), base * CFrame.new(-0.34, 0.1, 0.25) * CFrame.Angles(math.rad(35), 0, 0), Color3.fromRGB(220, 50, 50), M.SmoothPlastic)
		for i = 0, 7 do
			vp(m, Vector3.new(0.42, 0.3, 0.3), base * CFrame.new(0, -1.15 - i * 0.12, 0.65 + i * 0.3) * CFrame.Angles(math.rad(-22 + i * 2), math.rad(90), 0), i % 2 == 0 and Color3.fromRGB(28, 30, 36) or Color3.fromRGB(48, 52, 60), M.Rubber, CYL)
		end
		vp(m, Vector3.new(0.14, 0.42, 0.18), base * CFrame.new(0, -0.42, -0.05) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(230, 230, 235), M.Metal)
		vp(m, Vector3.new(0.52, 0.1, 1.2), base * CFrame.new(0, 0.33, 0), Color3.fromRGB(255, 255, 255), M.SmoothPlastic)
		vp(m, Vector3.new(0.56, 0.08, 0.5), base * CFrame.new(0, 0.12, 0.2), Color3.fromRGB(20, 20, 25), M.SmoothPlastic)
		-- неоновая полоска-индикатор уровня
		vp(m, Vector3.new(0.53, 0.06, 0.8), base * CFrame.new(0, 0.05, -0.2), Color3.fromRGB(120, 240, 255), M.Neon)
		local lanceLen = 2.4 + level * 0.25
		vp(m, Vector3.new(lanceLen, 0.16, 0.16), base * CFrame.new(0, 0.12, -0.75 - lanceLen / 2) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(200, 205, 215), M.Metal, CYL)
		vp(m, Vector3.new(0.3, 0.26, 0.26), base * CFrame.new(0, 0.12, -0.9) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(35, 40, 50), M.SmoothPlastic, CYL)
		local tip = vp(m, Vector3.new(0.35, 0.24, 0.24), base * CFrame.new(0, 0.12, -0.75 - lanceLen) * CFrame.Angles(0, math.rad(90), 0), kind == "foam" and Color3.fromRGB(60, 140, 255) or tint, M.SmoothPlastic, CYL)
		if kind == "foam" then
			-- пенная насадка с прозрачным бачком
			local tank = vp(m, Vector3.new(1, 0.75, 0.75), base * CFrame.new(0, 0.62, -1.7) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(210, 235, 255), M.Glass, CYL, { Transparency = 0.35 })
			local _ = tank
			vp(m, Vector3.new(0.7, 0.58, 0.58), base * CFrame.new(0, 0.55, -1.7) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 252, 255), M.SmoothPlastic, CYL)
			vp(m, Vector3.new(0.18, 0.4, 0.4), base * CFrame.new(0, 1.05, -1.7) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 140, 255), M.SmoothPlastic, CYL)
			vp(m, Vector3.new(0.55, 0.42, 0.42), base * CFrame.new(0, 0.12, -0.75 - lanceLen - 0.1) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(60, 140, 255), M.SmoothPlastic, CYL)
		end
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(-0.2, 0, 0)
		att.Parent = tip
		nozzle = att
		hand(m, base * CFrame.new(0, -0.75, 0.55) * CFrame.Angles(math.rad(-14), 0, 0))
		local _ = body
	elseif kind == "brush" then
		-- щётка: ручка и голова с ворсом
		local b = CFrame.new(1.1, -1.25, -2.4) * CFrame.Angles(math.rad(-30), math.rad(8), 0)
		vp(m, Vector3.new(2.6, 0.22, 0.22), b * CFrame.new(0, 0, -0.6) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(230, 235, 240), M.SmoothPlastic, CYL)
		vp(m, Vector3.new(0.8, 0.3, 0.3), b * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, math.rad(90), 0), tint, M.SmoothPlastic, CYL)
		local head = vp(m, Vector3.new(1.3, 0.35, 0.55), b * CFrame.new(0, 0.05, -2), Color3.fromRGB(30, 120, 220), M.SmoothPlastic)
		for i = -2, 2 do
			for j = -1, 1 do
				vp(m, Vector3.new(0.12, 0.45, 0.12), head.CFrame * CFrame.new(i * 0.24, -0.38, j * 0.16), Color3.fromRGB(255, 255, 255), M.SmoothPlastic)
			end
		end
		vp(m, Vector3.new(1.34, 0.08, 0.58), head.CFrame * CFrame.new(0, 0.2, 0), Color3.fromRGB(120, 240, 255), M.Neon)
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, -0.6, 0)
		att.Parent = head
		nozzle = att
		hand(m, b * CFrame.new(0, -0.1, 0.5) * CFrame.Angles(0, 0, 0))
	elseif kind == "rag" then
		-- мягкая микрофибра в руке
		local b = CFrame.new(0.95, -1.05, -2.1)
		local cloth = vp(m, Vector3.new(1.4, 0.35, 1.2), b * CFrame.Angles(math.rad(15), 0, math.rad(-8)), Color3.fromRGB(80, 210, 240), M.Fabric)
		vp(m, Vector3.new(0.9, 0.3, 0.6), b * CFrame.new(0.4, 0.15, 0.4) * CFrame.Angles(math.rad(30), 0, math.rad(20)), Color3.fromRGB(80, 210, 240), M.Fabric)
		vp(m, Vector3.new(0.7, 0.3, 0.5), b * CFrame.new(-0.45, -0.12, -0.35) * CFrame.Angles(math.rad(-10), math.rad(30), 0), Color3.fromRGB(110, 225, 250), M.Fabric)
		local att = Instance.new("Attachment")
		att.Parent = cloth
		nozzle = att
		hand(m, b * CFrame.new(0.1, 0.35, 0.7) * CFrame.Angles(math.rad(-10), 0, 0))
	elseif kind == "wax" then
		-- бутылочка воска и круглый аппликатор
		local b = CFrame.new(1, -1.1, -2.2)
		local pad = vp(m, Vector3.new(0.35, 1.3, 1.3), b * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0), Color3.fromRGB(255, 210, 70), M.Fabric, CYL)
		vp(m, Vector3.new(0.3, 1, 1), b * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 45, 55), M.SmoothPlastic, CYL)
		vp(m, Vector3.new(0.4, 0.5, 0.4), b * CFrame.new(0, 0.6, 0.2), Color3.fromRGB(40, 45, 55), M.SmoothPlastic)
		local bottle = vp(m, Vector3.new(0.6, 1.3, 0.6), CFrame.new(-1.5, -1.3, -2.4) * CFrame.Angles(0, 0, math.rad(12)), Color3.fromRGB(255, 190, 40), M.Glass, nil, { Transparency = 0.15 })
		vp(m, Vector3.new(0.34, 0.3, 0.34), bottle.CFrame * CFrame.new(0, 0.8, 0), Color3.fromRGB(30, 30, 35), M.SmoothPlastic)
		vp(m, Vector3.new(0.62, 0.4, 0.62), bottle.CFrame * CFrame.new(0, 0, 0), Color3.fromRGB(255, 255, 255), M.SmoothPlastic)
		local att = Instance.new("Attachment")
		att.Parent = pad
		nozzle = att
		hand(m, b * CFrame.new(0, 0.6, 0.6) * CFrame.Angles(math.rad(-25), 0, 0))
		hand(m, CFrame.new(-1.5, -1.9, -2.1) * CFrame.Angles(math.rad(-40), 0, 0))
	end
	-- запоминаем смещения деталей относительно камеры
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p:SetAttribute("Off", p.CFrame)
		end
	end
	return m, nozzle
end

-- ---------------- эффекты струи ----------------
local fxPart = Instance.new("Part")
fxPart.Anchored = true
fxPart.CanCollide = false
fxPart.CanQuery = false
fxPart.Transparency = 1
fxPart.Size = Vector3.one * 0.2
fxPart.Parent = workspace
local hitAtt = Instance.new("Attachment")
hitAtt.Parent = fxPart

local beam = Instance.new("Beam")
beam.Attachment1 = hitAtt
beam.FaceCamera = true
beam.Segments = 12
beam.Texture = ""
beam.TextureMode = Enum.TextureMode.Stretch
beam.TextureSpeed = 3
beam.LightEmission = 0.4
beam.Enabled = false
beam.Parent = fxPart

local splash = Instance.new("ParticleEmitter")
splash.Texture = "rbxasset://textures/particles/sparkles_main.dds"
splash.Lifetime = NumberRange.new(0.25, 0.5)
splash.Speed = NumberRange.new(6, 12)
splash.SpreadAngle = Vector2.new(70, 70)
splash.Acceleration = Vector3.new(0, -40, 0)
splash.Rate = 0
splash.Parent = hitAtt

local mist = Instance.new("ParticleEmitter")
mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
mist.Lifetime = NumberRange.new(0.4, 0.8)
mist.Speed = NumberRange.new(1, 3)
mist.SpreadAngle = Vector2.new(180, 180)
mist.Rate = 0
mist.Parent = hitAtt

local function setFx(kind: string)
	if kind == "hose" then
		beam.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255), Color3.fromRGB(140, 200, 255))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.62) })
		beam.Width0, beam.Width1 = 0.1, 0.6
		splash.Color = ColorSequence.new(Color3.fromRGB(190, 230, 255))
		splash.Size = NumberSequence.new(0.35, 0)
		splash.Rate = 90
		mist.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
		mist.Size = NumberSequence.new(0.8, 2.4)
		mist.Transparency = NumberSequence.new(0.6, 1)
		mist.Rate = 18
	elseif kind == "foam" then
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.3) })
		beam.Width0, beam.Width1 = 0.16, 0.95
		splash.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		splash.Size = NumberSequence.new(0.6, 0.2)
		splash.Rate = 50
		mist.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		mist.Size = NumberSequence.new(1, 2)
		mist.Transparency = NumberSequence.new(0.2, 1)
		mist.Rate = 22
	else
		-- щётка, тряпка, воск: только пузырьки/блёстки у пятна
		splash.Color = ColorSequence.new(kind == "wax" and Color3.fromRGB(255, 220, 110) or Color3.fromRGB(220, 245, 255))
		splash.Size = NumberSequence.new(0.4, 0)
		splash.Rate = 35
		mist.Rate = kind == "brush" and 10 or 0
		mist.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		mist.Size = NumberSequence.new(0.6, 1.2)
		mist.Transparency = NumberSequence.new(0.3, 1)
	end
end

local function fxOff()
	Sfx.tool(nil)
	beam.Enabled = false
	splash.Enabled = false
	mist.Enabled = false
end
fxOff()

-- ---------------- интерфейс мойки ----------------
local gui = UI.gui
-- этапы картинками: пройденные зелёные, текущий крупный; полоска — сколько готово
local stagePanel = UI.panel(gui, UDim2.fromOffset(480, 112), UDim2.new(0.5, -240, 1, -242))
stagePanel.Visible = false
local dots = UI.frame(stagePanel, UDim2.new(1, -24, 0, 66), UDim2.fromOffset(12, 14), C.white, 1)
UI.list(dots, 10, true, Enum.HorizontalAlignment.Center).VerticalAlignment = Enum.VerticalAlignment.Center
local track = UI.frame(stagePanel, UDim2.new(1, -40, 0, 16), UDim2.fromOffset(20, 86), Color3.fromRGB(190, 215, 235))
UI.corner(track, 8)
local trackFill = UI.frame(track, UDim2.fromScale(0, 1), nil, C.white)
UI.corner(trackFill, 8)
UI.grad(trackFill, C.aqua, C.green, 0)
-- «зажми кнопку мыши»: мышка с мигающей левой кнопкой
local mouse = UI.frame(gui, UDim2.fromOffset(46, 64), UDim2.new(0.5, 44, 0.5, 20), C.white)
mouse.Visible = false
UI.corner(mouse, 22)
UI.stroke(mouse, C.deep, 3, 0)
local lmb = UI.frame(mouse, UDim2.fromOffset(20, 26), UDim2.fromOffset(2, 2), C.red)
UI.corner(lmb, 12)
UI.frame(mouse, UDim2.fromOffset(3, 26), UDim2.fromOffset(22, 2), C.deep)
UI.corner(UI.frame(mouse, UDim2.fromOffset(7, 13), UDim2.fromOffset(20, 9), C.deep), 4)

-- прицел с кольцом прогресса
local cross = UI.frame(gui, UDim2.fromOffset(46, 46), UDim2.new(0.5, -23, 0.5, -23), C.white, 1)
cross.Visible = false
local crossDot = UI.frame(cross, UDim2.fromOffset(8, 8), UDim2.new(0.5, -4, 0.5, -4), C.white)
UI.corner(crossDot, 4)
UI.stroke(crossDot, C.deep, 1.5)
local ring = UI.frame(cross, UDim2.fromScale(1, 1), nil, C.white, 1)
UI.corner(ring, 23)
local ringStroke = UI.stroke(ring, C.aqua, 4, 0.2)
local ringGrad = Instance.new("UIGradient")
ringGrad.Parent = ringStroke

-- кнопка «Мыть» для телефона
local holdBtn = UI.round(gui, "💦", "Мыть", 96, UDim2.new(1, -140, 1, -260), C.aqua, C.blue, function() end)
holdBtn.Parent.Visible = false

local holding = false
holdBtn.MouseButton1Down:Connect(function()
	holding = true
end)
holdBtn.MouseButton1Up:Connect(function()
	holding = false
end)
holdBtn.MouseLeave:Connect(function()
	if not UI.mobile then
		holding = false
	end
end)
UserInputService.InputBegan:Connect(function(input, gp)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not gp then
		holding = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		holding = false
	end
end)

local STAGE_ICON = { rinse = "💦", foam = "🧼", brush = "🧽", rinse2 = "🚿", dry = "🧻", wax = "✨" }

-- ---------------- состояние ----------------
local activeCar: Model? = nil
local viewmodel: Model? = nil
local nozzle: Attachment? = nil
local vmKind = ""
local vmLevel = 0
local swap = 0 -- анимация смены инструмента (0..1)
local progress: { [number]: number } = {} -- клетка → сколько сделано на этом этапе
local sentAt: { [number]: number } = {}
local lastStage = 0
local sendAt = 0
local runAt = 0
local lastCamCF = camera.CFrame
local sway = CFrame.new()
local t = 0
local inFP = false

local function stagesFor(car: Model): { any }
	local out = {}
	for _, s in ipairs(Config.Stages) do
		if not s.Wax or car:GetAttribute("Wax") then
			table.insert(out, s)
		end
	end
	return out
end

local function setFirstPerson(on: boolean)
	if on == inFP then
		return
	end
	inFP = on
	-- глаза чуть выше, чтобы видеть крышу и капот
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		UI.tween(hum, 0.35, { CameraOffset = Vector3.new(0, on and Hud.settings.autoFP and 2.3 or 0, 0) })
	end
	if on and Hud.settings.autoFP then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		if not on then
			-- плавно отводим камеру назад
			player.CameraMinZoomDistance = 10
			task.delay(0.1, function()
				player.CameraMinZoomDistance = 0.5
			end)
		end
	end
end

local function dropViewmodel()
	if viewmodel then
		viewmodel:Destroy()
		viewmodel = nil
		nozzle = nil
		vmKind = ""
	end
	fxOff()
end

local function findCar(root: BasePart): Model?
	local plots = workspace:FindFirstChild("Plots")
	if not plots or player:GetAttribute("Building") then
		return nil
	end
	local best, bd = nil, math.huge
	for _, plot in ipairs(plots:GetChildren()) do
		local cars = plot:FindFirstChild("Cars")
		local mine = plot:GetAttribute("Owner") == player.UserId or plot:GetAttribute("H" .. player.UserId) == true
		if cars and mine then
			for _, car in ipairs(cars:GetChildren()) do
				if car:IsA("Model") and car:GetAttribute("State") == "wash" then
					local d = (car:GetPivot().Position - root.Position).Magnitude
					local limit = car == activeCar and LEAVE_DIST or ENTER_DIST
					if d < limit and d < bd then
						best, bd = car, d
					end
				end
			end
		end
	end
	return best
end

local function updatePanel(car: Model, stage: number, list: { any }, left: number)
	local s = list[stage]
	if not s then
		return
	end
	UI.tween(trackFill, 0.15, { Size = UDim2.fromScale(math.clamp(left / 100, 0.02, 1), 1) })
	local n = 0
	for _, d in ipairs(dots:GetChildren()) do
		if d:IsA("Frame") then
			n += 1
		end
	end
	if n ~= #list then
		for _, d in ipairs(dots:GetChildren()) do
			if d:IsA("Frame") then
				d:Destroy()
			end
		end
		for i = 1, #list do
			local f = UI.frame(dots, UDim2.fromOffset(48, 48), nil, C.grey)
			f.LayoutOrder = i
			f.Name = tostring(i)
			UI.corner(f, 33)
			UI.stroke(f, C.white, 3, 0)
			local ic = UI.text(f, STAGE_ICON[list[i].Id] or "", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.15), C.white)
			local lim = ic:FindFirstChildOfClass("UITextSizeConstraint")
			if lim then
				lim.MaxTextSize = 46
			end
		end
	end
	for _, d in ipairs(dots:GetChildren()) do
		if d:IsA("Frame") then
			local i = tonumber(d.Name) or 0
			d.BackgroundColor3 = i < stage and C.green or i == stage and C.gold or Color3.fromRGB(200, 215, 230)
			local size = i == stage and 66 or 46
			d.Size = UDim2.fromOffset(size, size)
		end
	end
	local _ = car
end

local seeThrough: (Vector3?) -> ()
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- предметы, которые стоят прямо перед камерой, становятся прозрачными и не мешают мыть
local ghosted: { [Instance]: boolean } = {}
function seeThrough(eye: Vector3?)
	local plots = workspace:FindFirstChild("Plots")
	local near: { [Instance]: boolean } = {}
	if eye and plots then
		for _, plot in ipairs(plots:GetChildren()) do
			local items = plot:FindFirstChild("Items")
			for _, m in ipairs(items and items:GetChildren() or {}) do
				local d = (m :: Model):GetPivot().Position - eye
				if Vector2.new(d.X, d.Z).Magnitude < 4.2 then
					near[m] = true
				end
			end
		end
	end
	for m in pairs(ghosted) do
		if not near[m] then
			ghosted[m] = nil
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0
				end
			end
		end
	end
	for m in pairs(near) do
		if not ghosted[m] then
			ghosted[m] = true
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0.88
				end
			end
		end
	end
end

local function step(dt: number)
	t += dt
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local car = root and findCar(root) or nil
	if car ~= activeCar then
		activeCar = car
		table.clear(progress)
		table.clear(sentAt)
		lastStage = 0
	end
	if not car or not root then
		if viewmodel then
			dropViewmodel()
			seeThrough(nil)
		end
		stagePanel.Visible = false
		mouse.Visible = false
		if player:GetAttribute("Washing") then
			player:SetAttribute("Washing", nil)
		end
		cross.Visible = false
		holdBtn.Parent.Visible = false
		setFirstPerson(false)
		return
	end
	setFirstPerson(true)
	if not player:GetAttribute("Washing") then
		player:SetAttribute("Washing", true)
	end
	stagePanel.Visible = true
	mouse.Visible = not holding and not UI.mobile
	lmb.BackgroundTransparency = math.sin(t * 6) > 0 and 0 or 0.75
	cross.Visible = true
	holdBtn.Parent.Visible = UI.mobile
	local list = stagesFor(car)
	local stage = car:GetAttribute("Stage") or 1
	local s = list[stage]
	if not s then
		return
	end
	local level = player:GetAttribute("Tool") or 1
	local tool = Config.Tools[level] or Config.Tools[1]
	-- смена инструмента по этапу
	local kind = s.Tool
	if kind ~= vmKind or level ~= vmLevel then
		dropViewmodel()
		viewmodel, nozzle = buildTool(kind, level)
		viewmodel.Parent = camera
		vmKind = kind
		vmLevel = level
		swap = 1
		setFx(kind)
	end
	-- клетки кузова, которые ещё не обработаны на этом этапе
	local info = Grime.attach(car)
	if not info then
		return
	end
	if stage ~= lastStage then
		lastStage = stage
		table.clear(progress)
		table.clear(sentAt)
		if stage > 1 then
			UI.play("coin")
		end
	end
	local total, ready = #info.cells, 0
	for i, c in ipairs(info.cells) do
		if c.s >= stage or (progress[i] or 0) >= 1 then
			ready += 1
		end
	end
	local share = ready / math.max(1, total)
	updatePanel(car, stage, list, math.min(99, math.floor(share / 0.92 * 100)))
	-- остаток подсвечиваем, чтобы не искать
	Grime.hint(info, stage, share > 0.68, t)
	-- прицел
	local camCF = camera.CFrame
	rayParams.FilterDescendantsInstances = { car }
	local look = camCF.LookVector
	local hit = workspace:Raycast(camCF.Position, look * (s.Reach + 5), rayParams)
	local using = holding
	local best = 0
	local now = os.clock()
	if using and hit then
		local rootCF = (car.PrimaryPart :: BasePart).CFrame
		local radius = tool.Radius + 0.55
		local touched, dirtiness = 0, 0
		for i, c in ipairs(info.cells) do
			if c.s < stage and (progress[i] or 0) < 1 then
				local cf = rootCF * c.def.cf
				local pos = cf.Position
				-- рядом с точкой попадания либо прямо вдоль струи (крыша и капот под острым углом)
				local near = (pos - hit.Position).Magnitude <= radius + c.def.d * 0.25
				if not near then
					local along = (pos - camCF.Position):Dot(look)
					near = along > 0 and along < s.Reach + 5 and (camCF.Position + look * along - pos).Magnitude < radius * 0.7 and (pos - hit.Position).Magnitude < radius + 2.6
				end
				if near and cf.LookVector:Dot(look) < 0.35 then
					local pr = (progress[i] or 0) + dt * tool.Speed / (s.Time * 0.6)
					progress[i] = pr
					Grime.work(info, i, stage, pr)
					best = math.max(best, math.min(pr, 1))
					touched += 1
					dirtiness += c.def.w
				end
			end
		end
		-- вода и пена стекают вниз
		if now > runAt and (kind == "hose" or kind == "foam" or kind == "brush") then
			runAt = now + (kind == "hose" and 0.045 or 0.12)
			local color = Color3.fromRGB(190, 220, 240)
			if s.Id == "rinse" and touched > 0 then
				color = Color3.fromRGB(104, 76, 46)
			elseif s.Id ~= "rinse" and (touched > 0 or kind ~= "hose") then
				color = Color3.fromRGB(244, 248, 255)
			end
			Grime.run(info, hit.Position, hit.Normal, color)
			local _ = dirtiness
		end
	end
	-- готовые клетки отправляем пачкой; что сервер не принял — уйдёт ещё раз само
	if now > sendAt then
		sendAt = now + 0.12
		local batch = {}
		for i, pr in pairs(progress) do
			if pr >= 1 and info.cells[i].s < stage and (not sentAt[i] or now - sentAt[i] > 0.7) and #batch < 60 then
				sentAt[i] = now
				table.insert(batch, i)
			end
		end
		if #batch > 0 then
			washEvent:FireServer(car:GetAttribute("Id"), stage, batch)
		end
	end
	seeThrough(camCF.Position)
	-- кольцо прогресса
	ringStroke.Transparency = best > 0 and 0 or 0.6
	ringGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.green),
		ColorSequenceKeypoint.new(math.clamp(best, 0.001, 0.998), C.green),
		ColorSequenceKeypoint.new(math.clamp(best + 0.001, 0.002, 0.999), Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
	})
	ringGrad.Rotation = -90
	crossDot.BackgroundColor3 = hit and C.aqua or C.white
	-- движение инструмента: покачивание, отдача, круговые движения щётки
	local delta = lastCamCF:ToObjectSpace(camCF)
	lastCamCF = camCF
	local rx, ry = delta:ToEulerAnglesYXZ()
	sway = sway:Lerp(CFrame.Angles(math.clamp(rx, -0.2, 0.2) * 1.4, math.clamp(ry, -0.2, 0.2) * 1.4, 0), math.min(1, dt * 8))
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local moving = hum and hum.MoveDirection.Magnitude > 0.1
	local bob = moving and CFrame.new(math.sin(t * 9) * 0.06, math.abs(math.cos(t * 9)) * 0.08, 0) or CFrame.new(0, math.sin(t * 2) * 0.02, 0)
	local action = CFrame.new()
	if using then
		if kind == "hose" or kind == "foam" then
			action = CFrame.new(math.random(-10, 10) / 600, math.random(-10, 10) / 600, 0.05)
		else
			action = CFrame.new(math.cos(t * 12) * 0.25, math.sin(t * 12) * 0.18, -0.35)
		end
	end
	swap = math.max(0, swap - dt * 3)
	local swapCF = CFrame.new(0, -swap * 2.2, 0) * CFrame.Angles(-swap * 0.8, 0, 0)
	if viewmodel then
		local cf = camCF * swapCF * sway:Inverse() * bob * action
		for _, p in ipairs(viewmodel:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CFrame = cf * (p:GetAttribute("Off") :: CFrame)
			end
		end
	end
	-- струя и брызги
	local fxOn = using and hit ~= nil and swap < 0.3
	if fxOn and hit then
		fxPart.CFrame = CFrame.lookAt(hit.Position, hit.Position + hit.Normal)
		if (kind == "hose" or kind == "foam") and nozzle then
			beam.Attachment0 = nozzle
			beam.Enabled = true
			beam.CurveSize0 = -0.6
		else
			beam.Enabled = false
		end
		splash.Enabled = true
		Sfx.tool(kind)
		mist.Enabled = mist.Rate > 0
	else
		fxOff()
	end
end

function WashView.start()
	RunService:BindToRenderStep("CarWashTool", Enum.RenderPriority.Camera.Value + 1, step)
	player.CharacterAdded:Connect(function()
		inFP = true
		setFirstPerson(false)
		dropViewmodel()
	end)
end

function WashView.active(): boolean
	return activeCar ~= nil
end

return WashView
