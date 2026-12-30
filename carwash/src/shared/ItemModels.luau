-- Модели предметов мойки: оборудование, декор, стенды, коробки.
-- Опора "Root" — на земле в центре предмета, лицевая сторона смотрит в -Z.
local Parts = require(script.Parent.Parts)
local P, cylY, cylX, cylZ, ball = Parts.P, Parts.cylY, Parts.cylX, Parts.cylZ, Parts.ball

local ItemModels = {}

local C = {
	red = Color3.fromRGB(220, 55, 60),
	yellow = Color3.fromRGB(255, 200, 40),
	blue = Color3.fromRGB(40, 120, 220),
	teal = Color3.fromRGB(30, 190, 200),
	white = Color3.fromRGB(240, 244, 248),
	steel = Color3.fromRGB(165, 172, 182),
	dark = Color3.fromRGB(45, 48, 56),
	black = Color3.fromRGB(25, 26, 30),
	wood = Color3.fromRGB(150, 100, 60),
	green = Color3.fromRGB(70, 170, 80),
	leaf = Color3.fromRGB(50, 150, 70),
	pot = Color3.fromRGB(190, 110, 70),
	card = Color3.fromRGB(196, 150, 100),
}
ItemModels.C = C

local M = Enum.Material

local function new(name: string): (Model, Part)
	local m = Instance.new("Model")
	m.Name = name
	local root = Parts.root(m)
	return m, root
end

local builders: { [string]: (Model) -> () } = {}

-- Аппарат высокого давления: корпус на колёсах, барабан со шлангом, манометр, пистолет
builders.water = function(m)
	P(m, Vector3.new(2.6, 0.3, 2.4), CFrame.new(0, 0.45, 0), C.dark, M.Metal)
	P(m, Vector3.new(2.4, 2, 2.2), CFrame.new(0, 1.6, 0.05), C.red, M.SmoothPlastic)
	P(m, Vector3.new(2.45, 0.2, 2.25), CFrame.new(0, 2.65, 0.05), C.yellow, M.SmoothPlastic)
	P(m, Vector3.new(1.6, 0.7, 0.1), CFrame.new(0, 1.9, -1.02), C.dark, M.SmoothPlastic)
	Parts.text(P(m, Vector3.new(1.5, 0.6, 0.05), CFrame.new(0, 1.9, -1.08), C.dark), Enum.NormalId.Front, "PRO 3000", C.yellow)
	-- манометр
	cylZ(m, 0.1, 0.6, CFrame.new(0.75, 2.35, -1.07), C.white, M.SmoothPlastic)
	P(m, Vector3.new(0.05, 0.25, 0.04), CFrame.new(0.75, 2.42, -1.13) * CFrame.Angles(0, 0, math.rad(-35)), C.red, M.Neon)
	-- барабан со шлангом сбоку
	cylX(m, 0.2, 1.6, CFrame.new(1.35, 1.6, 0.2), C.yellow, M.SmoothPlastic)
	cylX(m, 0.5, 1.1, CFrame.new(1.6, 1.6, 0.2), C.black, M.Rubber)
	cylX(m, 0.2, 1.6, CFrame.new(1.85, 1.6, 0.2), C.yellow, M.SmoothPlastic)
	-- колёса
	for _, x in ipairs({ -1.2, 1.2 }) do
		cylX(m, 0.35, 0.8, CFrame.new(x, 0.4, 0.8), C.black, M.Rubber)
	end
	-- ручка
	P(m, Vector3.new(0.15, 1.4, 0.15), CFrame.new(-0.9, 3.3, 1.05), C.steel, M.Metal)
	P(m, Vector3.new(0.15, 1.4, 0.15), CFrame.new(0.9, 3.3, 1.05), C.steel, M.Metal)
	cylX(m, 1.95, 0.22, CFrame.new(0, 4, 1.05), C.black, M.Rubber)
	-- пистолет в держателе
	P(m, Vector3.new(0.25, 0.7, 0.35), CFrame.new(-1.35, 2.2, -0.3), C.yellow)
	P(m, Vector3.new(0.12, 0.12, 1.6), CFrame.new(-1.35, 2.6, -0.6), C.steel, M.Metal)
	-- лампочка «готов»
	ball(m, 0.25, CFrame.new(-0.75, 2.35, -1.07), Color3.fromRGB(80, 255, 120), M.Neon, { Name = "Light" })
