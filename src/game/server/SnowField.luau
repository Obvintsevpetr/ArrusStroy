-- Тонкий снег на зонах курорта. Каждая зона — сетка мелких клеток (0.5×0.5 стада),
-- разбитая на квадраты 10×10 м. Лопата снимает снег полосой своей ширины за один проход.
-- Когда в квадрате убрано 90% снега — остаток тает сам и уходит в сумку.
-- Снег рисуется прямоугольниками: соседние клетки со снегом сливаются в одну деталь,
-- поэтому деталей мало, а края полосы ровные.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local SnowField = {}

local RES = Config.RES
local SQ = Config.SQ
local SQC = SQ * RES -- клеток на сторону квадрата
local FLOOR = Config.FLOOR
local SNOW_COLOR = Color3.fromRGB(242, 247, 255)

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
	parts: { BasePart },
	folder: Folder,
}

type Zone = {
	cfg: any,
	zi: number,
	W: number,
	D: number,
	d: { number },
	sqs: { Square },
}

SnowField.zones = {} :: { Zone }
SnowField.squares = {} :: { Square }
-- Обработчики задаёт сервер игры (обычные функции: таблицы через BindableEvent копируются).
SnowField.onSquareCleared = nil :: ((Square, Player?, number) -> ())?
SnowField.onAllCleared = nil :: (() -> ())?

local total = 0
local left = 0
local doneCount = 0
local dirty: { [Square]: boolean } = {}

