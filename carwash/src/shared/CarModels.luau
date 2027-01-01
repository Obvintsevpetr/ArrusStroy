-- Машины клиентов: пять классов. Опора "Root" на земле в центре, перед смотрит в -Z.
-- Гладкий кузов вырезает CarBody, здесь — колёса, фары, зеркала, салон и мелкая отделка.
local Parts = require(script.Parent.Parts)
local CarBody = require(script.Parent.CarBody)
local P, cylX, cylZ = Parts.P, Parts.cylX, Parts.cylZ

local CarModels = {}

local M = Enum.Material
local GLASS = Color3.fromRGB(34, 48, 70)
local TIRE = Color3.fromRGB(28, 28, 32)
local RIM = Color3.fromRGB(200, 205, 215)
local DARK = Color3.fromRGB(30, 31, 36)
local CHROME = Color3.fromRGB(228, 231, 238)
CarModels.DIRT = Color3.fromRGB(112, 84, 52)

type Spec = CarBody.Spec
export type Cell = CarBody.Cell
local SPECS = CarBody.SPECS
CarModels.SPECS = SPECS

CarModels.COLORS = {
	Color3.fromRGB(220, 50, 55), Color3.fromRGB(40, 110, 220), Color3.fromRGB(245, 245, 248),
	Color3.fromRGB(30, 30, 35), Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 170, 90),
	Color3.fromRGB(150, 155, 165), Color3.fromRGB(255, 130, 40), Color3.fromRGB(120, 60, 190),
	Color3.fromRGB(30, 190, 200), Color3.fromRGB(150, 25, 40),
}

-- Длина машины (для очереди)
function CarModels.length(classId: string): number
	return (SPECS[classId] or SPECS.sedan).L
end

local function wheel(m: Model, x: number, z: number, r: number, chrome: boolean?, simple: boolean?, idx: number)
	local side = x > 0 and 1 or -1
	local metal = chrome and Color3.fromRGB(235, 235, 240) or RIM
	local c = CFrame.new(x, r, z)
	cylX(m, 1.1, r * 2, c, TIRE, M.Rubber, { Name = "Wheel" })
	local function spin(p: BasePart)
		p.CanCollide = false
		p.CanTouch = false
		p:SetAttribute("W", idx)
	end
	if simple then
		cylX(m, 0.2, r * 1.3, c * CFrame.new(side * 0.5, 0, 0), metal, M.Metal, { Name = "Rim" })
		return
	end
	-- боковина, канавки протектора, тормозной диск с суппортом
	cylX(m, 0.06, r * 1.72, c * CFrame.new(side * 0.55, 0, 0), Color3.fromRGB(52, 53, 58), M.Rubber, { CanCollide = false })
	for _, dx in ipairs({ -0.28, 0, 0.28 }) do
		cylX(m, 0.05, r * 2 + 0.03, c * CFrame.new(dx, 0, 0), Color3.fromRGB(14, 14, 16), M.Rubber, { CanCollide = false })
	end
	cylX(m, 0.1, r * 1.1, c * CFrame.new(side * 0.54, 0, 0), Color3.fromRGB(120, 124, 132), M.Metal, { CanCollide = false })
	P(m, Vector3.new(0.1, r * 0.24, r * 0.16), c * CFrame.new(side * 0.56, r * 0.4, r * 0.1), Color3.fromRGB(210, 40, 45), M.SmoothPlastic, { CanCollide = false })
	-- обод: кольцо, спицы, ступица, болты
	spin(cylX(m, 0.2, r * 1.36, c * CFrame.new(side * 0.5, 0, 0), DARK, M.Metal, { Name = "Rim" }))
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		spin(P(m, Vector3.new(0.1, r * 0.1, r * 0.44), c * CFrame.new(side * 0.62, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, r * 0.66, 0), metal, M.Metal))
	end
	for k = 0, 4 do
		local a = CFrame.Angles(k / 5 * math.pi * 2, 0, 0)
		spin(P(m, Vector3.new(0.12, r * 0.62, r * 0.2), c * CFrame.new(side * 0.62, 0, 0) * a * CFrame.new(0, r * 0.34, 0), metal, M.Metal))
		spin(cylX(m, 0.08, r * 0.1, c * CFrame.new(side * 0.7, 0, 0) * a * CFrame.new(0, r * 0.17, 0), DARK, M.Metal))
	end
	spin(cylX(m, 0.16, r * 0.26, c * CFrame.new(side * 0.64, 0, 0), chrome and Color3.fromRGB(255, 205, 70) or metal, M.Metal))
