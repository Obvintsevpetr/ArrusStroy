-- Машины клиентов: пять классов. Опора "Root" на земле в центре, перед смотрит в -Z.
-- На кузове — пятна грязи "Dirt" (атрибут I — номер пятна), их отмывает игрок.
local Parts = require(script.Parent.Parts)
local P, cylX, cylY, cylZ, rbox = Parts.P, Parts.cylX, Parts.cylY, Parts.cylZ, Parts.rbox

local CarModels = {}

local M = Enum.Material
local GLASS = Color3.fromRGB(40, 60, 90)
local TIRE = Color3.fromRGB(28, 28, 32)
local RIM = Color3.fromRGB(200, 205, 215)
local DARK = Color3.fromRGB(35, 36, 42)
CarModels.DIRT = Color3.fromRGB(112, 84, 52)

type Spec = {
	L: number, W: number, Y0: number, H: number,
	CL: number, CZ: number, CH: number, CW: number?,
	R: number, WZ: { number }, Spoiler: boolean?, Chrome: boolean?,
}

local SPECS: { [string]: Spec } = {
	hatch = { L = 11, W = 5.8, Y0 = 1.0, H = 2.2, CL = 5.6, CZ = 1.0, CH = 2.1, R = 1.1, WZ = { -3.6, 3.6 } },
	sedan = { L = 14, W = 6, Y0 = 1.0, H = 2.0, CL = 6.6, CZ = 0.6, CH = 1.95, R = 1.15, WZ = { -4.6, 4.6 } },
	suv = { L = 14.6, W = 6.6, Y0 = 1.5, H = 2.8, CL = 8.4, CZ = 1.4, CH = 2.5, R = 1.55, WZ = { -4.8, 4.8 } },
	sport = { L = 14, W = 6.4, Y0 = 0.7, H = 1.6, CL = 5.2, CZ = 1.4, CH = 1.5, R = 1.15, WZ = { -4.7, 4.7 }, Spoiler = true },
	limo = { L = 24, W = 6.4, Y0 = 1.0, H = 2.0, CL = 15.5, CZ = 0.8, CH = 1.9, R = 1.15, WZ = { -8.6, 8.6 }, Chrome = true },
}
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

local function wheel(m: Model, x: number, z: number, r: number, chrome: boolean?)
	local side = x > 0 and 1 or -1
	cylX(m, 1.1, r * 2, CFrame.new(x, r, z), TIRE, M.Rubber, { Name = "Wheel" })
	cylX(m, 0.2, r * 1.3, CFrame.new(x + side * 0.5, r, z), chrome and Color3.fromRGB(235, 235, 240) or RIM, M.Metal, { Name = "Rim" })
	for k = 0, 4 do
		P(m, Vector3.new(0.08, r * 1.2, 0.18), CFrame.new(x + side * 0.58, r, z) * CFrame.Angles(k / 5 * math.pi, 0, 0), DARK, M.Metal)
	end
end

-- Список мест пятен на кузове: { cframe, size }
local UP = CFrame.Angles(0, 0, math.rad(90)) -- ось цилиндра X → вверх