end

-- Пеногенератор: бак с куполом, манометр, лейка
builders.foam = function(m)
	P(m, Vector3.new(2.6, 0.3, 2.6), CFrame.new(0, 0.15, 0), C.dark, M.Metal)
	cylY(m, 2.8, 2.2, CFrame.new(0, 1.7, 0), C.blue, M.SmoothPlastic)
	cylY(m, 0.25, 2.3, CFrame.new(0, 0.6, 0), C.white)
	cylY(m, 0.25, 2.3, CFrame.new(0, 2.4, 0), C.white)
	ball(m, 2.2, CFrame.new(0, 3.1, 0), C.blue, M.SmoothPlastic)
	cylY(m, 0.4, 0.5, CFrame.new(0, 4.25, 0), C.steel, M.Metal)
	cylZ(m, 0.1, 0.55, CFrame.new(0, 3.3, -1.0), C.white)
	-- пена на крышке
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		ball(m, 0.45 + (k % 2) * 0.2, CFrame.new(math.cos(a) * 0.35, 4.55, math.sin(a) * 0.35), C.white, M.SmoothPlastic)
	end
	-- шланг и лейка
	P(m, Vector3.new(0.18, 2.2, 0.18), CFrame.new(1.25, 2.2, -0.4), C.black, M.Rubber)
	P(m, Vector3.new(0.3, 0.5, 0.3), CFrame.new(1.25, 3.4, -0.4), C.yellow)
	cylZ(m, 1.2, 0.35, CFrame.new(1.25, 3.6, -1.0), C.white)
	Parts.text(P(m, Vector3.new(1.4, 0.6, 0.05), CFrame.new(0, 1.7, -1.13), C.blue), Enum.NormalId.Front, "FOAM", C.white)
end

