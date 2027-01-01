-- Гладкие кузова машин. Форма задана формулой (скруглённый «кирпич» — суперэллипсоид),
-- по ней заранее вырезаны цельные детали: кузов, юбка, стёкла и каркас крыши (папка CarBodies).
-- По той же формуле считаются места фар, ручек, швов и клетки грязи.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GeometryService = game:GetService("GeometryService")

local CarBody = {}

-- a — полуширина; bu/bd — высота вверх и вниз от центра; cf/cb — длина вперёд (-Z) и назад;
-- p/qu/qd/rf/rb — насколько форма «полная» (2 — эллипс, больше — ближе к брусу)
export type Solid = {
	y: number, z: number, a: number, bu: number, bd: number, cf: number, cb: number,
	p: number, qu: number, qd: number, rf: number, rb: number,
}
export type Spec = {
	L: number, W: number, R: number, WZ: { number }, belt: number, top: number, pillar: { number },
	body: Solid, cabin: Solid, Spoiler: boolean?, Chrome: boolean?,
}

local function spec(L: number, W: number, R: number, wz: { number }, y0: number, belt: number, top: number, cabin: { number }, pillar: { number }, round: { number }): Spec
	local yc = y0 + (belt - y0) * 0.45
	return {
		L = L, W = W, R = R, WZ = wz, belt = belt, top = top, pillar = pillar,
		body = { y = yc, z = 0, a = W / 2, bu = belt - yc + 0.16, bd = yc - y0, cf = L / 2, cb = L / 2, p = round[1], qu = round[2], qd = 5, rf = round[3], rb = round[4] },
		cabin = { y = belt - 0.55, z = cabin[1], a = W / 2 - 0.42, bu = top - belt + 0.55, bd = 0.5, cf = cabin[2], cb = cabin[3], p = 3.4, qu = round[5], qd = 6, rf = round[6], rb = round[7] },
	}
end

local SPECS: { [string]: Spec } = {
	hatch = spec(13, 6, 1.2, { -4.1, 4 }, 0.95, 3.35, 5.7, { 1, 4.5, 4.9 }, { 1.2 }, { 3.8, 3, 3.8, 4.6, 2.9, 2.3, 3.6 }),
	sedan = spec(16.6, 6.2, 1.28, { -5.2, 5.1 }, 0.9, 3.25, 5.4, { 0.7, 4.8, 5.2 }, { 0.9 }, { 4, 3, 4, 4.2, 2.8, 2.3, 2.4 }),
	suv = spec(16.4, 6.9, 1.6, { -5.1, 5.1 }, 1.3, 4.4, 7.2, { 1.4, 4.9, 6.2 }, { -0.1, 3.9 }, { 4.4, 3.4, 4.2, 5, 3.6, 2.9, 4.8 }),
	sport = spec(16.4, 6.8, 1.32, { -5.1, 5 }, 0.65, 2.95, 4.7, { 1.1, 4.8, 5.6 }, {}, { 3.8, 2.7, 3.4, 4, 2.5, 2.1, 2.1 }),
	limo = spec(25, 6.5, 1.28, { -9, 9 }, 0.9, 3.3, 5.4, { 1, 9.2, 9.6 }, { -4.4, 0.2, 5 }, { 4, 3, 5, 5, 2.9, 4, 4 }),
}
SPECS.sport.Spoiler = true
SPECS.limo.Chrome = true
CarBody.SPECS = SPECS

-- ---------------- формула ----------------
local function spow(v: number, e: number): number
	return math.sign(v) * math.abs(v) ^ e
end

-- значение формулы в точке: меньше 1 — внутри, 1 — на поверхности
function CarBody.value(s: Solid, v: Vector3): number
	local y, z = v.Y - s.y, v.Z - s.z
	return math.abs(v.X / s.a) ^ s.p
		+ math.abs(y / (y >= 0 and s.bu or s.bd)) ^ (y >= 0 and s.qu or s.qd)
		+ math.abs(z / (z < 0 and s.cf or s.cb)) ^ (z < 0 and s.rf or s.rb)