local function sqOf(z: Zone, i: number, j: number): Square
	return z.sqs[(j // SQC) * z.cfg.NX + (i // SQC) + 1]
end

local function publish()
	workspace:SetAttribute("SnowTotal", Util.round(total * Config.CELL_M2, 1))
	workspace:SetAttribute("SnowLeft", Util.round(math.max(0, left) * Config.CELL_M2, 1))
	workspace:SetAttribute("SquaresDone", doneCount)
	workspace:SetAttribute("SquaresTotal", #SnowField.squares)
end

-- Перестроить детали снега одного квадрата по текущей сетке.
local function rebuild(sq: Square)
	local z = SnowField.zones[sq.zi]
	local d, W = z.d, z.W
	local bi, bj = sq.si * SQC, sq.sj * SQC
	local rects = {}
	local open: { [number]: any } = {}
	for lj = 0, SQC - 1 do
		local row = (bj + lj) * W + bi
		local newOpen = {}
		local li = 0
		while li < SQC do
			if d[row + li + 1] > 0 then
				local i0 = li
				while li < SQC and d[row + li + 1] > 0 do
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

	local h = math.max(0.12, sq.depth * Config.VIS)
	for k, r in ipairs(rects) do
		local p = sq.parts[k]
		if not p then
			p = Util.part({
				Name = "Snow",
				Material = Enum.Material.Snow,
				Color = SNOW_COLOR,
				CanCollide = false,
				CanTouch = false,
				CastShadow = false,
				Parent = sq.folder,
			})
			sq.parts[k] = p
		end
		local sx, sz = (r.i1 - r.i0 + 1) / RES, (r.j1 - r.j0 + 1) / RES
		p.Size = Vector3.new(sx, h, sz)
		p.CFrame = CFrame.new(sq.x0 + (r.i0 / RES) + sx / 2, FLOOR + h / 2, sq.z0 + (r.j0 / RES) + sz / 2)
	end
	for k = #sq.parts, #rects + 1, -1 do
		sq.parts[k]:Destroy()
		sq.parts[k] = nil
	end
end

function SnowField.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Snow"
	folder.Parent = parent

	for zi, cfg in ipairs(Config.Zones) do
		local W, D = cfg.NX * SQC, cfg.NZ * SQC
		local cx, cz = cfg.X0 + cfg.NX * SQ / 2, cfg.Z0 + cfg.NZ * SQ / 2
		local zoneFolder = Instance.new("Folder")
		zoneFolder.Name = cfg.Name
		zoneFolder.Parent = folder

		-- покрытие под снегом (откроется после уборки)
		Util.part({
			Name = "Floor",
			Size = Vector3.new(cfg.NX * SQ, 1, cfg.NZ * SQ),
			CFrame = CFrame.new(cx, FLOOR - 0.5, cz),
			Material = cfg.Floor,
			Color = cfg.FloorColor,
			Parent = zoneFolder,
		})

		local z: Zone = { cfg = cfg, zi = zi, W = W, D = D, d = table.create(W * D, 0), sqs = {} }
		for sj = 0, cfg.NZ - 1 do
			for si = 0, cfg.NX - 1 do
				local x0, z0 = cfg.X0 + si * SQ, cfg.Z0 + sj * SQ
				local noise = math.noise(x0 * 0.05, z0 * 0.05, zi * 3.3)
				local sqFolder = Instance.new("Folder")
				sqFolder.Name = ("Square_%d_%d"):format(si + 1, sj + 1)
				sqFolder.Parent = zoneFolder
				local sq: Square = {
					index = 0,
					zi = zi,
					si = si,
					sj = sj,
					x0 = x0,
					z0 = z0,
					depth = math.max(0.1, Util.round(cfg.Depth + noise * 0.04)),
					init = 0,
					left = 0,
					done = false,
					parts = {},
					folder = sqFolder,
				}
				table.insert(z.sqs, sq)
				table.insert(SnowField.squares, sq)
				sq.index = #SnowField.squares
			end
		end
		for j = 0, D - 1 do
			for i = 0, W - 1 do
				local x, zz = cfg.X0 + (i + 0.5) / RES, cfg.Z0 + (j + 0.5) / RES
				local inHole = cfg.Hole and math.sqrt((x - cx) ^ 2 + (zz - cz) ^ 2) < cfg.Hole
				if not inHole then
					local sq = sqOf(z, i, j)
					z.d[j * W + i + 1] = sq.depth
					sq.init += sq.depth
				end
			end
		end
		SnowField.zones[zi] = z
		for _, sq in ipairs(z.sqs) do
			sq.left = sq.init
			total += sq.init
			rebuild(sq)
		end
	end
	left = total
	publish()
end

-- Высота верха снега (или покрытия) в точке — для рамки и эффектов.
function SnowField.heightAt(x: number, zz: number): number
	for _, z in ipairs(SnowField.zones) do
		local i, j = math.floor((x - z.cfg.X0) * RES), math.floor((zz - z.cfg.Z0) * RES)
		if i >= 0 and j >= 0 and i < z.W and j < z.D then
			return FLOOR + z.d[j * z.W + i + 1] * Config.VIS
		end
	end
	return FLOOR
end

local function melt(sq: Square)
	for _, p in ipairs(sq.parts) do
		p.Material = Enum.Material.Glass
		TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
			Size = Vector3.new(p.Size.X, 0.02, p.Size.Z),
			CFrame = CFrame.new(p.CFrame.Position.X, FLOOR + 0.01, p.CFrame.Position.Z),
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, 1)
	end
	sq.parts = {}
end

-- Квадрат дочищен: остаток тает. Возвращает остаток (в «клетка·метр»).
function SnowField.autoClear(sq: Square, player: Player?): number
	if sq.done then
		return 0
	end
	sq.done = true
	dirty[sq] = nil
	local rest = math.max(0, sq.left)
	sq.left = 0
	left -= rest
	local z = SnowField.zones[sq.zi]
	for j = sq.sj * SQC, sq.sj * SQC + SQC - 1 do
		for i = sq.si * SQC, sq.si * SQC + SQC - 1 do
			z.d[j * z.W + i + 1] = 0
		end
	end
	melt(sq)
	doneCount += 1
	publish()
	if SnowField.onSquareCleared then
		SnowField.onSquareCleared(sq, player, rest)
	end
	if doneCount >= #SnowField.squares then
		left = 0
		publish()
		if SnowField.onAllCleared then
			SnowField.onAllCleared()
		end
	end
	return rest
end

-- Лопата снимает снег полосой перед игроком.
-- pos — позиция игрока, look — куда он смотрит (по горизонтали), moved — сколько прошёл с прошлого раза,
-- hw — половина ширины полосы, budget — сколько снежков ещё влезет в сумку.
-- Возвращает: снято (клетка·метр), снежков, тронутые квадраты, «впереди есть снег».
function SnowField.plow(pos: Vector3, look: Vector3, moved: number, hw: number, budget: number)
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
	for _, z in ipairs(SnowField.zones) do
		local c = z.cfg
		local i0 = math.max(0, math.floor((minx - c.X0) * RES))
		local i1 = math.min(z.W - 1, math.floor((maxx - c.X0) * RES))
		local j0 = math.max(0, math.floor((minz - c.Z0) * RES))
		local j1 = math.min(z.D - 1, math.floor((maxz - c.Z0) * RES))
		if i0 <= i1 and j0 <= j1 then
			local d, W = z.d, z.W
			for j = j0, j1 do
				local cz = c.Z0 + (j + 0.5) / RES - pos.Z
				for i = i0, i1 do
					local k = j * W + i + 1
					local dv = d[k]
					if dv > 0 then
						local cx = c.X0 + (i + 0.5) / RES - pos.X
						local f = cx * fx + cz * fz
						local u = cx * rx + cz * rz
						if f >= f0 and f <= f1 and math.abs(u) <= hw then
							local sq = sqOf(z, i, j)
							if not sq.done then
								ahead = true
								local g = dv * SPC
								if g > budget + 1e-6 then
									budget = 0 -- сумка полна: клетку не трогаем, чтобы край был ровным
								else
									d[k] = 0
									budget -= g
									gained += g
									removed += dv
									sq.left -= dv
									touched[sq] = true
									dirty[sq] = true
								end
							end
						end
					end
				end
			end
		end
	end
	if removed > 0 then
		left -= removed
	end
	return removed, gained, touched, ahead
end

-- Перерисовать изменённые квадраты (раз в тик).
function SnowField.flush()
	local any = false
	for sq in pairs(dirty) do
		if not sq.done then
			rebuild(sq)
		end
		any = true
	end
	if any then
		table.clear(dirty)
		publish()
	end
end

-- Сразу пометить квадраты убранными (загрузка сохранения).
function SnowField.markDone(list: { number })
	for k, v in ipairs(list) do
		local sq = SnowField.squares[k]
		if v == 1 and sq and not sq.done then
			SnowField.autoClear(sq, nil)
		end
	end
end

function SnowField.doneList(): { number }
	local out = {}
	for k, sq in ipairs(SnowField.squares) do
		out[k] = sq.done and 1 or 0
	end
	return out
end

return SnowField