end

-- Поверхность машины, разбитая на клетки: каждая пачкается, мылится и вытирается отдельно.
local cellCache: { [string]: { Cell } } = {}
function CarModels.cells(classId: string): { Cell }
	local hit = cellCache[classId]
	if not hit then
		hit = CarBody.cells(SPECS[classId] or SPECS.sedan)
		cellCache[classId] = hit
	end
	return hit
end

-- Мелкая деталь отделки: не мешает лучу мойки, физике и не бросает тень
local TRIM = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

local function egg(m: Model, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, name: string?): Part
	local p = Parts.egg(m, size, cf, color, mat, table.clone(TRIM))
	if name then
		p.Name = name
	end
	return p
end

-- линия из тонких стержней по точкам (пустые точки пропускаем)
local function line(m: Model, pts: { Vector3? }, d: number, color: Color3, mat: Enum.Material?, name: string?)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		if a and b and (b - a).Magnitude > 0.02 then
			local p = cylZ(m, (b - a).Magnitude + d * 0.4, d, CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis), color, mat, table.clone(TRIM))
			if name then
				p.Name = name
			end
		end
	end
end

-- фары, фонари, решётка и номера — на поверхности кузова
local function lamps(m: Model, s: Spec, classId: string)
	local b = s.body
	local hi = b.y + b.bu * 0.42
	for side = -1, 1, 2 do
		local x = side * b.a * 0.66
		local v = CarBody.endAt(b, -1, x, hi)
		if v then
			local cf = CarBody.frame(b, v)
			egg(m, Vector3.new(1.75, 0.72, 0.3), cf, DARK)
			egg(m, Vector3.new(1.5, 0.52, 0.42), cf, Color3.fromRGB(255, 252, 235), M.Neon, "Headlight")
			egg(m, Vector3.new(0.4, 0.4, 0.5), cf * CFrame.new(side * -0.3, 0, 0), Color3.fromRGB(190, 225, 255), M.Glass)
		end
		local r = CarBody.endAt(b, 1, x, hi + 0.08)
		if r then
			local cf = CarBody.frame(b, r)
			egg(m, Vector3.new(1.7, 0.62, 0.3), cf, Color3.fromRGB(120, 12, 22))
			egg(m, Vector3.new(1.35, 0.36, 0.42), cf, Color3.fromRGB(240, 30, 42), M.Neon, "Taillight")
		end
		local fog = CarBody.endAt(b, -1, side * b.a * 0.6, b.y - b.bd * 0.45)
		if fog then
			egg(m, Vector3.new(0.7, 0.26, 0.34), CarBody.frame(b, fog, 0.06), Color3.fromRGB(255, 244, 205))
		end
	end
	-- решётка радиатора
	local g = CarBody.endAt(b, -1, 0, b.y)
	if g then
		local cf = CarBody.frame(b, g)
		egg(m, Vector3.new(s.W * 0.5, classId == "suv" and 1.15 or 0.8, 0.3), cf, DARK)
		for k = -1, 1 do
			local pts = {}
			for i = -4, 4 do
				pts[i + 5] = CarBody.endAt(b, -1, i * s.W * 0.05, b.y + k * 0.18)
			end
			line(m, pts, 0.07, CHROME, M.Metal)
		end
		cylZ(m, 0.1, 0.42, cf * CFrame.new(0, 0.56, -0.02), CHROME, M.Metal, table.clone(TRIM))
	end
	-- красная полоса между фонарями
	if classId ~= "hatch" then
		local pts = {}
		for i = -6, 6 do
			pts[i + 7] = CarBody.endAt(b, 1, i * b.a * 0.1, hi + 0.08)
		end
		line(m, pts, 0.11, Color3.fromRGB(235, 30, 42), M.Neon)
	end
	for dir = -1, 1, 2 do
		local v = CarBody.endAt(b, dir, 0, b.y - b.bd * 0.5)
		if v then
			local cf = CarBody.frame(b, v, 0.1)
			local plate = P(m, Vector3.new(1.9, 0.5, 0.05), CFrame.lookAt(cf.Position, cf.Position + Vector3.new(0, 0, dir)), Color3.new(1, 1, 1), nil, TRIM)
			if dir > 0 then
				Parts.text(plate, Enum.NormalId.Front, string.format("%03d CW", math.random(100, 999)), DARK)
			end
		end
	end