-- Стойка с тряпками и щётками
builders.rags = function(m)
	for _, x in ipairs({ -1.3, 1.3 }) do
		P(m, Vector3.new(0.2, 3.6, 0.2), CFrame.new(x, 1.8, 0.6), C.steel, M.Metal)
		P(m, Vector3.new(0.2, 3.6, 0.2), CFrame.new(x, 1.8, -0.6), C.steel, M.Metal)
	end
	for _, y in ipairs({ 0.6, 1.8 }) do
		P(m, Vector3.new(2.8, 0.12, 1.4), CFrame.new(0, y, 0), C.steel, M.Metal)
	end
	-- сложенные полотенца
	local towel = { Color3.fromRGB(60, 150, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(255, 110, 160), Color3.fromRGB(110, 230, 140) }
	for k = 0, 3 do
		P(m, Vector3.new(0.55, 0.25, 1), CFrame.new(-0.95 + k * 0.63, 0.8, 0), towel[k + 1], M.Fabric)
		P(m, Vector3.new(0.55, 0.25, 1), CFrame.new(-0.95 + k * 0.63, 1.05, 0), towel[(k + 1) % 4 + 1], M.Fabric)
	end
	-- вёдра и щётки
	cylY(m, 0.7, 0.8, CFrame.new(-0.7, 2.25, 0), C.yellow)
	cylY(m, 0.7, 0.8, CFrame.new(0.5, 2.25, 0), C.teal)
	P(m, Vector3.new(0.12, 1.4, 0.12), CFrame.new(-0.7, 2.8, 0) * CFrame.Angles(0, 0, math.rad(12)), C.wood, M.Wood)
	P(m, Vector3.new(0.5, 0.3, 0.3), CFrame.new(-0.55, 3.5, 0), C.red)
	-- верхняя перекладина с висящими тряпками
	P(m, Vector3.new(2.8, 0.12, 0.12), CFrame.new(0, 3.55, -0.6), C.steel, M.Metal)
	for k = 0, 2 do
		P(m, Vector3.new(0.6, 1.1, 0.06), CFrame.new(-0.9 + k * 0.9, 2.95, -0.62), towel[k + 1], M.Fabric)
	end
end

-- Станция воска
builders.wax = function(m)
	P(m, Vector3.new(2.6, 3, 2.2), CFrame.new(0, 1.5, 0.1), C.white, M.SmoothPlastic)
	P(m, Vector3.new(2.65, 0.3, 2.25), CFrame.new(0, 3.1, 0.1), C.yellow)
	P(m, Vector3.new(2.2, 1.2, 0.08), CFrame.new(0, 2.2, -1.02), Color3.fromRGB(180, 220, 255), M.Glass, { Transparency = 0.4 })
	for k = 0, 3 do
		cylY(m, 0.7, 0.35, CFrame.new(-0.75 + k * 0.5, 2.05, -0.5), Color3.fromRGB(255, 190, 30), M.SmoothPlastic)
		cylY(m, 0.2, 0.15, CFrame.new(-0.75 + k * 0.5, 2.5, -0.5), C.dark)
	end
	Parts.text(P(m, Vector3.new(2, 0.6, 0.05), CFrame.new(0, 0.9, -1.03), C.yellow), Enum.NormalId.Front, "WAX ✨", C.dark)
	P(m, Vector3.new(0.3, 0.6, 0.3), CFrame.new(1.45, 2.4, -0.4), C.yellow)
	ball(m, 0.5, CFrame.new(1.45, 2.9, -0.4), Color3.fromRGB(255, 230, 120), M.Neon)
end

builders.bench = function(m)
	for _, x in ipairs({ -2.4, 2.4 }) do
		P(m, Vector3.new(0.3, 1.4, 2), CFrame.new(x, 0.7, 0), C.dark, M.Metal)
	end
	for k = 0, 3 do
		P(m, Vector3.new(5.6, 0.18, 0.4), CFrame.new(0, 1.45, -0.7 + k * 0.45), C.wood, M.Wood)
	end
	for k = 0, 2 do
		P(m, Vector3.new(5.6, 0.4, 0.15), CFrame.new(0, 2 + k * 0.5, 0.95) * CFrame.Angles(math.rad(-10), 0, 0), C.wood, M.Wood)
	end
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(2, 0.2, 1.6)
	seat.CFrame = CFrame.new(-1.2, 1.6, 0) * CFrame.Angles(0, math.pi, 0)
	seat.Parent = m
end

builders.plant = function(m)
	cylY(m, 1.2, 1.4, CFrame.new(0, 0.6, 0), C.pot, M.SmoothPlastic)
	cylY(m, 0.15, 1.5, CFrame.new(0, 1.2, 0), Color3.fromRGB(160, 90, 55))
	ball(m, 1.6, CFrame.new(0, 2, 0), C.leaf, M.Grass)
	ball(m, 1.1, CFrame.new(0.4, 2.6, 0.2), Color3.fromRGB(70, 180, 90), M.Grass)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		ball(m, 0.35, CFrame.new(math.cos(a) * 0.65, 2.3 + (k % 2) * 0.4, math.sin(a) * 0.65), k % 2 == 0 and Color3.fromRGB(255, 90, 140) or C.yellow, M.SmoothPlastic)
	end
end

builders.palm = function(m)
	P(m, Vector3.new(2.6, 1.6, 2.6), CFrame.new(0, 0.8, 0), C.wood, M.WoodPlanks)
	P(m, Vector3.new(2.3, 0.2, 2.3), CFrame.new(0, 1.62, 0), Color3.fromRGB(110, 80, 50), M.Ground)
	local trunkC = Color3.fromRGB(140, 105, 70)
	for k = 0, 6 do
		cylY(m, 1.05, 0.55 - k * 0.03, CFrame.new(k * 0.06, 2.1 + k * 1, 0) * CFrame.Angles(0, 0, math.rad(-3)), k % 2 == 0 and trunkC or Color3.fromRGB(120, 90, 60), M.Wood)
	end
	local top = Vector3.new(0.45, 8.6, 0)
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2
		local cf = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -1.9)
		P(m, Vector3.new(0.9, 0.12, 3.8), cf, C.leaf, M.Grass)
		P(m, Vector3.new(0.6, 0.1, 2), cf * CFrame.new(0, -0.35, -2.2) * CFrame.Angles(math.rad(-30), 0, 0), Color3.fromRGB(60, 165, 80), M.Grass)
	end
	ball(m, 0.55, CFrame.new(top + Vector3.new(0.3, -0.4, 0.3)), Color3.fromRGB(110, 80, 40))
	ball(m, 0.55, CFrame.new(top + Vector3.new(-0.2, -0.45, -0.3)), Color3.fromRGB(110, 80, 40))
