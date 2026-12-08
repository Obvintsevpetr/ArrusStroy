-- Снег на сервере: хранит общую сетку (SnowGrid), строит покрытие под снегом,
-- принимает очищенные игроком клетки, проверяет их и рассылает остальным игрокам.
-- Сами детали снега рисует каждый игрок у себя (клиент SnowView) — поэтому без задержек.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local SnowGrid = require(Shared.SnowGrid)

local SnowField = {}

local grid = SnowGrid.new()
SnowField.grid = grid
SnowField.squares = grid.squares

-- Обработчики задаёт сервер игры.
SnowField.onSquareCleared = nil :: ((any, Player?, number) -> ())?
SnowField.onAllCleared = nil :: (() -> ())?

-- Луна считается отдельно: финальная миссия начинается, когда чиста Земля
local function isMoon(sq): boolean
	return Config.Zones[sq.zi].Moon == true
end
SnowField.isMoon = isMoon
local earthCount, moonDone = 0, 0
local doneCount = 0
for _, sq in ipairs(grid.squares) do
	if isMoon(sq) then
		continue
	end
	earthCount += 1
	if sq.done then
		doneCount += 1 -- квадраты целиком под горой
	end
end
local dirtyStats = false

local function publish()
	workspace:SetAttribute("SnowTotal", Util.round(grid.total * Config.CELL_M2, 1))
	workspace:SetAttribute("SnowLeft", Util.round(math.max(0, grid.left) * Config.CELL_M2, 1))
	workspace:SetAttribute("SquaresDone", doneCount)
	workspace:SetAttribute("SquaresTotal", earthCount)
	workspace:SetAttribute("MoonDone", moonDone)
end

function SnowField.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Snow"
	folder.Parent = parent
	for _, cfg in ipairs(Config.Zones) do
		local cx, cz = cfg.X0 + cfg.NX * Config.SQ / 2, cfg.Z0 + cfg.NZ * Config.SQ / 2
		Util.part({
			Name = "Floor",
			Size = Vector3.new(cfg.NX * Config.SQ, 1, cfg.NZ * Config.SQ),
			CFrame = CFrame.new(cx, Config.zoneY(cfg) - 0.5, cz),
			Material = cfg.Floor,
			Color = cfg.FloorColor,
			Parent = folder,
		})
	end
	publish()
end

function SnowField.heightAt(x: number, z: number): number
	return grid:heightAt(x, z)
end

-- Квадрат дочищен: остаток тает и уходит в сумку того, кто дочистил.
function SnowField.autoClear(sq, player: Player?): number
	if sq.done then
		return 0
	end
	local rest = grid:clearSquare(sq)
	local moon = isMoon(sq)
	if moon then
		moonDone += 1
	else
		doneCount += 1
	end
	publish()
	if SnowField.onSquareCleared then
		SnowField.onSquareCleared(sq, player, rest)
	end
	if not moon and doneCount >= earthCount then
		grid.left = 0
		publish()
		if SnowField.onAllCleared then
			SnowField.onAllCleared()
		end
	end
	return rest
end

-- Принять клетки, которые игрок очистил у себя.
-- cells = {zi, k, zi, k, ...}; pos — где игрок стоял; budget — сколько снежков влезет.
-- Возвращает: снято, снежков, тронутые квадраты, принятые клетки, отклонённые клетки.
function SnowField.applyCells(cells: { number }, pos: Vector3, hw: number, budget: number, moon: boolean?)
	local reach = Config.PLOW_FORWARD + Config.PLOW_LENGTH / 2 + hw + 9 -- запас на движение
	local removed, gained = 0, 0
	local touched = {}
	local accepted, rejected = {}, {}
	for n = 1, #cells - 1, 2 do
		local zi, k = cells[n], cells[n + 1]
		if type(zi) == "number" and type(k) == "number" and grid.zones[zi] and k % 1 == 0 and (grid.zones[zi].cfg.Moon == true) == (moon == true) then
			local dv = grid:cellDepth(zi, k)
			if dv > 0 then
				local x, zz = grid:cellCenter(zi, k)
				local far = (x - pos.X) ^ 2 + (zz - pos.Z) ^ 2 > reach * reach or math.abs(Config.zoneY(grid.zones[zi].cfg) - pos.Y) > 60
				local g = dv * Config.SPC
				if far or g > budget + 1e-6 then
					table.insert(rejected, zi)
					table.insert(rejected, k)
				else
					local _, sq = grid:clearCell(zi, k)
					budget -= g
					gained += g
					removed += dv
					if sq then
						touched[sq] = true
					end
					table.insert(accepted, zi)
					table.insert(accepted, k)
				end
			end
		end
	end
	if removed > 0 then
		dirtyStats = true
	end
	return removed, gained, touched, accepted, rejected
end

function SnowField.flush()
	if dirtyStats then
		dirtyStats = false
		publish()
	end
end

function SnowField.state(): any
	return grid:encode()
end

-- Сразу пометить квадраты убранными (загрузка сохранения). onlyMoon — только лунные.
function SnowField.markDone(list: { number }, onlyMoon: boolean?)
	for k, v in ipairs(list) do
		local sq = grid.squares[k]
		if v == 1 and sq and not sq.done and (not onlyMoon or isMoon(sq)) then
			SnowField.autoClear(sq, nil)
		end
	end
end

function SnowField.doneList(): { number }
	local out = {}
	for k, sq in ipairs(grid.squares) do
		out[k] = sq.done and 1 or 0
	end
	return out
end

return SnowField