end

function CarBody.normal(s: Solid, v: Vector3): Vector3
	local y, z = v.Y - s.y, v.Z - s.z
	local b, q = y >= 0 and s.bu or s.bd, y >= 0 and s.qu or s.qd
	local c, r = z < 0 and s.cf or s.cb, z < 0 and s.rf or s.rb
	return Vector3.new(s.p / s.a * spow(v.X / s.a, s.p - 1), q / b * spow(y / b, q - 1), r / c * spow(z / c, r - 1)).Unit
end

-- точка поверхности: сбоку (side = ±1) на высоте y и длине z; nil — там кузова уже нет
function CarBody.side(s: Solid, side: number, y: number, z: number): Vector3?
	local k = 1 - CarBody.value(s, Vector3.new(0, y, z))
	return k > 0 and Vector3.new(side * s.a * k ^ (1 / s.p), y, z) or nil
end

function CarBody.topAt(s: Solid, x: number, z: number): Vector3?
	local k = 1 - CarBody.value(s, Vector3.new(x, s.y, z))
	return k > 0 and Vector3.new(x, s.y + s.bu * k ^ (1 / s.qu), z) or nil
end

-- спереди (dir = -1) или сзади (dir = 1)
function CarBody.endAt(s: Solid, dir: number, x: number, y: number): Vector3?
	local k = 1 - CarBody.value(s, Vector3.new(x, y, s.z))
	if k <= 0 then
		return nil
	end
	return Vector3.new(x, y, s.z + (dir < 0 and -s.cf * k ^ (1 / s.rf) or s.cb * k ^ (1 / s.rb)))
end