end

builders.bin = function(m)
	cylY(m, 1.8, 1.4, CFrame.new(0, 0.9, 0), C.green, M.SmoothPlastic)
	cylY(m, 0.2, 1.55, CFrame.new(0, 1.85, 0), C.dark, M.Metal)
	P(m, Vector3.new(0.6, 0.15, 0.6), CFrame.new(0, 2.0, 0), C.dark, M.Metal)
	Parts.text(P(m, Vector3.new(0.9, 0.5, 0.05), CFrame.new(0, 1.1, -0.72), C.green), Enum.NormalId.Front, "♻", C.white)
end

builders.lamp = function(m)
	cylY(m, 0.4, 1.2, CFrame.new(0, 0.2, 0), C.dark, M.Metal)
	cylY(m, 7, 0.3, CFrame.new(0, 3.9, 0), C.dark, M.Metal)
	P(m, Vector3.new(0.2, 0.2, 1.6), CFrame.new(0, 7.3, -0.7), C.dark, M.Metal)
	local bulb = P(m, Vector3.new(0.9, 0.4, 0.9), CFrame.new(0, 7.0, -1.4), Color3.fromRGB(255, 240, 200), M.Neon, { Name = "Bulb" })
	P(m, Vector3.new(1.2, 0.25, 1.2), CFrame.new(0, 7.3, -1.4), C.dark, M.Metal)
	local light = Instance.new("SpotLight")
	light.Name = "NightLight"
	light.Face = Enum.NormalId.Bottom
	light.Range = 26
	light.Angle = 100
	light.Brightness = 2.2
	light.Color = Color3.fromRGB(255, 225, 170)
	light.Parent = bulb
end

builders.coffee = function(m)
	P(m, Vector3.new(2.8, 5, 2.2), CFrame.new(0, 2.5, 0), Color3.fromRGB(70, 40, 30), M.SmoothPlastic)
	P(m, Vector3.new(2.5, 1.6, 0.08), CFrame.new(0, 3.7, -1.12), Color3.fromRGB(255, 170, 90), M.Neon)
	Parts.text(P(m, Vector3.new(2.4, 1.5, 0.05), CFrame.new(0, 3.7, -1.17), C.dark), Enum.NormalId.Front, "☕ COFFEE", Color3.fromRGB(255, 220, 160))
	P(m, Vector3.new(1.4, 1.1, 0.6), CFrame.new(0, 1.8, -0.9), C.black, M.SmoothPlastic)
	cylY(m, 0.5, 0.45, CFrame.new(-0.25, 1.5, -0.95), C.white)
	cylY(m, 0.5, 0.45, CFrame.new(0.35, 1.5, -0.95), C.white)
	for k = 0, 2 do
		ball(m, 0.25, CFrame.new(1.05, 2.8 - k * 0.4, -1.12), k == 0 and C.green or C.yellow, M.Neon)
	end
end

builders.vending = function(m)
	P(m, Vector3.new(2.8, 5.4, 2.4), CFrame.new(0, 2.7, 0), C.red, M.SmoothPlastic)
	P(m, Vector3.new(1.9, 3.8, 0.1), CFrame.new(-0.3, 3, -1.2), Color3.fromRGB(200, 230, 255), M.Glass, { Transparency = 0.35 })
	local drinks = { C.blue, C.yellow, C.green, Color3.fromRGB(255, 120, 40), C.white }
	for r = 0, 3 do
		for k = 0, 3 do
			cylY(m, 0.6, 0.32, CFrame.new(-0.95 + k * 0.42, 1.6 + r * 0.9, -0.9), drinks[(r + k) % 5 + 1], M.SmoothPlastic)
		end
	end
	P(m, Vector3.new(0.5, 2, 0.1), CFrame.new(1.05, 3.4, -1.2), C.dark)
	P(m, Vector3.new(2.6, 0.5, 0.1), CFrame.new(0, 5.15, -1.21), Color3.fromRGB(255, 255, 255), M.Neon)
	P(m, Vector3.new(1.6, 0.5, 0.3), CFrame.new(-0.3, 0.6, -1.15), C.black)
end