local function spotPlaces(s: Spec, n: number): { { CFrame | number } }
	local out = {}
	local top = s.Y0 + s.H
	local hw = s.W / 2
	-- по бокам (дверь, крыло, порог)
	local sideN = math.max(2, math.floor(n * 0.5 / 2))
	for side = -1, 1, 2 do
		for k = 1, sideN do
			local z = -s.L / 2 + s.L * (k - 0.5) / sideN
			local y = s.Y0 + s.H * (0.35 + 0.3 * ((k + (side > 0 and 1 or 0)) % 2))
			table.insert(out, { CFrame.new(side * (hw + 0.03), y, z), 1.6 + (k % 2) * 0.5 })
		end
	end
	-- капот и багажник
	local hoodZ = -s.L / 2 + (s.L / 2 + s.CZ - s.CL / 2) / 2
	table.insert(out, { CFrame.new(-hw * 0.35, top + 0.03, hoodZ) * UP, 2.0 })
	table.insert(out, { CFrame.new(hw * 0.4, top + 0.03, hoodZ + 0.6) * UP, 1.6 })
	local trunkZ = s.L / 2 - (s.L / 2 - s.CZ - s.CL / 2) / 2
	table.insert(out, { CFrame.new(0.3, top + 0.03, trunkZ) * UP, 1.7 })
	-- крыша
	local roofY = top + s.CH + 0.18
	table.insert(out, { CFrame.new(-hw * 0.3, roofY, s.CZ - s.CL * 0.2) * UP, 1.8 })
	table.insert(out, { CFrame.new(hw * 0.3, roofY, s.CZ + s.CL * 0.25) * UP, 1.6 })
	-- спереди и сзади
	table.insert(out, { CFrame.new(-hw * 0.45, s.Y0 + s.H * 0.4, -s.L / 2 - 0.03) * CFrame.Angles(0, math.rad(90), 0), 1.3 })
	table.insert(out, { CFrame.new(hw * 0.45, s.Y0 + s.H * 0.45, s.L / 2 + 0.03) * CFrame.Angles(0, math.rad(90), 0), 1.3 })
	-- лишние места сверху по длине (для больших машин)
	local extra = 0
	while #out < n do
		extra += 1
		local z = s.CZ - s.CL / 2 + s.CL * ((extra * 0.37) % 1)
		table.insert(out, { CFrame.new((extra % 2 == 0 and -1 or 1) * hw * 0.25, roofY, z) * UP, 1.5 })
	end
	while #out > n do
		table.remove(out)
	end
	return out
end

-- Мелкая деталь отделки: не мешает лучу мойки, физике и не бросает тень
local TRIM = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local function trim(m: Model, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, name: string?): Part
	local p = P(m, size, cf, color, mat, TRIM)
	if name then
		p.Name = name
	end
	return p
end

