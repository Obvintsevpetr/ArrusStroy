-- Мини-город по краям улицы с мойками: перекрёстки со светофорами и «зебрами»,
-- магазины с витринами и вывесками, заправка, автосалон, кинотеатр, парк с фонтаном,
-- автобусная остановка, гидранты, урны и припаркованные машины.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Parts = require(Shared.Parts)
local ItemModels = require(Shared.ItemModels)
local CarModels = require(Shared.CarModels)
local P = Parts.P

local City = {}

local M = Enum.Material
local ASPHALT = Color3.fromRGB(60, 62, 68)
local SIDEWALK = Color3.fromRGB(205, 200, 190)
local CURB = Color3.fromRGB(235, 235, 230)
local WHITE = Color3.fromRGB(245, 246, 248)
local DARK = Color3.fromRGB(40, 42, 48)
local GLASS = Color3.fromRGB(120, 180, 220)
local METAL = Color3.fromRGB(190, 195, 205)

City.CROSS_X = 206 -- где поперечные улицы (по обе стороны)
City.CROSS_HALF = 16
local lights: { { red: BasePart, yellow: BasePart, green: BasePart, axis: number } } = {}

local function model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- машины-декорации: кузова вырезаются пару секунд, поэтому ставим их позже.
-- marker помнит место: улица после сборки сдвигается вместе со всеми деталями.
local waiting: { { any } } = {}
local function later(class: string, color: Color3, cf: CFrame, parent: Instance, simple: boolean?)
	local marker = P(parent, Vector3.one, cf, color, nil, { Transparency = 1, CanCollide = false, CanQuery = false, Name = "CarSpot" })
	table.insert(waiting, { class, color, marker, simple })
end

function City.placeCars()
	for _, w in ipairs(waiting) do
		local marker = w[3] :: Part
		local car = CarModels.build(w[1], w[2], 0, w[4])
		car:PivotTo(marker.CFrame)
		car.Parent = marker.Parent
		marker:Destroy()
	end
	table.clear(waiting)
end

local function sign(part: BasePart, text: string, color: Color3?, bg: Color3?)
	Parts.text(part, Enum.NormalId.Front, text, color, bg)
end

-- ---------------- мелочи улицы ----------------
local function hydrant(parent: Instance, pos: Vector3)
	local m = model(parent, "Hydrant")
	local red = Color3.fromRGB(220, 50, 50)
	Parts.cylY(m, 2.2, 1.1, CFrame.new(pos + Vector3.new(0, 1.1, 0)), red, M.Metal)
	Parts.ball(m, 1.15, CFrame.new(pos + Vector3.new(0, 2.3, 0)), red, M.Metal)
	Parts.cylX(m, 1.6, 0.5, CFrame.new(pos + Vector3.new(0, 1.5, 0)), Color3.fromRGB(240, 200, 60), M.Metal)
end

local function bin(parent: Instance, pos: Vector3)
	local m = model(parent, "Bin")
	Parts.cylY(m, 3, 1.8, CFrame.new(pos + Vector3.new(0, 1.5, 0)), Color3.fromRGB(40, 150, 90), M.Metal)
	Parts.cylY(m, 0.3, 2, CFrame.new(pos + Vector3.new(0, 3.1, 0)), DARK, M.Metal)
end

local function bench(parent: Instance, cf: CFrame)
	local b = ItemModels.build("bench")
	b:PivotTo(cf)
	b:ScaleTo(1.2)
	b.Parent = parent
end

local function tree(parent: Instance, pos: Vector3, s: number)
	local m = model(parent, "Tree")
	local rng = Random.new(math.floor(pos.X * 7 + pos.Z * 13))
	local bark = Color3.fromRGB(118, 84, 56)
	local at = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	-- корни, изогнутый ствол, ветки
	for k = 0, 3 do
		Parts.egg(m, Vector3.new(0.7, 0.7, 1.9) * s, at * CFrame.Angles(0, k * math.pi / 2 + 0.4, 0) * CFrame.new(0, 0.15 * s, -0.75 * s), bark, M.Wood, { CanCollide = false })
	end
	Parts.cylY(m, 3.4 * s, 1.25 * s, at * CFrame.new(0, 1.7 * s, 0), bark, M.Wood)
	Parts.cylY(m, 3 * s, 1 * s, at * CFrame.new(0.12 * s, 4.6 * s, 0) * CFrame.Angles(0, 0, math.rad(-5)), bark, M.Wood)
	for k = 0, 2 do
		local b = at * CFrame.new(0.2 * s, 5.2 * s, 0) * CFrame.Angles(0, k * 2.1, 0) * CFrame.Angles(math.rad(48), 0, 0)
		Parts.cylY(m, 2.8 * s, 0.5 * s, b * CFrame.new(0, 1.2 * s, 0), bark, M.Wood, { CanCollide = false })
	end
	-- крона из нескольких «облаков» листвы разных оттенков
	local g = { Color3.fromRGB(66, 158, 74), Color3.fromRGB(88, 186, 92), Color3.fromRGB(54, 138, 66), Color3.fromRGB(112, 202, 104) }
	local function leaf(x: number, y: number, z: number, d: number, i: number)
		Parts.egg(m, Vector3.new(d, d * 0.78, d) * s, at * CFrame.new(x * s, y * s, z * s), g[i], M.Grass, { CanCollide = false })
	end
	leaf(0, 8, 0, 6.2, 1)
	leaf(0.3, 10.2, 0.2, 4.4, 2)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + rng:NextNumber(0, 0.5)
		leaf(math.cos(a) * 2.7, 7.4 + (k % 2) * 1.3, math.sin(a) * 2.7, rng:NextNumber(3.3, 4.2), k % 4 + 1)
	end
end
City.tree = tree