builders.neon = function(m)
	for _, x in ipairs({ -2.6, 2.6 }) do
		P(m, Vector3.new(0.25, 6, 0.25), CFrame.new(x, 3, 0), C.dark, M.Metal)
	end
	local board = P(m, Vector3.new(5.8, 2.4, 0.3), CFrame.new(0, 5.4, 0), Color3.fromRGB(20, 24, 40), M.SmoothPlastic)
	local l = Parts.text(board, Enum.NormalId.Front, "CAR WASH", Color3.fromRGB(80, 255, 240))
	l.Parent.LightInfluence = 0
	local l2 = Parts.text(board, Enum.NormalId.Back, "CAR WASH", Color3.fromRGB(255, 90, 200))
	l2.Parent.LightInfluence = 0
	P(m, Vector3.new(6, 0.12, 0.12), CFrame.new(0, 6.65, -0.16), Color3.fromRGB(80, 255, 240), M.Neon)
	P(m, Vector3.new(6, 0.12, 0.12), CFrame.new(0, 4.15, -0.16), Color3.fromRGB(255, 90, 200), M.Neon)
	local light = Instance.new("PointLight")
	light.Name = "NightLight"
	light.Range = 14
	light.Brightness = 1.4
	light.Color = Color3.fromRGB(120, 230, 255)
	light.Parent = board
end

builders.fountain = function(m)
	cylY(m, 1.2, 8, CFrame.new(0, 0.6, 0), Color3.fromRGB(210, 210, 220), M.Marble)
	cylY(m, 0.9, 7, CFrame.new(0, 0.85, 0), Color3.fromRGB(80, 190, 255), M.Glass, { Transparency = 0.25, CanCollide = false })
	cylY(m, 3, 0.9, CFrame.new(0, 2.5, 0), Color3.fromRGB(210, 210, 220), M.Marble)
	cylY(m, 0.6, 3.6, CFrame.new(0, 4, 0), Color3.fromRGB(210, 210, 220), M.Marble)
	cylY(m, 0.4, 3, CFrame.new(0, 4.2, 0), Color3.fromRGB(80, 190, 255), M.Glass, { Transparency = 0.25 })
	local top = ball(m, 0.8, CFrame.new(0, 4.8, 0), Color3.fromRGB(210, 210, 220), M.Marble)
	local att = Instance.new("Attachment")
	att.Parent = top
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(180, 230, 255))
	e.Size = NumberSequence.new(0.35, 0.1)
	e.Lifetime = NumberRange.new(0.9, 1.2)
	e.Rate = 60
	e.Speed = NumberRange.new(9, 11)
	e.SpreadAngle = Vector2.new(22, 22)
	e.Acceleration = Vector3.new(0, -24, 0)
	e.LightEmission = 0.6
	e.Parent = att
end

builders.manager_desk = function(m)
	P(m, Vector3.new(4, 0.25, 2.4), CFrame.new(0, 2.6, 0), C.wood, M.WoodPlanks)
	for _, x in ipairs({ -1.8, 1.8 }) do
		P(m, Vector3.new(0.3, 2.5, 2.2), CFrame.new(x, 1.25, 0), C.white)
	end
	P(m, Vector3.new(1.6, 1, 0.1), CFrame.new(0, 3.5, 0.5), C.black)
	P(m, Vector3.new(1.45, 0.85, 0.05), CFrame.new(0, 3.5, 0.44), Color3.fromRGB(70, 200, 255), M.Neon)
	P(m, Vector3.new(0.2, 0.4, 0.2), CFrame.new(0, 2.9, 0.5), C.black)
	P(m, Vector3.new(1.2, 0.08, 0.4), CFrame.new(0, 2.77, -0.4), C.dark)
	-- стул
	P(m, Vector3.new(1.4, 0.25, 1.4), CFrame.new(0, 1.6, -1.9), C.blue)
	P(m, Vector3.new(1.4, 1.5, 0.25), CFrame.new(0, 2.4, -2.55), C.blue)
	cylY(m, 1.4, 0.2, CFrame.new(0, 0.8, -1.9), C.steel, M.Metal)
	Parts.text(P(m, Vector3.new(3, 0.6, 0.05), CFrame.new(0, 1.7, 1.12), C.teal), Enum.NormalId.Back, "MANAGER", C.white)
end