-- Мелкая отделка: фары, решётка, зеркала, ручки, салон, особенности класса
local function details(m: Model, s: Spec, classId: string, color: Color3, slope: { number })
	local top, hw, hl = s.Y0 + s.H, s.W / 2, s.L / 2
	local cw = s.CW or (s.W - 0.6)
	local z0, z1 = s.CZ - s.CL / 2, s.CZ + s.CL / 2
	local chrome = Color3.fromRGB(225, 228, 235)
	-- днище, чтобы кузов не «висел» над колёсами
	trim(m, Vector3.new(s.W - 1.4, 0.5, s.L - 1), CFrame.new(0, s.Y0 - 0.2, 0), DARK)
	-- перед: оправы фар, решётка с рёбрами, значок, противотуманки, номер
	local grilleY = s.Y0 + s.H * 0.55
	for k = -1, 1 do
		trim(m, Vector3.new(s.W * 0.43, 0.07, 0.06), CFrame.new(0, grilleY + k * 0.18, -hl - 0.09), chrome, M.Metal)
	end
	cylZ(m, 0.08, 0.36, CFrame.new(0, grilleY + 0.42, -hl - 0.06), chrome, M.Metal, table.clone(TRIM))
	trim(m, Vector3.new(1.5, 0.36, 0.06), CFrame.new(0, s.Y0 + 0.35, -hl - 0.43), Color3.fromRGB(245, 246, 248))
	trim(m, Vector3.new(s.W * 0.8, 0.14, 0.7), CFrame.new(0, s.Y0 - 0.08, -hl - 0.15), DARK)
	for side = -1, 1, 2 do
		-- круглые оправы фар с хромом
		cylZ(m, 0.12, 0.78, CFrame.new(side * (hw - 0.95), s.Y0 + s.H * 0.66, -hl - 0.03), chrome, M.Metal, table.clone(TRIM))
		for i = -1, 1, 2 do
			cylZ(m, 0.12, 0.62, CFrame.new(side * (hw - 0.95) + i * 0.22, s.Y0 + s.H * 0.66, hl + 0.03), DARK, nil, table.clone(TRIM))
		end
		cylZ(m, 0.08, 0.34, CFrame.new(side * (hw - 0.75), s.Y0 + 0.35, -hl - 0.42), Color3.fromRGB(255, 244, 200), M.SmoothPlastic, table.clone(TRIM))
		-- арки колёс и порог
		for _, z in ipairs(s.WZ) do
			cylX(m, 0.14, s.R * 2.5, CFrame.new(side * (hw - 0.05), s.R + 0.05, z), DARK, M.SmoothPlastic, table.clone(TRIM))
		end
		trim(m, Vector3.new(0.16, 0.3, s.WZ[2] - s.WZ[1] - s.R * 2.4), CFrame.new(side * (hw - 0.02), s.Y0 + 0.12, 0), DARK)
		-- стекло зеркала
		trim(m, Vector3.new(0.38, 0.24, 0.05), CFrame.new(side * (hw + 0.27), top + 0.5, z0 + 0.87), Color3.fromRGB(190, 215, 235), M.Glass)
		-- средняя стойка и линия крыши
		local pillars = classId == "limo" and { -0.28, -0.06, 0.16, 0.34 } or { 0.02 }
		for _, f in ipairs(pillars) do
			trim(m, Vector3.new(0.1, s.CH, 0.28), CFrame.new(side * (cw / 2 + 0.02), top + s.CH / 2, s.CZ + s.CL * f), DARK)
		end
		trim(m, Vector3.new(0.1, 0.1, s.CL), CFrame.new(side * (cw / 2 + 0.03), top + 0.05, s.CZ), chrome, M.Metal)
		-- вторая дверь: шов и ручка
		if classId ~= "sport" then
			local dz = s.CZ + s.CL * 0.42
			trim(m, Vector3.new(0.06, s.H * 0.8, 0.06), CFrame.new(side * (hw + 0.01), s.Y0 + s.H * 0.5, dz), DARK)
			trim(m, Vector3.new(0.06, 0.12, 0.6), CFrame.new(side * (hw + 0.02), s.Y0 + s.H * 0.68, dz - 0.7), RIM, M.Metal)
		end
		-- дворники по наклону лобового стекла
		local lean = math.atan(slope[1] / s.CH)
		trim(m, Vector3.new(0.08, s.CH * 0.55, 0.06), CFrame.new(side * cw * 0.2, top + s.CH * 0.33, z0 - slope[1] * 0.67 - 0.06) * CFrame.Angles(lean, 0, 0) * CFrame.Angles(0, 0, math.rad(38)), DARK)
	end
	-- салон: сиденья, руль, панель
	local seat = classId == "sport" and Color3.fromRGB(170, 40, 45) or classId == "limo" and Color3.fromRGB(225, 205, 175) or Color3.fromRGB(95, 90, 90)
	for side = -1, 1, 2 do
		Parts.egg(m, Vector3.new(1.6, 1.4, 0.6), CFrame.new(side * cw * 0.23, top + 0.5, z0 + 2.3), seat, M.Fabric, table.clone(TRIM))
		Parts.egg(m, Vector3.new(0.9, 0.5, 0.35), CFrame.new(side * cw * 0.23, top + 1.25, z0 + 2.35), seat, M.Fabric, table.clone(TRIM))
	end
	if classId ~= "sport" then
		trim(m, Vector3.new(cw - 0.9, 1.1, 0.4), CFrame.new(0, top + 0.5, z1 - 0.6), seat, M.Fabric)
	end
	cylZ(m, 0.1, 0.95, CFrame.new(-cw * 0.23, top + 0.45, z0 + 1) * CFrame.Angles(math.rad(-20), 0, 0), DARK, M.SmoothPlastic, table.clone(TRIM))
	-- зад: выхлоп, хром на багажнике
	for side = -1, classId == "hatch" and -1 or 1, 2 do
		cylZ(m, 0.5, 0.32, CFrame.new(side * s.W * 0.28, s.Y0 - 0.02, hl + 0.3), chrome, M.Metal, table.clone(TRIM))
	end
	trim(m, Vector3.new(s.W * 0.4, 0.08, 0.06), CFrame.new(0, s.Y0 + s.H * 0.8, hl + 0.03), chrome, M.Metal)
	-- особенности класса
	if classId == "suv" then
		for side = -1, 1, 2 do
			cylZ(m, s.CL - 1.2, 0.18, CFrame.new(side * (cw / 2 - 0.3), top + s.CH + 0.38, s.CZ), chrome, M.Metal, table.clone(TRIM))
		end
		cylZ(m, 0.5, 2, CFrame.new(0, top + 0.1, hl + 0.35), TIRE, M.Rubber, table.clone(TRIM))
		cylZ(m, 0.1, 1.2, CFrame.new(0, top + 0.1, hl + 0.62), RIM, M.Metal, table.clone(TRIM))
	elseif classId == "sport" then
		-- гоночные полосы на капоте и крыше (ниже слоя грязи)
		local stripe = color.R + color.G + color.B > 2.2 and Color3.fromRGB(30, 30, 35) or Color3.fromRGB(245, 245, 248)
		local hoodL = hl + z0 - slope[1]
		for side = -1, 1, 2 do
			trim(m, Vector3.new(0.55, 0.02, hoodL - 1.1), CFrame.new(side * 0.5, top + 0.01, -hl + 1.1 + (hoodL - 1.1) / 2), stripe)
			trim(m, Vector3.new(0.55, 0.02, s.CL - 0.4), CFrame.new(side * 0.5, top + s.CH + 0.175, s.CZ), stripe)
			trim(m, Vector3.new(0.08, 0.5, 1.1), CFrame.new(side * (hw + 0.01), s.Y0 + s.H * 0.6, z1 + 0.5), DARK)
		end
	else
		cylY(m, 1, 0.08, CFrame.new(cw * 0.3, top + s.CH + 0.6, z1 - 0.6), DARK, M.Metal, table.clone(TRIM))
	end