local function flowerBed(parent: Instance, cf: CFrame, w: number, d: number)
	local m = model(parent, "Flowers")
	P(m, Vector3.new(w, 1, d), cf * CFrame.new(0, 0.5, 0), Color3.fromRGB(200, 200, 195), M.Concrete)
	P(m, Vector3.new(w - 0.6, 0.3, d - 0.6), cf * CFrame.new(0, 1.05, 0), Color3.fromRGB(100, 70, 45), M.Ground)
	local cols = { Color3.fromRGB(255, 90, 140), Color3.fromRGB(255, 210, 60), Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 255, 255) }
	local rng = Random.new(math.floor(cf.X + cf.Z))
	for i = 1, math.floor(w * d / 3) do
		local x, z = rng:NextNumber(-w / 2 + 0.6, w / 2 - 0.6), rng:NextNumber(-d / 2 + 0.6, d / 2 - 0.6)
		P(m, Vector3.new(0.15, 0.7, 0.15), cf * CFrame.new(x, 1.5, z), Color3.fromRGB(70, 160, 70), M.Grass, { CanCollide = false })
		Parts.ball(m, 0.6, cf * CFrame.new(x, 1.95, z), cols[rng:NextInteger(1, #cols)], M.SmoothPlastic, { CanCollide = false })
	end
end

-- Светофор: столб, перекладина, блок с тремя огнями. axis 0 — для главной улицы, 1 — для поперечной
local function trafficLight(parent: Instance, cf: CFrame, axis: number, face: Vector3)
	local m = model(parent, "TrafficLight")
	local pole = Color3.fromRGB(60, 64, 72)
	Parts.cylY(m, 16, 0.8, cf * CFrame.new(0, 8, 0), pole, M.Metal)
	P(m, Vector3.new(0.6, 0.6, 9), cf * CFrame.new(0, 15.5, -4.5), pole, M.Metal)
	local hp = (cf * CFrame.new(0, 13.2, -8.6)).Position
	local head = CFrame.lookAt(hp, hp + face)
	P(m, Vector3.new(2, 5.6, 1.4), head, Color3.fromRGB(30, 32, 38), M.SmoothPlastic)
	local function lamp(y: number, c: Color3, name: string): BasePart
		local l = Parts.cylZ(m, 0.3, 1.4, head * CFrame.new(0, y, -0.72), c, M.SmoothPlastic, { Name = name })
		P(m, Vector3.new(1.8, 0.2, 0.9), head * CFrame.new(0, y + 0.85, -1.1), Color3.fromRGB(30, 32, 38), M.SmoothPlastic)
		return l
	end
	local r = lamp(1.8, Color3.fromRGB(90, 30, 30), "Red")
	local y = lamp(0, Color3.fromRGB(90, 80, 30), "Yellow")
	local g = lamp(-1.8, Color3.fromRGB(30, 90, 40), "Green")
	table.insert(lights, { red = r, yellow = y, green = g, axis = axis })
	-- кнопка для пешеходов
	P(m, Vector3.new(0.8, 1.2, 0.5), cf * CFrame.new(0, 4.5, -0.6), Color3.fromRGB(240, 200, 60), M.SmoothPlastic)
end

local function zebra(parent: Instance, center: Vector3, along: Vector3, len: number, width: number)
	-- полосы поперёк направления движения
	local across = Vector3.new(-along.Z, 0, along.X)
	local n = math.floor(len / 3)
	for i = 0, n - 1 do
		local off = (i - (n - 1) / 2) * 3
		local pos = center + across * off + Vector3.new(0, 0.27, 0)
		local cf = CFrame.lookAt(pos, pos + along)
		P(parent, Vector3.new(1.6, 0.05, width), cf, WHITE, M.SmoothPlastic, { CanCollide = false })
	end
end

-- Автобусная остановка
local function busStop(parent: Instance, cf: CFrame)
	local m = model(parent, "BusStop")
	P(m, Vector3.new(14, 0.4, 6), cf * CFrame.new(0, 0.6, 0), Color3.fromRGB(180, 180, 185), M.Concrete)
	for _, x in ipairs({ -6.5, 6.5 }) do
		P(m, Vector3.new(0.4, 8, 0.4), cf * CFrame.new(x, 4.4, 2.5), METAL, M.Metal)
	end
	P(m, Vector3.new(14.6, 0.5, 6.6), cf * CFrame.new(0, 8.6, 0.2), Color3.fromRGB(30, 170, 200), M.SmoothPlastic)
	P(m, Vector3.new(13, 6.5, 0.2), cf * CFrame.new(0, 4.3, 2.7), GLASS, M.Glass, { Transparency = 0.55 })
	local ad = P(m, Vector3.new(4.5, 6, 0.3), cf * CFrame.new(-6.5, 4.4, 0), WHITE, M.SmoothPlastic)
	Parts.text(ad, Enum.NormalId.Front, "💧 Помой машину!", Color3.fromRGB(20, 120, 200), WHITE)
	P(m, Vector3.new(9, 0.4, 1.6), cf * CFrame.new(1.5, 2.2, 1.6), Color3.fromRGB(150, 105, 70), M.Wood)
	local plate = P(m, Vector3.new(2.4, 2.4, 0.2), cf * CFrame.new(7.8, 10.5, -1), Color3.fromRGB(255, 255, 255), M.SmoothPlastic)
	Parts.text(plate, Enum.NormalId.Front, "🚌 7", Color3.fromRGB(20, 120, 200), WHITE)
	P(m, Vector3.new(0.25, 10, 0.25), cf * CFrame.new(7.8, 5.2, -1), METAL, M.Metal)
end

-- ---------------- магазины ----------------
type ShopSpec = { name: string, w: number, d: number?, h: number?, wall: Color3, awning: Color3, signColor: Color3?, kind: string? }

-- Магазин: фасад смотрит в -Z (на дорогу). cf — центр фасада на уровне тротуара
local function shop(parent: Instance, cf: CFrame, s: ShopSpec)
	local m = model(parent, "Shop")
	local w, d, h = s.w, s.d or 30, s.h or 22
	local body = cf * CFrame.new(0, 0, d / 2)
	-- корпус и цоколь
	P(m, Vector3.new(w, h, d), body * CFrame.new(0, h / 2 + 0.5, 0), s.wall, M.SmoothPlastic)
	P(m, Vector3.new(w + 0.4, 1.6, d + 0.4), body * CFrame.new(0, 1.3, 0), Color3.fromRGB(110, 110, 115), M.Slate)
	-- парапет и карниз
	P(m, Vector3.new(w + 1.2, 1.2, d + 1.2), body * CFrame.new(0, h + 1, 0), WHITE, M.Concrete)
	P(m, Vector3.new(w + 0.6, 0.6, 0.8), cf * CFrame.new(0, 11.6, -0.3), WHITE, M.Concrete)
	-- витрины с переплётом
	local glassW = w - 12
	P(m, Vector3.new(glassW, 8, 0.3), cf * CFrame.new(-3, 6.3, -0.1), GLASS, M.Glass, { Transparency = 0.35, Reflectance = 0.15 })
	local frames = math.max(2, math.floor(glassW / 6))
	for i = 0, frames do
		P(m, Vector3.new(0.45, 8.4, 0.5), cf * CFrame.new(-3 - glassW / 2 + i * glassW / frames, 6.3, -0.2), WHITE, M.SmoothPlastic)
	end
	P(m, Vector3.new(glassW + 0.4, 0.45, 0.55), cf * CFrame.new(-3, 10.4, -0.2), WHITE, M.SmoothPlastic)
	P(m, Vector3.new(glassW + 0.4, 0.45, 0.55), cf * CFrame.new(-3, 2.2, -0.2), WHITE, M.SmoothPlastic)
	-- дверь
	local dx = w / 2 - 4.5
	P(m, Vector3.new(5, 8.4, 0.5), cf * CFrame.new(dx, 6.3, -0.2), WHITE, M.SmoothPlastic)
	P(m, Vector3.new(4, 7.6, 0.3), cf * CFrame.new(dx, 6, -0.4), GLASS, M.Glass, { Transparency = 0.3 })
	P(m, Vector3.new(0.2, 2, 0.4), cf * CFrame.new(dx + 1.4, 6, -0.7), METAL, M.Metal)
	P(m, Vector3.new(5.6, 0.3, 2.2), cf * CFrame.new(dx, 0.75, -1.2), Color3.fromRGB(70, 60, 55), M.Fabric)
	-- полосатая маркиза
	local stripes = math.floor(w / 3)
	for i = 0, stripes - 1 do
		local x = -w / 2 + 1.5 + i * (w / stripes)
		local c = i % 2 == 0 and s.awning or WHITE
		Parts.wedge(m, Vector3.new(w / stripes, 1.8, 4), cf * CFrame.new(x, 11.4, -2.3) * CFrame.Angles(0, math.pi, 0), c, M.Fabric)
	end
	P(m, Vector3.new(w, 0.8, 0.3), cf * CFrame.new(0, 10.1, -4.3), s.awning, M.Fabric)
	-- вывеска с подсветкой
	local sw = math.min(w - 12, 19)
	local board = Parts.plate(m, Vector3.new(sw, 2.7, 0.5), cf * CFrame.new(0, 14.2, -0.5), s.signColor or DARK, M.SmoothPlastic, 1.2, { Name = "ShopSign" })
	sign(board, s.name, WHITE)
	P(m, Vector3.new(sw + 0.6, 0.3, 0.5), cf * CFrame.new(0, 15.85, -0.55), s.awning, M.Neon, { Name = "NightGlow" })
	P(m, Vector3.new(sw + 0.6, 0.3, 0.5), cf * CFrame.new(0, 12.6, -0.55), s.awning, M.Neon, { Name = "NightGlow" })
	-- окна второго этажа сбоку и сзади
	for i = 0, math.floor(w / 8) - 1 do
		P(m, Vector3.new(3.4, 3.4, 0.3), body * CFrame.new(-w / 2 + 4 + i * 8, h - 3, d / 2 + 0.1), GLASS, M.Glass)
	end
	-- крыша: кондиционеры, антенна
	P(m, Vector3.new(5, 2.6, 4), body * CFrame.new(-w / 4, h + 2.9, 3), Color3.fromRGB(200, 205, 210), M.Metal)
	Parts.cylZ(m, 0.2, 2.6, body * CFrame.new(-w / 4, h + 2.9, 0.95), DARK, M.Metal)
	P(m, Vector3.new(3, 2, 3), body * CFrame.new(w / 4, h + 2.4, 6), Color3.fromRGB(200, 205, 210), M.Metal)
	Parts.cylY(m, 6, 0.25, body * CFrame.new(w / 3, h + 4.5, -4), METAL, M.Metal)
	-- кадки у входа
	for _, x in ipairs({ dx - 3.8, dx + 3.8 }) do
		Parts.cylY(m, 2.2, 2, cf * CFrame.new(x, 1.6, -1.6), Color3.fromRGB(235, 235, 230), M.Concrete)
		Parts.ball(m, 2.4, cf * CFrame.new(x, 3.4, -1.6), Color3.fromRGB(70, 170, 80), M.Grass)
	end
	-- оформление по типу
	if s.kind == "cafe" then
		for i = 0, 1 do
			local t = cf * CFrame.new(-w / 2 + 7 + i * 9, 0.5, -8)
			Parts.cylY(m, 0.3, 4, t * CFrame.new(0, 3.2, 0), WHITE, M.SmoothPlastic)
			Parts.cylY(m, 3, 0.4, t * CFrame.new(0, 1.6, 0), METAL, M.Metal)
			Parts.cylY(m, 9, 0.3, t * CFrame.new(0, 5, 0), METAL, M.Metal)
			P(m, Vector3.new(7, 0.4, 7), t * CFrame.new(0, 9.4, 0), s.awning, M.Fabric)
			for _, cx in ipairs({ -2.6, 2.6 }) do
				P(m, Vector3.new(1.6, 0.3, 1.6), t * CFrame.new(cx, 2, 0), s.awning, M.SmoothPlastic)
				P(m, Vector3.new(1.6, 1.8, 0.25), t * CFrame.new(cx + (cx > 0 and 0.7 or -0.7), 3, 0) * CFrame.Angles(0, math.pi / 2, 0), s.awning, M.SmoothPlastic)
				P(m, Vector3.new(0.25, 2, 0.25), t * CFrame.new(cx, 1, 0), METAL, M.Metal)
			end
		end
		-- огромный пончик на крыше
		local don = Instance.new("Part")
		don.Anchored = true
		don.Shape = Enum.PartType.Cylinder
		don.Size = Vector3.new(2, 7, 7)
		don.CFrame = body * CFrame.new(0, h + 5.5, -d / 2 + 4) * CFrame.Angles(0, math.pi / 2, 0)
		don.Color = Color3.fromRGB(255, 140, 190)
		don.Material = M.SmoothPlastic
		don.Parent = m
		Parts.cylX(m, 2.1, 2.6, don.CFrame, Color3.fromRGB(150, 100, 60), M.SmoothPlastic)
	elseif s.kind == "pizza" then
		Parts.cylZ(m, 0.6, 8, body * CFrame.new(0, h + 5, -d / 2 + 2), Color3.fromRGB(255, 200, 80), M.SmoothPlastic)
		for k = 0, 5 do
			Parts.cylZ(m, 0.7, 1.4, body * CFrame.new(math.cos(k) * 2.4, h + 5 + math.sin(k) * 2.4, -d / 2 + 1.6), Color3.fromRGB(200, 50, 40), M.SmoothPlastic)
		end
	elseif s.kind == "market" then
		for i = 0, 2 do
			P(m, Vector3.new(4, 3, 3), cf * CFrame.new(-w / 2 + 4 + i * 5, 2, -3), Color3.fromRGB(170, 120, 70), M.WoodPlanks)
			for k = 0, 4 do
				Parts.ball(m, 1, cf * CFrame.new(-w / 2 + 2.6 + i * 5 + k * 0.7, 3.9, -3 + (k % 2) * 0.6), ({ Color3.fromRGB(230, 60, 50), Color3.fromRGB(255, 170, 40), Color3.fromRGB(120, 200, 60) })[i + 1], M.SmoothPlastic)
			end
		end
		-- тележки
		for i = 0, 2 do
			P(m, Vector3.new(2.4, 1.8, 3.4), cf * CFrame.new(w / 2 - 12 + i * 1.2, 2.4, -6), METAL, M.DiamondPlate, { Transparency = 0.2 })
		end
	elseif s.kind == "parts" then
		for i = 0, 3 do
			Parts.cylX(m, 1.6, 4, cf * CFrame.new(-w / 2 + 4 + i * 1.8, 2.5, -3), Color3.fromRGB(30, 30, 34), M.Rubber)
		end
	elseif s.kind == "cinema" then
		-- козырёк с лампочками
		P(m, Vector3.new(w - 6, 3.6, 6), cf * CFrame.new(0, 13.2, -3), Color3.fromRGB(200, 40, 60), M.SmoothPlastic)
		for i = 0, math.floor((w - 6) / 2) do
			Parts.ball(m, 0.6, cf * CFrame.new(-(w - 6) / 2 + i * 2, 11.3, -6), Color3.fromRGB(255, 230, 140), M.Neon, { Name = "NightGlow" })
		end
		local poster = P(m, Vector3.new(6, 8, 0.3), cf * CFrame.new(-w / 2 + 4, 6.5, -0.6), WHITE, M.SmoothPlastic)
		Parts.text(poster, Enum.NormalId.Front, "🚗 Форсаж\nна мойке", Color3.fromRGB(200, 40, 60), WHITE)
	elseif s.kind == "icecream" then
		Parts.cylY(m, 6, 4, body * CFrame.new(0, h + 3.5, -d / 2 + 4), Color3.fromRGB(230, 180, 110), M.SmoothPlastic)
		Parts.ball(m, 5, body * CFrame.new(0, h + 7.5, -d / 2 + 4), Color3.fromRGB(255, 190, 220), M.SmoothPlastic)
		Parts.ball(m, 1.2, body * CFrame.new(0.5, h + 10.2, -d / 2 + 4), Color3.fromRGB(230, 40, 60), M.SmoothPlastic)
	elseif s.kind == "flowers" then
		for i = 0, 4 do
			flowerBed(m, cf * CFrame.new(-w / 2 + 3 + i * 3.4, 0, -3), 3, 2.6)
		end
	end
	return m
end

-- Заправка: навес на столбах, колонки, магазинчик
local function gasStation(parent: Instance, cf: CFrame)
	local m = model(parent, "GasStation")
	P(m, Vector3.new(70, 0.3, 50), cf * CFrame.new(0, 0.4, 25), Color3.fromRGB(170, 172, 176), M.Concrete)
	-- навес
	for _, x in ipairs({ -18, 18 }) do
		for _, z in ipairs({ 12, 26 }) do
			P(m, Vector3.new(1.6, 16, 1.6), cf * CFrame.new(x, 8.4, z), WHITE, M.SmoothPlastic)
		end
	end
	P(m, Vector3.new(48, 2.4, 26), cf * CFrame.new(0, 17.4, 19), WHITE, M.SmoothPlastic)
	P(m, Vector3.new(48.4, 1.2, 26.4), cf * CFrame.new(0, 16, 19), Color3.fromRGB(230, 50, 50), M.SmoothPlastic)
	P(m, Vector3.new(44, 0.2, 22), cf * CFrame.new(0, 16.25, 19), Color3.fromRGB(255, 250, 230), M.Neon, { Name = "NightGlow" })
	local board = P(m, Vector3.new(15, 2, 0.4), cf * CFrame.new(0, 17.4, 5.8), Color3.fromRGB(230, 50, 50), M.SmoothPlastic)
	sign(board, "⛽ ЗАПРАВКА «КАПЛЯ»", WHITE)
	-- колонки
	for _, x in ipairs({ -10, 10 }) do
		P(m, Vector3.new(4, 0.6, 12), cf * CFrame.new(x, 0.8, 19), Color3.fromRGB(200, 200, 205), M.Concrete)
		for _, z in ipairs({ 15.5, 22.5 }) do
			P(m, Vector3.new(2.4, 5.4, 1.8), cf * CFrame.new(x, 3.8, z), Color3.fromRGB(240, 240, 245), M.SmoothPlastic)
			P(m, Vector3.new(2.5, 1.2, 1.9), cf * CFrame.new(x, 6, z), Color3.fromRGB(230, 50, 50), M.SmoothPlastic)
			P(m, Vector3.new(1.6, 1, 0.1), cf * CFrame.new(x, 4.6, z - 0.95), Color3.fromRGB(20, 40, 30), M.Neon)
			P(m, Vector3.new(0.4, 1.6, 0.6), cf * CFrame.new(x + 1.4, 3.4, z), DARK, M.Rubber)
		end
	end
	-- магазинчик сзади
	shop(m, cf * CFrame.new(0, 0, 34), { name = "Магазин 24/7", w = 36, d = 14, h = 14, wall = Color3.fromRGB(250, 250, 250), awning = Color3.fromRGB(230, 50, 50), signColor = Color3.fromRGB(230, 50, 50) })
	-- высокая стела с ценами
	Parts.cylY(m, 9, 0.7, cf * CFrame.new(31, 4.9, 4), METAL, M.Metal)
	local st = Parts.plate(m, Vector3.new(4.6, 5.4, 0.7), cf * CFrame.new(31, 10.5, 4), Color3.fromRGB(230, 50, 50), M.SmoothPlastic, 0.7)
	sign(st, "⛽\nАИ-95  $2\nАИ-98  $3", WHITE)
	-- машина у колонки
	later("hatch", Color3.fromRGB(80, 160, 230), cf * CFrame.new(-4.5, 0.5, 19), m)
end

-- Автосалон: стеклянная коробка, машины на подиумах
local function showroom(parent: Instance, cf: CFrame)
	local m = model(parent, "Showroom")
	local w, d, h = 64, 36, 20
	local body = cf * CFrame.new(0, 0, d / 2)
	P(m, Vector3.new(w, 0.6, d), body * CFrame.new(0, 0.6, 0), Color3.fromRGB(235, 238, 242), M.Marble)
	P(m, Vector3.new(w, h, 1), body * CFrame.new(0, h / 2 + 0.6, d / 2), Color3.fromRGB(60, 64, 72), M.SmoothPlastic)
	P(m, Vector3.new(w + 2, 2, d + 2), body * CFrame.new(0, h + 1.6, 0), Color3.fromRGB(40, 42, 48), M.SmoothPlastic)
	P(m, Vector3.new(w + 2, 0.4, 0.4), body * CFrame.new(0, h + 0.4, -d / 2 - 1), Color3.fromRGB(80, 220, 255), M.Neon, { Name = "NightGlow" })
	for _, x in ipairs({ -w / 2, w / 2 }) do
		P(m, Vector3.new(1, h, d), body * CFrame.new(x, h / 2 + 0.6, 0), GLASS, M.Glass, { Transparency = 0.5 })
	end
	P(m, Vector3.new(w, h, 0.4), body * CFrame.new(0, h / 2 + 0.6, -d / 2), GLASS, M.Glass, { Transparency = 0.55, Reflectance = 0.2, CanCollide = true })
	for i = 0, 8 do
		P(m, Vector3.new(0.6, h, 0.8), body * CFrame.new(-w / 2 + i * w / 8, h / 2 + 0.6, -d / 2), Color3.fromRGB(40, 42, 48), M.Metal)
	end
	local board = P(m, Vector3.new(20, 2.8, 0.6), body * CFrame.new(0, h + 1.7, -d / 2 - 1.2), Color3.fromRGB(20, 22, 28), M.SmoothPlastic)
	sign(board, "🚘 АВТОСАЛОН «ТУРБО»", Color3.fromRGB(80, 220, 255))
	local cars = { { "sport", Color3.fromRGB(230, 40, 50), -18 }, { "suv", Color3.fromRGB(30, 30, 34), 0 }, { "limo", Color3.fromRGB(250, 250, 250), 18 } }
	for _, c in ipairs(cars) do
		Parts.cylY(m, 0.8, 18, body * CFrame.new(c[3], 1.3, -2), Color3.fromRGB(220, 225, 232), M.Marble)
		later(c[1], c[2], body * CFrame.new(c[3], 1.7, -2) * CFrame.Angles(0, math.rad(35), 0), m)
		local tag = P(m, Vector3.new(4, 1.6, 0.2), body * CFrame.new(c[3], 1.6, -11.2), WHITE, M.SmoothPlastic)
		sign(tag, c[1] == "limo" and "$90 000" or c[1] == "sport" and "$55 000" or "$32 000", DARK)
	end
	-- флажки
	for i = 0, 3 do
		P(m, Vector3.new(0.3, 14, 0.3), cf * CFrame.new(-26 + i * 17, 7.4, -6), METAL, M.Metal)
		P(m, Vector3.new(2.4, 4, 0.1), cf * CFrame.new(-24.8 + i * 17, 12.2, -6), i % 2 == 0 and Color3.fromRGB(80, 220, 255) or Color3.fromRGB(255, 80, 120), M.Fabric)
	end
end

-- Парк: газон, дорожки, фонтан, деревья, скамейки, детская площадка
local function park(parent: Instance, cf: CFrame, w: number, d: number)
	local m = model(parent, "Park")
	P(m, Vector3.new(w, 0.6, d), cf * CFrame.new(0, 0.3, d / 2), Color3.fromRGB(105, 185, 85), M.Grass)
	P(m, Vector3.new(6, 0.7, d), cf * CFrame.new(0, 0.32, d / 2), Color3.fromRGB(225, 210, 180), M.Sand)
	P(m, Vector3.new(w, 0.7, 6), cf * CFrame.new(0, 0.32, d / 2), Color3.fromRGB(225, 210, 180), M.Sand)
	local f = ItemModels.build("fountain")
	f:PivotTo(cf * CFrame.new(0, 0.6, d / 2))
	f:ScaleTo(3)
	f.Parent = m
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		tree(m, (cf * CFrame.new(math.cos(a) * w * 0.36, 0.6, d / 2 + math.sin(a) * d * 0.36)).Position, 1.2 + (i % 3) * 0.2)
	end
	for _, z in ipairs({ d / 2 - 14, d / 2 + 14 }) do
		bench(m, cf * CFrame.new(5, 0.6, z) * CFrame.Angles(0, -math.pi / 2, 0))
		bench(m, cf * CFrame.new(-5, 0.6, z) * CFrame.Angles(0, math.pi / 2, 0))
	end
	-- горка и качели
	local pg = cf * CFrame.new(w * 0.28, 0.6, d * 0.78)
	P(m, Vector3.new(14, 0.4, 12), pg * CFrame.new(0, 0.1, 0), Color3.fromRGB(240, 180, 90), M.Sand)
	P(m, Vector3.new(4, 6, 4), pg * CFrame.new(-3, 3, 0), Color3.fromRGB(70, 150, 230), M.SmoothPlastic)
	Parts.wedge(m, Vector3.new(3, 6, 8), pg * CFrame.new(-3, 3, 6) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(255, 200, 60), M.SmoothPlastic)
	for _, x in ipairs({ 2, 7 }) do
		P(m, Vector3.new(0.4, 7, 0.4), pg * CFrame.new(x, 3.5, -3), Color3.fromRGB(230, 60, 80), M.Metal)
		P(m, Vector3.new(0.4, 7, 0.4), pg * CFrame.new(x, 3.5, 3), Color3.fromRGB(230, 60, 80), M.Metal)
	end
	P(m, Vector3.new(0.4, 0.4, 6.4), pg * CFrame.new(4.5, 7, 0), Color3.fromRGB(230, 60, 80), M.Metal)
	P(m, Vector3.new(1.6, 0.3, 1), pg * CFrame.new(4.5, 1.8, -1.4), Color3.fromRGB(150, 105, 70), M.Wood)
	P(m, Vector3.new(1.6, 0.3, 1), pg * CFrame.new(4.5, 1.8, 1.4), Color3.fromRGB(150, 105, 70), M.Wood)
	local board = P(m, Vector3.new(9, 1.7, 0.4), cf * CFrame.new(0, 4.4, 1.5), Color3.fromRGB(60, 150, 80), M.SmoothPlastic)
	sign(board, "🌳 Парк «Солнечный»", WHITE)
	P(m, Vector3.new(0.5, 5, 0.5), cf * CFrame.new(-4, 2.5, 1.5), Color3.fromRGB(150, 105, 70), M.Wood)
	P(m, Vector3.new(0.5, 5, 0.5), cf * CFrame.new(4, 2.5, 1.5), Color3.fromRGB(150, 105, 70), M.Wood)
end

-- ---------------- сборка ----------------
local function crossStreet(f: Instance, xc: number)
	local rh, sw = Config.ROAD_HALF, Config.SIDEWALK
	local ch = City.CROSS_HALF
	local len = 290 -- половина острова: две улицы стыкуются посередине
	P(f, Vector3.new(ch * 2, 0.4, len), CFrame.new(xc, 0.05, 0), ASPHALT, M.Asphalt, { Name = "Road" })
	P(f, Vector3.new(0.35, 0.42, len), CFrame.new(xc - 0.35, 0.06, 0), Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false })
	P(f, Vector3.new(0.35, 0.42, len), CFrame.new(xc + 0.35, 0.06, 0), Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false })
	-- тротуары поперечной улицы (кроме перекрёстка)
	for side = -1, 1, 2 do
		for zs = -1, 1, 2 do
			local z0 = rh + sw
			local zlen = len / 2 - z0
			P(f, Vector3.new(sw, 0.7, zlen), CFrame.new(xc + side * (ch + sw / 2), 0.2, zs * (z0 + zlen / 2)), SIDEWALK, M.Concrete, { Name = "Sidewalk" })
			P(f, Vector3.new(0.5, 0.75, zlen), CFrame.new(xc + side * (ch + 0.25), 0.22, zs * (z0 + zlen / 2)), CURB, M.Concrete)
		end
	end
	-- зебры: на главной улице по обе стороны перекрёстка и на поперечной
	for side = -1, 1, 2 do
		zebra(f, Vector3.new(xc + side * (ch + 4), 0, 0), Vector3.new(1, 0, 0), rh * 2 - 2, 6)
		zebra(f, Vector3.new(xc, 0, side * (rh + Config.SIDEWALK + 4)), Vector3.new(0, 0, 1), ch * 2 - 2, 6)
	end
	-- стоп-линии
	for side = -1, 1, 2 do
		P(f, Vector3.new(0.8, 0.05, rh), CFrame.new(xc + side * (ch + 8), 0.27, side * -rh / 2), WHITE, M.SmoothPlastic, { CanCollide = false })
	end
	-- светофоры на углах
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local pos = Vector3.new(xc + sx * (ch + 2), 0.55, sz * (rh + 2))
			local axis = (sx * sz > 0) and 0 or 1
			local look = axis == 0 and Vector3.new(0, 0, -sz) or Vector3.new(-sx, 0, 0)
			trafficLight(f, CFrame.lookAt(pos, pos + look), axis, axis == 0 and Vector3.new(sx, 0, 0) or Vector3.new(0, 0, sz))
		end
	end
	-- дорожные знаки с названием улиц
	local post = P(f, Vector3.new(0.4, 10, 0.4), CFrame.new(xc + ch + 3, 5.4, rh + 4.5), METAL, M.Metal)
	local s1 = P(f, Vector3.new(10, 1.6, 0.2), CFrame.new(xc + ch + 3, 10, rh + 4.5), Color3.fromRGB(30, 120, 70), M.SmoothPlastic)
	sign(s1, "ул. Мойщиков", WHITE)
	local s2 = P(f, Vector3.new(0.2, 1.6, 10), CFrame.new(xc + ch + 3, 8.2, rh + 4.5), Color3.fromRGB(30, 120, 70), M.SmoothPlastic)
	Parts.text(s2, Enum.NormalId.Right, "Пенный пр.", WHITE)
	_ = post
end

-- ряд магазинов вдоль главной улицы за перекрёстком
local function shopRow(f: Instance, x0: number, dir: number, side: number, list: { ShopSpec })
	local rh, sw = Config.ROAD_HALF, Config.SIDEWALK
	local z = side * (rh + sw + 4)
	local x = x0
	for _, s in ipairs(list) do
		local cx = x + dir * s.w / 2
		local cf = CFrame.new(cx, 0.5, z) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0)
		-- площадка перед магазином
		P(f, Vector3.new(s.w + 4, 0.7, 8), CFrame.new(cx, 0.2, side * (rh + sw + 4)), SIDEWALK, M.Concrete)
		if s.kind == "gas" then
			gasStation(f, cf)
		elseif s.kind == "showroom" then
			showroom(f, cf)
		elseif s.kind == "park" then
			park(f, cf, s.w, s.d or 80)
		else
			shop(f, cf * CFrame.new(0, 0, 0), s)
		end
		x += dir * (s.w + 6)
	end
	return x