-- Обычная коробка доставки
-- Кондиционеры: напольный блок с решёткой вентилятора, дисплеем температуры и потоком воздуха.
-- Дисплей — деталь "Display" (SurfaceGui с текстом), поток — частицы "Air" в детали "Vent".
local function airCon(m: Model, w: number, h: number, body: Color3, accent: Color3)
	P(m, Vector3.new(w, 0.3, 1.8), CFrame.new(0, 0.15, 0), C.dark, M.Metal)
	P(m, Vector3.new(w, h, 1.6), CFrame.new(0, 0.3 + h / 2, 0), body, M.SmoothPlastic)
	P(m, Vector3.new(w + 0.05, 0.18, 1.65), CFrame.new(0, 0.3 + h - 0.09, 0), accent, M.SmoothPlastic)
	-- решётка вентилятора спереди
	local fanY = 0.3 + h * 0.42
	local r = math.min(w, h) * 0.34
	cylZ(m, 0.1, r * 2 + 0.2, CFrame.new(0, fanY, -0.82), C.dark, M.Metal)
	cylZ(m, 0.12, r * 2, CFrame.new(0, fanY, -0.84), C.black, M.SmoothPlastic)
	for i = 0, 3 do
		P(m, Vector3.new(r * 1.8, 0.18, 0.05), CFrame.new(0, fanY, -0.88) * CFrame.Angles(0, 0, math.rad(i * 45)), C.steel, M.Metal)
	end
	cylZ(m, 0.14, 0.4, CFrame.new(0, fanY, -0.9), accent, M.SmoothPlastic)
	-- жалюзи сверху (отсюда идёт воздух)
	local vent = P(m, Vector3.new(w * 0.8, 0.1, 1.2), CFrame.new(0, 0.3 + h + 0.02, 0), C.dark, M.Metal, { Name = "Vent" })
	for i = -2, 2 do
		P(m, Vector3.new(w * 0.8, 0.06, 0.08), CFrame.new(0, 0.3 + h + 0.08, i * 0.22), C.steel, M.Metal)
	end
	local att = Instance.new("Attachment")
	att.Name = "AirAtt"
	att.Position = Vector3.new(0, 0.2, 0)
	att.Parent = vent
	local e = Instance.new("ParticleEmitter")
	e.Name = "Air"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(170, 220, 255))
	e.Transparency = NumberSequence.new(0.75, 1)
	e.Size = NumberSequence.new(0.6, 2.2)
	e.Lifetime = NumberRange.new(1, 1.6)
	e.Speed = NumberRange.new(3, 5)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 6
	e.LightEmission = 0.3
	e.Parent = att
	-- дисплей
	local disp = P(m, Vector3.new(w * 0.5, 0.5, 0.05), CFrame.new(0, 0.3 + h * 0.86, -0.82), C.black, M.SmoothPlastic, { Name = "Display" })
	local t = Parts.text(disp, Enum.NormalId.Front, "22°", Color3.fromRGB(120, 240, 255))
	t.Name = "DisplayText"
	P(m, Vector3.new(0.12, 0.12, 0.05), CFrame.new(w * 0.36, 0.3 + h * 0.86, -0.82), Color3.fromRGB(80, 255, 120), M.Neon)
end

builders.ac_small = function(m)
	airCon(m, 2.2, 2.4, C.white, C.teal)
end

builders.ac_big = function(m)
	airCon(m, 3, 3.4, C.white, C.blue)
end

builders.ac_pro = function(m)
	airCon(m, 3.6, 4.2, Color3.fromRGB(50, 55, 66), Color3.fromRGB(255, 190, 60))
end