end

-- simple = true — упрощённая машина для декораций города (меньше деталей)
function CarModels.build(classId: string, color: Color3, spots: number, simple: boolean?): Model
	local s = SPECS[classId] or SPECS.sedan
	local m = Instance.new("Model")
	m.Name = "Car"
	local root = Parts.root(m, "Root", Vector3.new(s.W, 1, s.L))
	local top = s.Y0 + s.H
	-- кузов со скруглёнными рёбрами (у фоновых машин скруглены только углы)
	local edges = simple and "vert" or nil
	local function paint(parts: { BasePart })
		for _, d in ipairs(parts) do
			d:SetAttribute("Paint", true)
		end
	end
	local _, bodyParts = rbox(m, Vector3.new(s.W, s.H, s.L), CFrame.new(0, s.Y0 + s.H / 2, 0), color, M.SmoothPlastic, 0.5, { Name = "Body", Reflectance = 0.05 }, edges)
	paint(bodyParts)
	-- бамперы
	rbox(m, Vector3.new(s.W + 0.2, 0.75, 0.9), CFrame.new(0, s.Y0 + 0.35, -s.L / 2 + 0.05), DARK, M.SmoothPlastic, 0.36, nil, edges)
	rbox(m, Vector3.new(s.W + 0.2, 0.75, 0.9), CFrame.new(0, s.Y0 + 0.35, s.L / 2 - 0.05), DARK, M.SmoothPlastic, 0.36, nil, edges)
	-- решётка и фары
	P(m, Vector3.new(s.W * 0.45, 0.6, 0.1), CFrame.new(0, s.Y0 + s.H * 0.55, -s.L / 2 - 0.02), DARK, M.Metal)
	for side = -1, 1, 2 do
		local lx, ly = side * (s.W / 2 - 0.95), s.Y0 + s.H * 0.66
		cylZ(m, 0.14, 0.62, CFrame.new(lx, ly, -s.L / 2 - 0.05), Color3.fromRGB(255, 252, 230), M.Neon, { Name = "Headlight" })
		cylZ(m, 0.14, 0.5, CFrame.new(lx - 0.22 * side, ly, s.L / 2 + 0.05), Color3.fromRGB(230, 30, 40), M.Neon, { Name = "Taillight" })
		cylZ(m, 0.14, 0.5, CFrame.new(lx + 0.22 * side, ly, s.L / 2 + 0.05), Color3.fromRGB(230, 30, 40), M.Neon, { Name = "Taillight" })
		-- зеркала
		Parts.egg(m, Vector3.new(0.62, 0.46, 0.5), CFrame.new(side * (s.W / 2 + 0.2), top + 0.5, s.CZ - s.CL / 2 + 0.6), color, M.SmoothPlastic)
	end
	-- салон: стекло и крыша
	local cw = s.CW or (s.W - 0.6)
	P(m, Vector3.new(cw, s.CH, s.CL), CFrame.new(0, top + s.CH / 2, s.CZ), GLASS, M.Glass, { Name = "Glass", Transparency = 0.35, Reflectance = 0.15 })
	-- наклонные лобовое и заднее стёкла (сзади — если есть багажник)
	local slope = { classId == "sport" and 1.3 or 0.85, 0 }
	slope[2] = s.L / 2 - s.CZ - s.CL / 2 > 2.6 and 0.8 or 0
	local inset = Vector3.new(cw, s.CH, 0)
	Parts.wedge(m, inset + Vector3.new(0, 0, slope[1]), CFrame.new(0, top + s.CH / 2, s.CZ - s.CL / 2 - slope[1] / 2), GLASS, M.Glass, { Name = "Glass", Transparency = 0.35, Reflectance = 0.15 })
	if slope[2] > 0 then
		Parts.wedge(m, inset + Vector3.new(0, 0, slope[2]), CFrame.new(0, top + s.CH / 2, s.CZ + s.CL / 2 + slope[2] / 2) * CFrame.Angles(0, math.pi, 0), GLASS, M.Glass, { Name = "Glass", Transparency = 0.35, Reflectance = 0.15 })
	end
	local _, roofParts = rbox(m, Vector3.new(cw + 0.14, 0.46, s.CL - 0.1), CFrame.new(0, top + s.CH - 0.06, s.CZ), color, M.SmoothPlastic, simple and 0.45 or 0.22, { Name = "Roof" }, edges)
	paint(roofParts)
	-- стойки
	for side = -1, 1, 2 do
		for _, z in ipairs({ s.CZ - s.CL / 2 + 0.15, s.CZ + s.CL / 2 - 0.15 }) do
			P(m, Vector3.new(0.22, s.CH, 0.3), CFrame.new(side * (cw / 2 + 0.02), top + s.CH / 2, z), color, M.SmoothPlastic)
		end
		-- линия дверей
		P(m, Vector3.new(0.06, s.H * 0.8, 0.06), CFrame.new(side * (s.W / 2 + 0.01), s.Y0 + s.H * 0.5, s.CZ), DARK, M.SmoothPlastic)
		P(m, Vector3.new(0.06, 0.12, 0.6), CFrame.new(side * (s.W / 2 + 0.02), s.Y0 + s.H * 0.68, s.CZ - 1), RIM, M.Metal)
	end
	if s.Chrome then
		for side = -1, 1, 2 do
			P(m, Vector3.new(0.08, 0.15, s.L * 0.9), CFrame.new(side * (s.W / 2 + 0.03), s.Y0 + s.H * 0.3, 0), Color3.fromRGB(235, 235, 240), M.Metal)
		end
	end
	if s.Spoiler then
		rbox(m, Vector3.new(s.W - 0.6, 0.18, 1.1), CFrame.new(0, top + 0.95, s.L / 2 - 0.6), DARK, M.SmoothPlastic, 0.4, nil, "vert")
		for side = -1, 1, 2 do
			P(m, Vector3.new(0.2, 0.9, 0.3), CFrame.new(side * (s.W / 2 - 0.8), top + 0.45, s.L / 2 - 0.6), DARK, M.SmoothPlastic)
		end
	end
	-- колёса
	for _, z in ipairs(s.WZ) do
		for side = -1, 1, 2 do
			wheel(m, side * (s.W / 2 - 0.3), z, s.R, s.Chrome)
		end
	end
	-- номер
	Parts.text(P(m, Vector3.new(1.8, 0.5, 0.06), CFrame.new(0, s.Y0 + 0.4, s.L / 2 + 0.42), Color3.new(1, 1, 1)), Enum.NormalId.Back, string.format("%03d CW", math.random(100, 999)), DARK)
	if not simple then
		details(m, s, classId, color, slope)
	end
	-- пятна грязи
	for i, sp in ipairs(spotPlaces(s, spots)) do
		local cf, d = sp[1] :: CFrame, sp[2] :: number
		local p = Instance.new("Part")
		p.Name = "Dirt"
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.08, d, d * (0.75 + (i % 3) * 0.12))
		p.CFrame = cf
		p.Color = CarModels.DIRT
		p.Material = M.Sand
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p:SetAttribute("I", i)
		p.Parent = m
	end
	-- место водителя: дверь слева спереди салона
	m:SetAttribute("DoorX", -(s.W / 2 + 1.6))
	m:SetAttribute("DoorZ", s.CZ - s.CL / 2 + 1.2)
	root.CFrame = CFrame.new()
	m.PrimaryPart = root
	return m
end

return CarModels
