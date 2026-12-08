-- Данные снега без деталей: одинаково строятся на сервере и у каждого игрока.
-- Зона — сетка клеток 0.5×0.5 стада, разбитая на квадраты 10×10 м.
-- Лопата очищает клетки в рамке перед игроком (plow). Результат детерминирован:
-- клиент убирает снег сразу у себя, сервер повторяет то же самое и рассылает остальным.
local Config = require(script.Parent.Config)

local SnowGrid = {}
SnowGrid.__index = SnowGrid

local RES = Config.RES
local SQ = Config.SQ
local SQC = SQ * RES
SnowGrid.SQC = SQC

export type Square = {
	index: number,
	zi: number,
	si: number,
	sj: number,
	x0: number,
	z0: number,
	depth: number,
	init: number,
	left: number,
	done: boolean,
}

local function round2(x: number): number
	return math.floor(x * 100 + 0.5) / 100
end

function SnowGrid.new()
	local self = setmetatable({}, SnowGrid)
	self.zones = {}
	self.squares = {} :: { Square }
	self.total = 0
	self.left = 0
	for zi, cfg in ipairs(Config.Zones) do
		local W, D = cfg.NX * SQC, cfg.NZ * SQC
		local z = { cfg = cfg, zi = zi, W = W, D = D, b = buffer.create(W * D), sqs = {} }
		for sj = 0, cfg.NZ - 1 do
			for si = 0, cfg.NX - 1 do
				local x0, z0 = cfg.X0 + si * SQ, cfg.Z0 + sj * SQ
				local noise = math.noise(x0 * 0.05, z0 * 0.05, zi * 3.3)
				local sq: Square = {
					index = #self.squares + 1,
					zi = zi,
					si = si,
					sj = sj,
					x0 = x0,
					z0 = z0,
					depth = math.max(0.1, round2(cfg.Depth + noise * 0.04)),
					init = 0,
					left = 0,
					done = false,
				}
				table.insert(z.sqs, sq)
				table.insert(self.squares, sq)
			end
		end
		-- горы, подножие которых заходит на зону: под ними снега нет
		local mts = {}
		local x1, z1 = cfg.X0 + cfg.NX * SQ, cfg.Z0 + cfg.NZ * SQ
		for _, mt in ipairs(Config.Mountains) do
			local f = mt.r * Config.MOUNTAIN_FOOT
			local nx, nz = math.clamp(mt.x, cfg.X0, x1), math.clamp(mt.z, cfg.Z0, z1)
			if (nx - mt.x) ^ 2 + (nz - mt.z) ^ 2 < f * f then
				table.insert(mts, { x = mt.x, z = mt.z, f2 = f * f })
			end
		end
		z.mts = mts
		-- клетки храним байтами (1 — снег есть, 0 — убран): карта большая, так экономнее
		if cfg.Hole or #mts > 0 then
			for j = 0, D - 1 do
				for i = 0, W - 1 do
					local x, zz = cfg.X0 + (i + 0.5) / RES, cfg.Z0 + (j + 0.5) / RES
					if not self:blocked(z, x, zz) then
						local sq = z.sqs[(j // SQC) * cfg.NX + (i // SQC) + 1]
						buffer.writeu8(z.b, j * W + i, 1)
						sq.init += sq.depth
					end
				end
			end
		else
			buffer.fill(z.b, 0, 1)
			for _, sq in ipairs(z.sqs) do
				sq.init = sq.depth * SQC * SQC
			end
		end
		for _, sq in ipairs(z.sqs) do
			sq.left = sq.init
			self.total += sq.init
			if sq.init <= 0 then
				sq.done = true -- квадрат целиком под горой — считается убранным
			end
		end
		self.zones[zi] = z
	end
	self.left = self.total
	return self
end

-- Нет снега в этой точке зоны: лунка под ёлкой или подножие горы.
function SnowGrid:blocked(z: any, x: number, zz: number): boolean
	local cfg = z.cfg
	if cfg.Hole then
		local cx, cz = cfg.X0 + cfg.NX * SQ / 2, cfg.Z0 + cfg.NZ * SQ / 2
		if (x - cx) ^ 2 + (zz - cz) ^ 2 < cfg.Hole * cfg.Hole then
			return true
		end
	end
	for _, mt in ipairs(z.mts) do
		if (x - mt.x) ^ 2 + (zz - mt.z) ^ 2 < mt.f2 then
			return true
		end
	end
	return false
end

function SnowGrid:squareAt(zi: number, i: number, j: number): Square
	local z = self.zones[zi]
	return z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
end

-- Высота верха снега (или покрытия) в точке.
function SnowGrid:heightAt(x: number, zz: number): number
	for _, z in ipairs(self.zones) do
		local i, j = math.floor((x - z.cfg.X0) * RES), math.floor((zz - z.cfg.Z0) * RES)
		if i >= 0 and j >= 0 and i < z.W and j < z.D then
			return Config.zoneY(z.cfg) + self:cellDepth(z.zi, j * z.W + i + 1) * Config.VIS
		end
	end
	return Config.FLOOR
end

-- Глубина снега в клетке (0 — убрано или нет такой клетки).
function SnowGrid:cellDepth(zi: number, k: number): number
	local z = self.zones[zi]
	if not z or k < 1 or k > z.W * z.D or k % 1 ~= 0 or buffer.readu8(z.b, k - 1) == 0 then
		return 0
	end
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	return z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1].depth
end

-- Очистить одну клетку (k — индекс в зоне, с 1). Возвращает снятую глубину.
function SnowGrid:clearCell(zi: number, k: number): (number, Square?)
	local z = self.zones[zi]
	local dv = self:cellDepth(zi, k)
	if dv <= 0 then
		return 0, nil
	end
	buffer.writeu8(z.b, k - 1, 0)
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	local sq = z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
	sq.left -= dv
	self.left -= dv
	return dv, sq
end

-- Вернуть снег в клетку (сервер отклонил предсказание клиента).
function SnowGrid:restoreCell(zi: number, k: number): Square?
	local z = self.zones[zi]
	if not z or k < 1 or k > z.W * z.D or k % 1 ~= 0 or buffer.readu8(z.b, k - 1) == 1 then
		return nil
	end
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	local sq = z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
	if sq.done then
		return nil
	end
	-- клетки в лунке под ёлкой и под горами снега не имеют
	local cfg = z.cfg
	if self:blocked(z, cfg.X0 + (i + 0.5) / RES, cfg.Z0 + (j + 0.5) / RES) then
		return nil
	end
	buffer.writeu8(z.b, k - 1, 1)
	sq.left += sq.depth
	self.left += sq.depth
	return sq
end

-- Центр клетки в мире.
function SnowGrid:cellCenter(zi: number, k: number): (number, number)
	local z = self.zones[zi]
	local i, j = (k - 1) % z.W, (k - 1) // z.W
	return z.cfg.X0 + (i + 0.5) / RES, z.cfg.Z0 + (j + 0.5) / RES
end

-- Квадрат дочищен: обнулить всё, вернуть остаток.
function SnowGrid:clearSquare(sq: Square): number
	if sq.done then
		return 0
	end
	sq.done = true
	local rest = math.max(0, sq.left)
	self.left -= rest
	sq.left = 0
	local z = self.zones[sq.zi]
	for j = sq.sj * SQC, sq.sj * SQC + SQC - 1 do
		buffer.fill(z.b, j * z.W + sq.si * SQC, 0, SQC)
	end
	return rest
end

-- Лопата: очистить клетки в рамке перед игроком.
-- Возвращает: снято (клетка·метр), снежков, тронутые квадраты, «впереди снег», список очищенных клеток {zi, k, ...}.
-- moon = true — лунный совок: чистит только лунную пыль (а лопаты — только снег на Земле)
function SnowGrid:plow(pos: Vector3, look: Vector3, moved: number, hw: number, budget: number, moon: boolean?)
	local fx, fz = look.X, look.Z
	local rx, rz = -fz, fx
	local PF, PL = Config.PLOW_FORWARD, Config.PLOW_LENGTH
	local f0, f1 = PF - PL / 2 - math.min(moved, 6), PF + PL / 2
	local minx, maxx, minz, maxz = math.huge, -math.huge, math.huge, -math.huge
	for _, f in ipairs({ f0, f1 }) do
		for _, u in ipairs({ -hw, hw }) do
			local x, zz = pos.X + fx * f + rx * u, pos.Z + fz * f + rz * u
			minx, maxx = math.min(minx, x), math.max(maxx, x)
			minz, maxz = math.min(minz, zz), math.max(maxz, zz)
		end
	end
	local SPC = Config.SPC
	local removed, gained, ahead = 0, 0, false
	local touched: { [Square]: boolean } = {}
	local cells = {}
	for _, z in ipairs(self.zones) do
		local c = z.cfg
		if (c.Moon == true) ~= (moon == true) or math.abs(Config.zoneY(c) - pos.Y) > 60 then
			continue
		end
		local i0 = math.max(0, math.floor((minx - c.X0) * RES))
		local i1 = math.min(z.W - 1, math.floor((maxx - c.X0) * RES))
		local j0 = math.max(0, math.floor((minz - c.Z0) * RES))
		local j1 = math.min(z.D - 1, math.floor((maxz - c.Z0) * RES))
		if i0 <= i1 and j0 <= j1 then
			local b, W = z.b, z.W
			for j = j0, j1 do
				local cz = c.Z0 + (j + 0.5) / RES - pos.Z
				for i = i0, i1 do
					local k = j * W + i + 1
					if buffer.readu8(b, k - 1) == 1 then
						local cx = c.X0 + (i + 0.5) / RES - pos.X
						local f = cx * fx + cz * fz
						local u = cx * rx + cz * rz
						if f >= f0 and f <= f1 and math.abs(u) <= hw then
							local sq = z.sqs[(j // SQC) * c.NX + (i // SQC) + 1]
							local dv = sq.depth
							if not sq.done then
								ahead = true
								local g = dv * SPC
								if g > budget + 1e-6 then
									budget = 0 -- сумка полна: клетку не трогаем, край остаётся ровным
								else
									buffer.writeu8(b, k - 1, 0)
									budget -= g
									gained += g
									removed += dv
									sq.left -= dv
									touched[sq] = true
									table.insert(cells, z.zi)
									table.insert(cells, k)
								end
							end
						end
					end
				end
			end
		end
	end
	self.left -= removed
	return removed, gained, touched, ahead, cells
end

-- Прямоугольники снега квадрата (соседние клетки сливаются — деталей мало).
function SnowGrid:rects(sq: Square): { any }
	local z = self.zones[sq.zi]
	local b, W = z.b, z.W
	local bi, bj = sq.si * SQC, sq.sj * SQC
	local rects = {}
	local open: { [number]: any } = {}
	for lj = 0, SQC - 1 do
		local row = (bj + lj) * W + bi
		local newOpen = {}
		local li = 0
		while li < SQC do
			if buffer.readu8(b, row + li) == 1 then
				local i0 = li
				while li < SQC and buffer.readu8(b, row + li) == 1 do
					li += 1
				end
				local key = i0 * 100 + li
				local r = open[key]
				if r then
					r.j1 = lj
				else
					r = { i0 = i0, i1 = li - 1, j0 = lj, j1 = lj }
					table.insert(rects, r)
				end
				newOpen[key] = r
			else
				li += 1
			end
		end
		open = newOpen
	end
	return rects
end

-- Состояние для нового игрока: убранные квадраты и очищенные клетки (длины серий по зонам).
function SnowGrid:encode(): any
	local done = {}
	for _, sq in ipairs(self.squares) do
		if sq.done then
			table.insert(done, sq.index)
		end
	end
	local zones = {}
	for zi, z in ipairs(self.zones) do
		-- серии: чередуем «есть снег/нет снега», начиная со «снег есть»
		local runs, cur, n = {}, true, 0
		for k = 1, z.W * z.D do
			local has = buffer.readu8(z.b, k - 1) == 1
			if has == cur then
				n += 1
			else
				table.insert(runs, n)
				cur, n = has, 1
			end
		end
		table.insert(runs, n)
		zones[zi] = runs
	end
	return { done = done, zones = zones }
end

-- Применить состояние сервера. Вызывает onCleared(sq) для каждого изменённого квадрата.
function SnowGrid:decode(state: any, onChanged: (Square) -> ())
	local changed: { [Square]: boolean } = {}
	for zi, runs in ipairs(state.zones or {}) do
		local z = self.zones[zi]
		if z then
			local k, has = 1, true
			for _, n in ipairs(runs) do
				if not has then
					for kk = k, k + n - 1 do
						local dv, sq = self:clearCell(zi, kk)
						if dv > 0 and sq then
							changed[sq] = true
						end
					end
				end
				k += n
				has = not has
			end
		end
	end
	for _, idx in ipairs(state.done or {}) do
		local sq = self.squares[idx]
		if sq and not sq.done then
			self:clearSquare(sq)
			changed[sq] = true
		end
	end
	for sq in pairs(changed) do
		onChanged(sq)
	end
end

return SnowGrid