-- Автомойка-портал: рама над машиной со щётками-валами и дугой форсунок.
-- Деталь "Frame" двигается вдоль бокса; щётки — "Roller" (крутятся у клиента).
function ItemModels.gantry(): Model
	local m, root = new("Gantry")
	root.Size = Vector3.new(1, 1, 1)
	local base = Instance.new("Model")
	base.Name = "Frame"
	base.Parent = m
	local fr = Parts.root(base, "FrameRoot", Vector3.new(1, 1, 1))
	fr.CFrame = CFrame.new(0, 0, 0)
	local w = 9.6 -- ноги портала проходят между машиной и оборудованием бокса
	for _, x in ipairs({ -w / 2, w / 2 }) do
		P(base, Vector3.new(0.6, 10, 2.2), CFrame.new(x, 5, 0), Color3.fromRGB(30, 120, 220), M.SmoothPlastic)
		P(base, Vector3.new(0.7, 0.6, 2.6), CFrame.new(x, 0.3, 0), C.dark, M.Metal)
		P(base, Vector3.new(0.15, 9, 0.3), CFrame.new(x - math.sign(x) * 0.36, 5, -1.15), Color3.fromRGB(120, 240, 255), M.Neon)
	end
	P(base, Vector3.new(w + 1, 1.4, 2.4), CFrame.new(0, 10.4, 0), Color3.fromRGB(30, 120, 220), M.SmoothPlastic)
	local sign = P(base, Vector3.new(7, 1, 0.1), CFrame.new(0, 10.4, -1.25), C.white, M.SmoothPlastic)
	Parts.text(sign, Enum.NormalId.Front, "AUTO WASH", Color3.fromRGB(30, 120, 220))
	-- верхняя щётка и боковые
	cylX(base, w - 1.4, 1.6, CFrame.new(0, 8.6, 0), Color3.fromRGB(40, 150, 240), M.Fabric, { Name = "Roller" })
	for _, x in ipairs({ -w / 2 + 1.1, w / 2 - 1.1 }) do
		cylY(base, 7.2, 1.2, CFrame.new(x, 4.4, 0.4), Color3.fromRGB(255, 70, 150), M.Fabric, { Name = "Roller" })
	end
	-- дуга форсунок
	for i = 0, 6 do
		local a = math.rad(-90 + i * 30)
		P(base, Vector3.new(0.3, 0.3, 0.3), CFrame.new(math.sin(a) * (w / 2 - 0.8), 5 + math.cos(a) * 4.6, -1), C.steel, M.Metal)
	end
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 9.6, -1)
	att.Parent = fr
	local e = Instance.new("ParticleEmitter")
	e.Name = "Spray"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	e.Transparency = NumberSequence.new(0.4, 1)
	e.Size = NumberSequence.new(1, 3)
	e.Lifetime = NumberRange.new(0.5, 0.8)
	e.Speed = NumberRange.new(10, 14)
	e.SpreadAngle = Vector2.new(60, 10)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = 0
	e.Parent = att
	-- рельсы по бокам
	for _, x in ipairs({ -w / 2, w / 2 }) do
		P(m, Vector3.new(0.5, 0.2, 24), CFrame.new(x, 0.1, 0), C.steel, M.DiamondPlate, { CanCollide = false })
	end
	root.CFrame = CFrame.new()
	m.PrimaryPart = root
	return m
end

function ItemModels.box(title: string, supply: boolean?): Model
	local m, root = new("Box")
	root.Size = Vector3.new(2.6, 2.2, 2.6)
	root.CFrame = CFrame.new(0, 1.1, 0)
	local body = P(m, Vector3.new(2.6, 2.2, 2.6), CFrame.new(0, 1.1, 0), supply and Color3.fromRGB(110, 180, 235) or C.card, M.Cardboard, { Name = "Body" })
	P(m, Vector3.new(2.65, 0.05, 0.5), CFrame.new(0, 2.21, 0), Color3.fromRGB(230, 200, 140), M.SmoothPlastic)
	P(m, Vector3.new(0.5, 2.25, 2.65), CFrame.new(0, 1.1, 0), Color3.fromRGB(230, 200, 140), M.SmoothPlastic, { Transparency = 0.2 })
	Parts.text(body, Enum.NormalId.Front, title, C.dark).TextColor3 = Color3.fromRGB(60, 40, 20)
	Parts.text(body, Enum.NormalId.Back, title, C.dark).TextColor3 = Color3.fromRGB(60, 40, 20)
	Parts.text(body, Enum.NormalId.Top, supply and "💧" or "📦", C.dark)
	m.PrimaryPart = root
	return m
end

function ItemModels.build(id: string): Model
	local m, root = new(id)
	local b = builders[id]
	if b then
		b(m)
	else
		P(m, Vector3.new(2, 2, 2), CFrame.new(0, 1, 0), C.steel)
	end
	-- опора — по центру на земле
	root.CFrame = CFrame.new()
	return m
end

return ItemModels