end

-- припаркованные машины вдоль поперечной улицы (по ней клиенты не ездят)
local function parked(f: Instance, xc: number, seed: number)
	local rng = Random.new(seed)
	local classes = { "hatch", "sedan", "suv", "sport" }
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local z = Config.ROAD_HALF + Config.SIDEWALK + 24
			while z < 112 do
				if rng:NextNumber() < 0.5 then
					later(classes[rng:NextInteger(1, 4)], CarModels.COLORS[rng:NextInteger(1, #CarModels.COLORS)], CFrame.new(xc + sx * (City.CROSS_HALF - 4.2), 0.25, sz * z) * CFrame.Angles(0, sz > 0 and 0 or math.pi, 0), f, true)
				end
				z += 22
			end
		end
	end
end

-- Мелочи дороги: люки, ливнёвки, заплатки асфальта, швы тротуара, стрелки у перекрёстков
local function streetDetails(f: Instance)
	local rh, sw = Config.ROAD_HALF, Config.SIDEWALK
	local soft = { CanCollide = false, CanQuery = false, CastShadow = false }
	local iron = Color3.fromRGB(48, 50, 56)
	local rng = Random.new(77)
	local cx, ch = City.CROSS_X, City.CROSS_HALF
	for x = -285, 285, 95 do
		local z = (x / 95) % 2 == 0 and 8 or -8
		Parts.cylY(f, 0.06, 3.4, CFrame.new(x + 20, 0.27, z), iron, M.DiamondPlate, table.clone(soft))
		Parts.cylY(f, 0.08, 2.6, CFrame.new(x + 20, 0.27, z), Color3.fromRGB(70, 73, 80), M.DiamondPlate, table.clone(soft))
		P(f, Vector3.new(rng:NextNumber(8, 16), 0.04, rng:NextNumber(4, 7)), CFrame.new(x - 14, 0.26, -z), Color3.fromRGB(50, 52, 57), M.Asphalt, table.clone(soft))
	end
	for x = -320, 320, 80 do
		for side = -1, 1, 2 do
			P(f, Vector3.new(3.4, 0.06, 1.1), CFrame.new(x + 12, 0.27, side * (rh - 1.3)), iron, M.Metal, table.clone(soft))
			for k = -2, 2 do
				P(f, Vector3.new(0.2, 0.08, 0.9), CFrame.new(x + 12 + k * 0.6, 0.27, side * (rh - 1.3)), Color3.fromRGB(110, 114, 122), M.Metal, table.clone(soft))
			end
		end
	end
	for x = -370, 370, 10 do
		for side = -1, 1, 2 do
			if math.abs(math.abs(x) - cx) > ch + sw and Config.sidewalkFree(x, side, 0) then
				P(f, Vector3.new(0.12, 0.04, sw - 0.5), CFrame.new(x, 0.56, side * (rh + sw / 2 + 0.2)), Color3.fromRGB(165, 160, 152), M.Concrete, table.clone(soft))
			end
		end
	end
	-- стрелки «прямо» перед перекрёстками (движение на стороне +Z идёт к −X)
	for sx = -1, 1, 2 do
		for dir = -1, 1, 2 do
			local ax = sx * cx - dir * (ch + 22)
			local cf = CFrame.lookAt(Vector3.new(ax, 0.27, -dir * 8), Vector3.new(ax + dir, 0.27, -dir * 8))
			P(f, Vector3.new(0.6, 0.05, 6), cf * CFrame.new(0, 0, 1.5), WHITE, M.SmoothPlastic, table.clone(soft))
			for s = -1, 1, 2 do
				P(f, Vector3.new(0.6, 0.05, 2.6), cf * CFrame.new(s * 0.8, 0, -0.7) * CFrame.Angles(0, s * math.rad(40), 0), WHITE, M.SmoothPlastic, table.clone(soft))
			end
		end
	end
end

-- одна улица (центр в z = 0); k = 1 — северная, 2 — южная. Сторона inner смотрит в середину острова.
function City.build(f: Instance, k: number)
	local rh, sw = Config.ROAD_HALF, Config.SIDEWALK
	local cx = City.CROSS_X
	local ch = City.CROSS_HALF
	crossStreet(f, cx)
	crossStreet(f, -cx)
	local start = cx + ch + sw + 4
	local cafe: ShopSpec = { name = "🍩 Кафе «Пончик»", w = 44, wall = Color3.fromRGB(255, 220, 230), awning = Color3.fromRGB(255, 110, 160), signColor = Color3.fromRGB(200, 60, 120), kind = "cafe" }
	local pizza: ShopSpec = { name = "🍕 Пиццерия «Мама Мия»", w = 40, wall = Color3.fromRGB(255, 235, 190), awning = Color3.fromRGB(220, 50, 40), signColor = Color3.fromRGB(40, 130, 60), kind = "pizza" }
	local market: ShopSpec = { name = "🛒 Супермаркет «Фреш»", w = 60, h = 26, wall = Color3.fromRGB(225, 245, 225), awning = Color3.fromRGB(60, 170, 80), signColor = Color3.fromRGB(40, 140, 60), kind = "market" }
	local parts: ShopSpec = { name = "🔧 Автозапчасти «Гайка»", w = 42, wall = Color3.fromRGB(220, 225, 235), awning = Color3.fromRGB(255, 160, 40), signColor = Color3.fromRGB(40, 60, 100), kind = "parts" }
	local gas: ShopSpec = { name = "Заправка", w = 70, wall = WHITE, awning = WHITE, kind = "gas" }
	local salon: ShopSpec = { name = "Автосалон", w = 64, wall = WHITE, awning = WHITE, kind = "showroom" }
	local ice: ShopSpec = { name = "🍦 Мороженое", w = 30, h = 16, wall = Color3.fromRGB(220, 245, 255), awning = Color3.fromRGB(80, 200, 240), signColor = Color3.fromRGB(240, 110, 170), kind = "icecream" }
	local parkSpec: ShopSpec = { name = "Парк", w = 100, d = 84, wall = WHITE, awning = WHITE, kind = "park" }
	local burger: ShopSpec = { name = "🍔 Бургерная «Бум»", w = 44, wall = Color3.fromRGB(255, 230, 170), awning = Color3.fromRGB(240, 120, 30), signColor = Color3.fromRGB(180, 40, 30), kind = "cafe" }
	local cinema: ShopSpec = { name = "🎬 Кинотеатр «Звезда»", w = 64, h = 30, wall = Color3.fromRGB(70, 50, 110), awning = Color3.fromRGB(255, 200, 60), signColor = Color3.fromRGB(200, 40, 60), kind = "cinema" }
	local pharmacy: ShopSpec = { name = "💊 Аптека", w = 30, wall = WHITE, awning = Color3.fromRGB(40, 180, 120), signColor = Color3.fromRGB(40, 160, 110) }
	local flowers: ShopSpec = { name = "🌷 Цветы", w = 30, h = 16, wall = Color3.fromRGB(250, 230, 245), awning = Color3.fromRGB(200, 90, 200), signColor = Color3.fromRGB(160, 60, 170), kind = "flowers" }
	local bank: ShopSpec = { name = "🏦 Банк", w = 46, h = 26, wall = Color3.fromRGB(232, 226, 210), awning = Color3.fromRGB(40, 90, 160), signColor = Color3.fromRGB(30, 70, 130) }
	local pets: ShopSpec = { name = "🐶 Зоомагазин", w = 42, wall = Color3.fromRGB(215, 240, 255), awning = Color3.fromRGB(255, 180, 60), signColor = Color3.fromRGB(230, 130, 40) }
	local toys: ShopSpec = { name = "🧸 Игрушки", w = 40, wall = Color3.fromRGB(255, 225, 200), awning = Color3.fromRGB(120, 110, 240), signColor = Color3.fromRGB(100, 80, 210) }
	if k == 1 then
		shopRow(f, start, 1, -1, { gas, ice })
		shopRow(f, start, 1, 1, { cafe, pizza })
		shopRow(f, -start, -1, -1, { cinema, pharmacy })
		shopRow(f, -start, -1, 1, { parkSpec })
	else
		shopRow(f, start, 1, 1, { salon, flowers })
		shopRow(f, start, 1, -1, { market, parts })
		shopRow(f, -start, -1, 1, { burger, toys })
		shopRow(f, -start, -1, -1, { bank, pets })
	end
	-- тротуары главной улицы за перекрёстками (у участков они уже есть), припаркованные машины
	parked(f, cx, 10 + k)
	parked(f, -cx, 20 + k)
	-- мелочи вдоль всей улицы
	local span = Config.PLOT_SPACING * 2
	for x = -cx + 34, cx - 30, 38 do
		for side = -1, 1, 2 do
			local z = side * (rh + sw - 1.2)
			local k = math.floor(x / 38) % 3
			if not Config.sidewalkFree(x, side, 2) then
				k = 2
			end
			if k == 0 then
				hydrant(f, Vector3.new(x, 0.55, z))
			elseif k == 1 then
				bin(f, Vector3.new(x, 0.55, z))
			end
		end
	end
	streetDetails(f)
	-- автобусные остановки у середины улицы
	busStop(f, CFrame.new(0, 0.2, rh + sw / 2 + 0.5))
	busStop(f, CFrame.new(0, 0.2, -(rh + sw / 2 + 0.5)) * CFrame.Angles(0, math.pi, 0))
	_ = span
end

-- Светофоры переключаются: главная улица 10 с зелёный, 2 с жёлтый, потом поперечная
function City.start()
	task.spawn(function()
		local phase = 0
		local off = { red = Color3.fromRGB(90, 30, 30), yellow = Color3.fromRGB(90, 80, 30), green = Color3.fromRGB(30, 90, 40) }
		local on = { red = Color3.fromRGB(255, 50, 40), yellow = Color3.fromRGB(255, 200, 40), green = Color3.fromRGB(60, 255, 100) }
		while true do
			for _, l in ipairs(lights) do
				local mine = (phase < 2) == (l.axis == 0)
				local state = mine and (phase % 2 == 0 and "green" or "yellow") or "red"
				for _, k in ipairs({ "red", "yellow", "green" }) do
					local part = (l :: any)[k] :: BasePart
					local active = k == state
					part.Color = active and on[k] or off[k]
					part.Material = active and M.Neon or M.SmoothPlastic
				end
			end
			task.wait(phase % 2 == 0 and 10 or 2)
			phase = (phase + 1) % 4
		end
	end)
end

return City
