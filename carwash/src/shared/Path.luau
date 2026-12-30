-- Маршрут машины: ломаная со скруглёнными углами, скорость постоянная.
-- Сервер кладёт маршрут в атрибуты машины (Path, T0, Spd), клиенты двигают модель сами,
-- поэтому движение плавное у всех игроков.
local Path = {}

-- Скруглить углы ломаной (радиус r)
function Path.round(points: { Vector3 }, r: number): { Vector3 }
	if #points < 3 then
		return points
	end
	local out = { points[1] }
	for i = 2, #points - 1 do
		local a, b, c = points[i - 1], points[i], points[i + 1]
		local d1, d2 = b - a, c - b
		local l1, l2 = d1.Magnitude, d2.Magnitude
		if l1 < 1e-3 or l2 < 1e-3 then
			table.insert(out, b)
			continue
		end
		local rr = math.min(r, l1 / 2, l2 / 2)
		local p0 = b - d1.Unit * rr
		local p2 = b + d2.Unit * rr
		for k = 0, 6 do
			local t = k / 6
			-- квадратичная кривая Безье через угол
			local q = p0 * (1 - t) * (1 - t) + b * 2 * (1 - t) * t + p2 * t * t
			table.insert(out, q)
		end
	end
	table.insert(out, points[#points])
	return out
end

function Path.encode(points: { Vector3 }): string
	local parts = table.create(#points)
	for i, p in ipairs(points) do
		parts[i] = string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z)
	end
	return table.concat(parts, ";")
end

function Path.decode(s: string): { Vector3 }
	local out = {}
	for x, y, z in string.gmatch(s, "([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)") do
		table.insert(out, Vector3.new(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number))
	end
	return out
end

function Path.length(points: { Vector3 }): number
	local len = 0
	for i = 2, #points do
		len += (points[i] - points[i - 1]).Magnitude
	end
	return len
end

-- Положение через dist стадов от начала: позиция и направление
function Path.at(points: { Vector3 }, dist: number): (Vector3, Vector3)
	if #points == 0 then
		return Vector3.zero, Vector3.new(0, 0, -1)
	end
	if #points == 1 then
		return points[1], Vector3.new(0, 0, -1)
	end
	local left = math.max(0, dist)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local seg = (b - a).Magnitude
		if left <= seg or i == #points then
			local t = seg > 1e-4 and math.clamp(left / seg, 0, 1) or 1
			local dir = seg > 1e-4 and (b - a).Unit or Vector3.new(0, 0, -1)
			return a:Lerp(b, t), dir
		end
		left -= seg
	end
	local n = #points
	return points[n], (points[n] - points[n - 1]).Unit
end

-- Плавное направление: усредняем направление чуть впереди и чуть позади
function Path.frame(points: { Vector3 }, dist: number, wheelbase: number?): CFrame
	local wb = wheelbase or 3
	local pos = Path.at(points, dist)
	local front = Path.at(points, dist + wb)
	local back = Path.at(points, dist - wb)
	local dir = front - back
	if dir.Magnitude < 1e-3 then
		local _, d = Path.at(points, dist)
		dir = d
	end
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 1e-3 then
		dir = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, pos + dir.Unit)
end

return Path
