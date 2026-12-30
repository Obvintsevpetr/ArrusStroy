-- Машины клиентов: пять классов. Опора "Root" на земле в центре, перед смотрит в -Z.
-- Грязь по клеткам (CarModels.cells) рисует клиент — модуль Grime.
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
-- cf — центр клетки относительно опоры машины, LookVector смотрит наружу от кузова.
-- w — сколько тут грязи (0..1): низ и колёсные арки грязнее, стёкла чище.
export type Cell = { cf: CFrame, d: number, w: number, glass: boolean }
local cellCache: { [string]: { Cell } } = {}

function CarModels.cells(classId: string): { Cell }
	if cellCache[classId] then
		return cellCache[classId]
	end
	local s = SPECS[classId] or SPECS.sedan
	local out: { Cell } = {}
	local rng = Random.new(#classId * 101 + math.floor(s.L * 10))
	local top, hw, hl = s.Y0 + s.H, s.W / 2, s.L / 2
	local cw = s.CW or (s.W - 0.6)
	local z0, z1 = s.CZ - s.CL / 2, s.CZ + s.CL / 2
	local slope0 = classId == "sport" and 1.3 or 0.85
	local slope1 = hl - z1 > 2.6 and 0.8 or 0
	local STEP = 1.45
	-- прямоугольник клеток: центр, оси вдоль поверхности, размеры
	local function patch(center: Vector3, u: Vector3, v: Vector3, lu: number, lv: number, weight: (Vector3) -> number, glass: boolean?)
		if lu <= 0.2 or lv <= 0.2 then
			return
		end
		local nu, nv = math.max(1, math.floor(lu / STEP + 0.5)), math.max(1, math.floor(lv / STEP + 0.5))
		local n = u:Cross(v).Unit
		for i = 0, nu - 1 do
			for k = 0, nv - 1 do
				local p = center + u * ((i + 0.5) / nu - 0.5) * lu + v * ((k + 0.5) / nv - 0.5) * lv
				p += u * rng:NextNumber(-0.15, 0.15) + v * rng:NextNumber(-0.12, 0.12)
				local up = math.abs(n.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis
				table.insert(out, {
					cf = CFrame.lookAt(p, p + n, up),
					d = rng:NextNumber(2.3, 2.9),
					w = math.clamp(weight(p) + rng:NextNumber(-0.12, 0.12), 0.25, 1),
					glass = glass == true,
				})
			end
		end
	end
	local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
	local function low(p: Vector3): number
		return 1 - 0.45 * math.clamp((p.Y - s.Y0) / s.H, 0, 1)
	end
	local function flat(): number
		return 0.6
	end
	local function pane(): number
		return 0.45
	end
	for side = -1, 1, 2 do
		-- борт, боковые стёкла, колёса
		local u = Z * -side
		patch(Vector3.new(side * (hw + 0.07), s.Y0 + s.H * 0.52, 0), u, Y, s.L - 1, s.H - 0.5, low)
		patch(Vector3.new(side * (cw / 2 + 0.12), top + s.CH / 2, s.CZ), u, Y, s.CL - 0.6, s.CH - 0.7, pane, true)
		for _, z in ipairs(s.WZ) do
			table.insert(out, { cf = CFrame.lookAt(Vector3.new(side * (hw + 0.36), s.R, z), Vector3.new(side * 50, s.R, z)), d = s.R * 2, w = 0.9, glass = false })
		end
	end
	local hoodL = hl + z0 - slope0
	patch(Vector3.new(0, top + 0.05, -hl + hoodL / 2), Z, X, hoodL - 0.7, s.W - 1.1, flat)
	local trunkL = hl - z1 - slope1
	patch(Vector3.new(0, top + 0.05, hl - trunkL / 2), Z, X, trunkL - 0.7, s.W - 1.1, flat)
	patch(Vector3.new(0, top + s.CH + 0.21, s.CZ), Z, X, s.CL - 0.7, cw - 0.7, flat)
	patch(Vector3.new(0, s.Y0 + s.H * 0.55, -hl - 0.13), X * -1, Y, s.W - 1.2, s.H - 0.6, low)
	patch(Vector3.new(0, s.Y0 + s.H * 0.55, hl + 0.13), X, Y, s.W - 1.2, s.H - 0.6, low)
	-- лобовое и заднее стёкла по наклону
	local v0 = Vector3.new(0, s.CH, slope0).Unit
	patch(Vector3.new(0, top + s.CH / 2, z0 - slope0 / 2) + X:Cross(v0) * -0.08, X * -1, v0, cw - 1, s.CH - 0.5, pane, true)
	local v1 = Vector3.new(0, s.CH, -slope1).Unit
	patch(Vector3.new(0, top + s.CH / 2, z1 + slope1 / 2) + X:Cross(v1) * 0.08, X, v1, cw - 1, s.CH - 0.5, pane, true)
	-- клетки борта, спрятанные за колесом, не нужны: их не отмыть
	local clean: { Cell } = {}
	for _, c in ipairs(out) do
		local pos = c.cf.Position
		local hidden = false
		if math.abs(c.cf.LookVector.X) > 0.9 and math.abs(pos.X) < hw + 0.2 and pos.Y < top then
			for _, z in ipairs(s.WZ) do
				if (Vector2.new(pos.Z, pos.Y) - Vector2.new(z, s.R)).Magnitude < s.R + 0.25 then
					hidden = true
				end
			end
		end
		if not hidden then
			table.insert(clean, c)
		end
	end
	cellCache[classId] = clean
	return clean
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
	-- гнутые стойки стёкол, рамки окон, крылья над колёсами, повторители, бачок
	for side = -1, 1, 2 do
		local x = side * (cw / 2 - 0.02)
		Parts.rod(m, Vector3.new(x, top, z0 - slope[1]), Vector3.new(x, top + s.CH - 0.1, z0), 0.26, color, nil, TRIM)
		if slope[2] > 0 then
			Parts.rod(m, Vector3.new(x, top, z1 + slope[2]), Vector3.new(x, top + s.CH - 0.1, z1), 0.26, color, nil, TRIM)
		end
		Parts.rod(m, Vector3.new(side * (cw / 2 + 0.05), top + s.CH - 0.3, z0 + 0.3), Vector3.new(side * (cw / 2 + 0.05), top + s.CH - 0.3, z1 - 0.3), 0.1, DARK, nil, TRIM)
		for _, z in ipairs(s.WZ) do
			local ar = math.min(s.R * 1.34, top - 0.2 - s.R)
			for i = 0, 8 do
				local a = i * math.pi / 8
				trim(m, Vector3.new(0.2, 0.24, ar * 0.44), CFrame.new(side * (hw + 0.02), s.R + 0.05 + math.sin(a) * ar, z + math.cos(a) * ar) * CFrame.Angles(-(a + math.pi / 2), 0, 0), color)
			end
		end
		Parts.egg(m, Vector3.new(0.1, 0.16, 0.4), CFrame.new(side * (hw + 0.02), s.Y0 + s.H * 0.72, s.WZ[1] + s.R * 1.7), Color3.fromRGB(255, 160, 40), nil, table.clone(TRIM))
		-- поворотники и отражатели
		Parts.egg(m, Vector3.new(0.34, 0.24, 0.16), CFrame.new(side * (hw - 0.45), s.Y0 + s.H * 0.42, -hl - 0.02), Color3.fromRGB(255, 160, 40), nil, table.clone(TRIM))
		Parts.egg(m, Vector3.new(0.5, 0.14, 0.12), CFrame.new(side * (hw - 0.9), s.Y0 + 0.4, hl + 0.42), Color3.fromRGB(230, 30, 40), nil, table.clone(TRIM))
		-- шов капота и форсунки омывателя
		trim(m, Vector3.new(0.04, 0.02, hl + z0 - slope[1] - 0.9), CFrame.new(side * (hw - 0.75), top + 0.005, (-hl + z0 - slope[1]) / 2), DARK)
		trim(m, Vector3.new(0.16, 0.06, 0.1), CFrame.new(side * 0.7, top + 0.03, z0 - slope[1] - 0.25), DARK)
	end
	cylX(m, 0.05, 0.5, CFrame.new(hw + 0.02, s.Y0 + s.H * 0.72, z1 + 0.6), DARK, nil, table.clone(TRIM))
	cylX(m, 0.06, 0.44, CFrame.new(hw + 0.02, s.Y0 + s.H * 0.72, z1 + 0.6), color, nil, table.clone(TRIM))
	-- панель приборов, экран, зеркало заднего вида, подголовок с ремнём
	trim(m, Vector3.new(cw - 0.8, 0.35, 0.7), CFrame.new(0, top + 0.18, z0 + 0.3), DARK)
	trim(m, Vector3.new(0.7, 0.35, 0.05), CFrame.new(0, top + 0.5, z0 + 0.62), Color3.fromRGB(80, 200, 255), M.Neon)
	Parts.egg(m, Vector3.new(0.7, 0.22, 0.12), CFrame.new(0, top + s.CH - 0.45, z0 + 0.35), DARK, nil, table.clone(TRIM))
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
	for i, z in ipairs(s.WZ) do
		for side = -1, 1, 2 do
			wheel(m, side * (s.W / 2 - 0.3), z, s.R, s.Chrome, simple, i * 2 + (side > 0 and 1 or 0))
		end
	end
	m:SetAttribute("WheelR", s.R)
	-- номер
	Parts.text(P(m, Vector3.new(1.8, 0.5, 0.06), CFrame.new(0, s.Y0 + 0.4, s.L / 2 + 0.42), Color3.new(1, 1, 1)), Enum.NormalId.Back, string.format("%03d CW", math.random(100, 999)), DARK)
	if not simple then
		details(m, s, classId, color, slope)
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
	m:SetAttribute("DoorZ", s.CZ - s.CL / 2 + 1.2)
	root.CFrame = CFrame.new()
	m.PrimaryPart = root
	return m
end

return CarModels