end

local function details(m: Model, s: Spec, classId: string, color: Color3)
	local b, c = s.body, s.cabin
	local z0, z1 = c.z - c.cf, c.z + c.cb
	for side = -1, 1, 2 do
		-- швы дверей, ручки, линия вдоль борта
		local doors = classId == "sport" and { z0 + 2.6, z1 - 3.2 } or classId == "limo" and { z0 + 2.4, -4.4, 5, z1 - 2 } or { z0 + 2, c.z + 0.2, z1 - 1.9 }
		for i, z in ipairs(doors) do
			local pts = {}
			for k = 0, 6 do
				local y = b.y - b.bd * 0.55 + k / 6 * (s.belt - 0.12 - (b.y - b.bd * 0.55))
				pts[k + 1] = CarBody.side(b, side, y, z + (y - b.y) * 0.1)
			end
			line(m, pts, 0.05, DARK)
			if i > 1 then
				local v = CarBody.side(b, side, b.y + b.bu * 0.4, z - 0.75)
				if v then
					egg(m, Vector3.new(0.85, 0.16, 0.2), CarBody.frame(b, v, 0.03), CHROME, M.Metal)
				end
			end
		end
		local crease = {}
		for i = 0, 12 do
			crease[i + 1] = CarBody.side(b, side, b.y + b.bu * 0.12, (i / 12 - 0.5) * (s.L - 3.2))
		end
		if s.Chrome then
			line(m, crease, 0.13, CHROME, M.Metal)
		end
		-- зеркало на ножке
		local mz = z0 + 1.7
		local foot = CarBody.side(c, side, s.belt + 0.35, mz) or Vector3.new(side * (c.a - 0.3), s.belt + 0.35, mz)
		local head = foot + Vector3.new(side * 0.75, 0.12, -0.05)
		Parts.rod(m, foot, head, 0.16, DARK, nil, TRIM)
		egg(m, Vector3.new(0.85, 0.56, 0.5), CFrame.new(head) * CFrame.Angles(0, side * math.rad(12), 0), color).Name = "Mirror"
		egg(m, Vector3.new(0.66, 0.4, 0.2), CFrame.new(head + Vector3.new(0, 0, 0.18)), Color3.fromRGB(190, 215, 235), M.Glass)
		-- повторитель поворота и дворник
		local rep = CarBody.side(b, side, b.y + b.bu * 0.3, s.WZ[1] + s.R + 0.9)
		if rep then
			egg(m, Vector3.new(0.45, 0.16, 0.14), CarBody.frame(b, rep), Color3.fromRGB(255, 160, 40))
		end
		local w0, w1 = CarBody.endAt(c, -1, side * 0.25, s.belt + 0.25), CarBody.endAt(c, -1, side * c.a * 0.62, s.belt + 0.55)
		if w0 and w1 then
			line(m, { w0 + Vector3.new(0, 0, -0.06), w1 + Vector3.new(0, 0, -0.06) }, 0.08, DARK)
		end
	end
	-- швы капота и багажника
	local hood, boot = {}, {}
	for i = -6, 6 do
		hood[i + 7] = CarBody.topAt(b, i * b.a * 0.12, -s.L / 2 + 1.5 + math.abs(i) * 0.03)
		boot[i + 7] = CarBody.topAt(b, i * b.a * 0.12, s.L / 2 - 1.2)
	end
	line(m, hood, 0.05, DARK)
	if classId == "sedan" or classId == "limo" or classId == "sport" then
		line(m, boot, 0.05, DARK)
	end
	for side = -1, 1, 2 do
		local pts = {}
		for i = 0, 5 do
			pts[i + 1] = CarBody.topAt(b, side * b.a * 0.72, -s.L / 2 + 1.7 + i / 5 * (z0 + 0.6 + s.L / 2 - 1.7))
		end
		line(m, pts, 0.05, DARK)
	end
	-- салон: сиденья, руль, экран
	local seat = classId == "sport" and Color3.fromRGB(170, 40, 45) or classId == "limo" and Color3.fromRGB(225, 205, 175) or Color3.fromRGB(95, 90, 90)
	for side = -1, 1, 2 do
		egg(m, Vector3.new(1.5, 1.5, 0.7), CFrame.new(side * c.a * 0.45, s.belt + 0.35, c.z - 0.5), seat, M.Fabric)
		egg(m, Vector3.new(0.8, 0.5, 0.35), CFrame.new(side * c.a * 0.45, s.belt + 1.1, c.z - 0.45), seat, M.Fabric)
	end
	cylZ(m, 0.1, 0.95, CFrame.new(-c.a * 0.45, s.belt + 0.35, c.z - 1.9) * CFrame.Angles(math.rad(-20), 0, 0), DARK, nil, table.clone(TRIM))
	-- выхлоп
	for side = -1, classId == "hatch" and -1 or 1, 2 do
		cylZ(m, 0.9, 0.4, CFrame.new(side * s.W * 0.27, b.y - b.bd * 0.78, s.L / 2 - 0.5), CHROME, M.Metal, table.clone(TRIM))
		cylZ(m, 0.92, 0.28, CFrame.new(side * s.W * 0.27, b.y - b.bd * 0.78, s.L / 2 - 0.5), Color3.fromRGB(15, 15, 18), nil, table.clone(TRIM))
	end
	-- особенности класса
	if classId == "suv" then
		for side = -1, 1, 2 do
			local pts = {}
			for i = 0, 6 do
				local v = CarBody.topAt(c, side * c.a * 0.66, c.z - c.cf * 0.5 + i / 6 * (c.cf * 0.5 + c.cb * 0.7))
				pts[i + 1] = v and v + Vector3.new(0, i % 6 == 0 and 0.06 or 0.3, 0)
			end
			line(m, pts, 0.18, CHROME, M.Metal)
		end
	elseif classId == "sport" then
		-- гоночные полосы по капоту, крыше и багажнику
		local stripe = color.R + color.G + color.B > 2.2 and Color3.fromRGB(30, 30, 35) or Color3.fromRGB(245, 245, 248)
		for side = -1, 1, 2 do
			for i = 0, 17 do
				local za, zb = -s.L / 2 + 0.9 + i * (s.L - 1.8) / 18, -s.L / 2 + 0.9 + (i + 1) * (s.L - 1.8) / 18
				local function surf(z: number): Vector3?
					local t1, t2 = CarBody.topAt(b, side * 0.55, z), CarBody.topAt(c, side * 0.55, z)
					return t2 and (not t1 or t2.Y > t1.Y) and t2 or t1
				end
				local a1, a2 = surf(za), surf(zb)
				local roof = CarBody.value(c, Vector3.new(0, s.belt + 0.7, (za + zb) / 2)) < 1
				if a1 and a2 and (not roof or math.abs(a1.Y - a2.Y) < 0.22) then
					P(m, Vector3.new(0.6, 0.05, (a2 - a1).Magnitude + 0.05), CFrame.lookAt((a1 + a2) / 2 + Vector3.new(0, roof and 0.05 or 0.01, 0), a2 + Vector3.new(0, roof and 0.05 or 0.01, 0)), stripe, nil, TRIM)
				end
			end
		end
	else
		local fin = CarBody.topAt(c, 0, c.z + c.cb * 0.6)
		if fin then
			egg(m, Vector3.new(0.14, 0.34, 0.8), CFrame.new(fin) * CFrame.Angles(math.rad(-14), 0, 0), color)
		end
	end