-- кадр на поверхности: Z наружу смотрит LookVector
function CarBody.frame(s: Solid, v: Vector3, out: number?): CFrame
	local n = CarBody.normal(s, v)
	local p = v + n * (out or 0)
	return CFrame.lookAt(p, p + n, math.abs(n.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis)
end

-- ---------------- клетки грязи ----------------
export type Cell = { cf: CFrame, d: number, w: number, glass: boolean }
local STEP = 1.25

function CarBody.cells(s: Spec): { Cell }
	local rng = Random.new(math.floor(s.L * 101 + s.W * 10))
	local cand: { { any } } = {}
	local function collect(solid: Solid, cabin: boolean)
		for _, v in ipairs({ 0, 0.16, 0.32, 0.48, 0.62, 0.74, 0.84, 0.92, 0.97, 1 }) do
			for sign = -1, 1, 2 do
				if (sign > 0 or not cabin) and not (v == 0 and sign < 0) then
					local b, q = sign > 0 and solid.bu or solid.bd, sign > 0 and solid.qu or solid.qd
					local y = solid.y + sign * b * v
					local k = math.max(0, 1 - v ^ q)
					for i = 0, 71 do
						local t = (i + 0.5) / 72 * math.pi * 2
						local u, w = math.cos(t) ^ 2, math.sin(t) ^ 2
						local front = math.sin(t) < 0
						for _, f in ipairs(v > 0.9 and { 1, 0.7, 0.4, 0.1 } or { 1 }) do
							local x = math.sign(math.cos(t)) * solid.a * (k * u) ^ (1 / solid.p) * f
							local z = solid.z + (front and -solid.cf * (k * w) ^ (1 / solid.rf) or solid.cb * (k * w) ^ (1 / solid.rb)) * f
							local pt = f == 1 and Vector3.new(x, y, z) or CarBody.topAt(solid, x, z)
							if pt and sign > 0 or f == 1 then
								table.insert(cand, { pt, cabin, rng:NextNumber() })
							end
						end
					end
				end
			end
		end
	end
	collect(s.body, false)
	collect(s.cabin, true)
	table.sort(cand, function(p, q)
		return p[3] < q[3]
	end)
	local out: { Cell } = {}
	for _, c in ipairs(cand) do
		local p = c[1] :: Vector3
		local cabin = c[2] :: boolean
		local solid = cabin and s.cabin or s.body
		local n = CarBody.normal(solid, p)
		local ok = n.Y > -0.35 and p.Y > s.body.y - s.body.bd * 0.8
		if cabin then
			ok = ok and CarBody.value(s.body, p) > 1.03
		else
			ok = ok and CarBody.value(s.cabin, p) > 1.06
		end
		-- под колёсными арками кузова нет
		for _, z in ipairs(s.WZ) do
			if math.abs(n.X) > 0.5 and (Vector2.new(p.Z, p.Y) - Vector2.new(z, s.R)).Magnitude < s.R + 0.55 then
				ok = false
			end
		end
		if ok then
			for _, o in ipairs(out) do
				if (o.cf.Position - p).Magnitude < STEP and o.cf.LookVector:Dot(n) > 0.2 then
					ok = false
					break
				end
			end
		end
		if ok then
			local glass = cabin and n.Y < 0.74
			local w = glass and 0.45 or n.Y > 0.7 and 0.6 or 1 - 0.45 * math.clamp((p.Y - 0.9) / (s.belt - 0.9), 0, 1)
			table.insert(out, {
				cf = CarBody.frame(solid, p, 0.07),
				d = rng:NextNumber(2.3, 2.8),
				w = math.clamp(w + rng:NextNumber(-0.12, 0.12), 0.25, 1),
				glass = glass,
			})
		end
	end
	for _, z in ipairs(s.WZ) do
		for side = -1, 1, 2 do
			local x = side * (s.W / 2 + 0.12)
			table.insert(out, { cf = CFrame.lookAt(Vector3.new(x, s.R, z), Vector3.new(side * 50, s.R, z)), d = s.R * 2, w = 0.9, glass = false })
		end
	end
	return out
end

-- ---------------- вырезание ----------------
local function block(size: Vector3, cf: CFrame, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	return p
end

local OPTS = { CollisionFidelity = Enum.CollisionFidelity.Hull, SplitApart = false }
local EXACT = { CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition, SplitApart = false }

local function cut(a: BasePart, b: { any }, opts: any?): PartOperation
	return GeometryService:SubtractAsync(a, b, opts or OPTS)[1]
end

-- отметки вдоль кривой: шаг ровный и по длине, и по повороту (на изгибах гуще)
local function marks(s: Solid, n: number, at: (number) -> Vector3): { number }
	local N = 600
	local sum, acc = 0, { 0 }
	local p0 = at(0)
	local n0 = CarBody.normal(s, p0)
	for i = 1, N do
		local p = at(i / N)
		local nn = CarBody.normal(s, p)
		sum += (p - p0).Magnitude * 0.05 + math.acos(math.clamp(nn:Dot(n0), -1, 1))
		acc[i + 1] = sum
		p0, n0 = p, nn
	end
	local out = {}
	local k = 1
	for i = 0, n - 1 do
		local want = (i + 0.5) / n * sum
		while acc[k + 1] and acc[k + 1] < want do
			k += 1
		end
		table.insert(out, (k - 0.5) / N)
	end
	return out
end

-- выпуклая форма: от бруса отрезаем всё, что торчит за касательные плоскости.
-- Плоскости идут ровной сеткой: around — граней по кругу, high — поясов вверх, low — вниз
local function carve(s: Solid, around: number, high: number, low: number, arches: { Part }?): PartOperation
	local cuts: { any } = {}
	local function at(v: number, sign: number, t: number): Vector3
		local k = math.max(0, 1 - v ^ (sign > 0 and s.qu or s.qd))
		local c, n = math.cos(t), math.sin(t)
		local z = n < 0 and -s.cf * (k * n * n) ^ (1 / s.rf) or s.cb * (k * n * n) ^ (1 / s.rb)
		return Vector3.new(math.sign(c) * s.a * (k * c * c) ^ (1 / s.p), s.y + sign * v * (sign > 0 and s.bu or s.bd), s.z + z)
	end
	local function plane(v: Vector3)
		local n = CarBody.normal(s, v)
		table.insert(cuts, block(Vector3.new(70, 70, 20), CFrame.lookAt(v + n * 10, v, math.abs(n.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis)))
	end
	plane(Vector3.new(0, s.y + s.bu, s.z))
	local ts = marks(s, around, function(f)
		return at(0.15, 1, (f * 2 + 0.0001) * math.pi)
	end)
	for _, r in ipairs({ { 1, high, 0.995 }, { -1, low, 0.9 } }) do
		if r[2] > 0 then
			local vs = marks(s, r[2], function(f)
				return at(f * r[3], r[1], 0.35)
			end)
			for _, v in ipairs(vs) do
				for _, t in ipairs(ts) do
					plane(at(v * r[3], r[1], t * 2 * math.pi))
				end
			end
		end
	end
	for _, a in ipairs(arches or {}) do
		table.insert(cuts, a)
	end
	local h = s.bu + s.bd
	local base = block(Vector3.new(s.a * 2 + 0.6, h, s.cf + s.cb + 0.6), CFrame.new(0, s.y - s.bd + h / 2, s.z + (s.cb - s.cf) / 2))
	return cut(base, cuts, arches and EXACT or OPTS)
end

-- копия формы, растянутая вокруг своего центра
local function scaled(u: PartOperation, k: Vector3, move: Vector3?): PartOperation
	local c = u:Clone()
	c.Size = u.Size * k
	c.CFrame = u.CFrame + (move or Vector3.zero)
	return c
end

-- Собрать детали класса. Вызывается в Studio при «запекании» (tools/bake.luau),
-- результат лежит в assets/CarBodies.rbxm.
function CarBody.make(id: string, around: number, high: number): Folder
	local s = SPECS[id]
	local f = Instance.new("Folder")
	f.Name = id
	local function keep(u: PartOperation, name: string)
		u.Name = name
		u.Anchored = true
		u.UsePartColor = true
		u.Material = Enum.Material.SmoothPlastic
		u.Parent = f
	end
	local arches = {}
	for _, z in ipairs(s.WZ) do
		table.insert(arches, block(Vector3.new(s.W + 2, s.R * 2.3, s.R * 2.3), CFrame.new(0, s.R, z), Enum.PartType.Cylinder))
	end
	local body = carve(s.body, around, high, 3, arches)
	keep(body, "Body")
	local y0 = s.body.y - s.body.bd
	-- тёмная юбка: бамперы и пороги — нижний пояс кузова, чуть шире его
	local skirt = cut(scaled(body, Vector3.new(1.018, 1, 1.012)), { block(Vector3.new(40, 20, 60), CFrame.new(0, y0 + 0.72 + 10, 0)) }, OPTS)
	keep(skirt, "Skirt")
	local glass = carve(s.cabin, around, high, 0, nil)
	keep(glass, "Glass")
	-- каркас крыши: из чуть большей формы вырезаем окна, остаются стойки и крыша
	local up = Vector3.new(0, -s.cabin.bu * 0.1, 0)
	local sideWin = scaled(glass, Vector3.new(1.5, 0.86, 0.84), up + Vector3.new(0, 0, 0.05))
	local holes: { any } = { scaled(glass, Vector3.new(0.84, 0.86, 1.5), up) }
	if #s.pillar > 0 then
		local posts = {}
		for _, z in ipairs(s.pillar) do
			table.insert(posts, block(Vector3.new(20, 10, 0.34), CFrame.new(0, s.belt + 1, z) * CFrame.Angles(math.rad(-6), 0, 0)))
		end
		table.insert(holes, cut(sideWin, posts))
	else
		table.insert(holes, sideWin)
	end
	keep(cut(scaled(glass, Vector3.new(1.022, 1.03, 1.016)), holes), "Shell")
	return f
end

local KEY = "CarBodies"

-- готовые детали класса (ждёт, пока сервер их вырежет)
function CarBody.parts(id: string): { BasePart }
	local root = ReplicatedStorage:WaitForChild(KEY, 20)
	local f = root and root:WaitForChild(id, 20)
	local out = {}
	for _, p in ipairs(f and f:GetChildren() or {}) do
		table.insert(out, p:Clone())
	end
	return out
end

return CarBody