end

-- simple = true — упрощённая машина для декораций города (меньше деталей)
function CarModels.build(classId: string, color: Color3, spots: number, simple: boolean?): Model
	local s = SPECS[classId] or SPECS.sedan
	local m = Instance.new("Model")
	m.Name = "Car"
	local root = Parts.root(m, "Root", Vector3.new(s.W, 1, s.L))
	local shapes = CarBody.parts(SPECS[classId] and classId or "sedan")
	for _, p in ipairs(shapes) do
		if p.Name == "Glass" then
			p.Color = GLASS
			p.Material = M.Glass
			p.Transparency = 0.28
			p.Reflectance = 0.18
		elseif p.Name == "Skirt" then
			p.Color = DARK
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		else
			p.Color = color
			p.Reflectance = 0.06
			p:SetAttribute("Paint", true)
		end
		p.Parent = m
	end
	if #shapes == 0 then
		-- запасной вид, если вырезать кузов не вышло
		local b, c = s.body, s.cabin
		Parts.rbox(m, Vector3.new(s.W, b.bu + b.bd, s.L), CFrame.new(0, b.y + (b.bu - b.bd) / 2, 0), color, nil, 0.9, { Name = "Body" })
		Parts.egg(m, Vector3.new(c.a * 2, c.bu * 2, c.cf + c.cb), CFrame.new(0, c.y, c.z), GLASS, M.Glass, { Name = "Glass" })
	end
	-- тёмное днище внутри арок
	P(m, Vector3.new(s.W - 2.3, s.belt - 1.2, s.L - 2.4), CFrame.new(0, 0.85 + (s.belt - 1.2) / 2, 0), DARK, nil, TRIM)
	lamps(m, s, classId)
	if s.Spoiler then
		local deck = (CarBody.topAt(s.body, 0, s.L / 2 - 1) or Vector3.new(0, s.belt, 0)).Y
		Parts.egg(m, Vector3.new(s.W - 0.4, 0.22, 1.5), CFrame.new(0, deck + 0.85, s.L / 2 - 0.9) * CFrame.Angles(math.rad(6), 0, 0), DARK, nil, table.clone(TRIM))
		for side = -1, 1, 2 do
			Parts.rod(m, Vector3.new(side * 1.9, deck - 0.1, s.L / 2 - 1.3), Vector3.new(side * 1.9, deck + 0.8, s.L / 2 - 0.9), 0.2, DARK, nil, TRIM)
		end
	end
	for i, z in ipairs(s.WZ) do
		for side = -1, 1, 2 do
			wheel(m, side * (s.W / 2 - 0.5), z, s.R, s.Chrome, simple, i * 2 + (side > 0 and 1 or 0))
		end
	end
	m:SetAttribute("WheelR", s.R)
	if not simple then
		details(m, s, classId, color)
	end
	m:SetAttribute("Dirty", not simple and spots > 0)
	-- всё, что покрашено в цвет кузова, пачкается и блестит вместе с ним
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d.Color == color and d.Material == M.SmoothPlastic then
			d:SetAttribute("Paint", true)
		end
	end
	-- место водителя: дверь слева спереди салона
	m:SetAttribute("DoorX", -(s.W / 2 + 1.6))
	m:SetAttribute("DoorZ", s.cabin.z - 1)
	root.CFrame = CFrame.new()
	m.PrimaryPart = root
	return m
end

return CarModels
