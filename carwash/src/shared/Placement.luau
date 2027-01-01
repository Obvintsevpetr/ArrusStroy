-- Правила расстановки предметов. Одни и те же на сервере и у игрока в режиме строительства.
-- Координаты — внутри участка, клетка сетки = 1 стад.
local Config = require(script.Parent.Config)

local Placement = {}

-- занятое предметом место: { x0, z0, x1, z1 }
function Placement.footprint(id: string, x: number, z: number, rot: number): { number }
	local it = Config.Items[id]
	local s = it and it.Size or Vector2.new(2, 2)
	local sx, sz = s.X, s.Y
	if rot % 2 == 1 then
		sx, sz = sz, sx
	end
	return { x - sx / 2, z - sz / 2, x + sx / 2, z + sz / 2 }
end

-- сколько целых клеток занимает предмет
function Placement.cells(id: string, rot: number): (number, number)
	local fp = Placement.footprint(id, 0, 0, rot)
	return math.ceil(fp[3] - fp[1]), math.ceil(fp[4] - fp[2])
end

-- центр предмета так, чтобы он ровно лёг на клетки
function Placement.snap(id: string, x: number, z: number, rot: number): (number, number)
	local cx, cz = Placement.cells(id, rot)
	local ox, oz = (cx % 2) / 2, (cz % 2) / 2
	return math.floor(x - ox + 0.5) + ox, math.floor(z - oz + 0.5) + oz
end

local function overlap(a: { number }, b: { number }): boolean
	return a[1] < b[3] and a[3] > b[1] and a[2] < b[4] and a[4] > b[2]
end

-- В каком боксе стоит точка (0 — не в боксе)
function Placement.bayAt(bays: number, x: number, z: number): number
	for k = 1, bays do
		if math.abs(x - Config.bayX(k)) < Config.BAY_W / 2 and z > Config.BAY_Z0 and z < Config.BAY_Z1 then
			return k
		end
	end
	return 0
end

-- Можно ли поставить предмет. items — папка с предметами участка.
function Placement.canPlace(bays: number, items: Instance, id: string, x: number, z: number, rot: number, ignore: Instance?): (boolean, string?)
	local fp = Placement.footprint(id, x, z, rot)
	local hw = Config.PLOT_W / 2 - 1.5
	if fp[1] < -hw or fp[3] > Config.rightX(bays) - 0.6 or fp[2] < 1 or fp[4] > Config.PLOT_D - 1 then
		return false, "Слишком близко к краю участка"
	end
	for _, r in ipairs(Config.driveZones(bays)) do
		if overlap(fp, r) then
			return false, "Здесь ездят машины — поставь сбоку"
		end
	end
	-- столбы по углам и линии стен боксов
	for k = 1, bays + 1 do
		local wx = Config.bayX(1) - Config.BAY_W / 2 + (k - 1) * Config.BAY_W
		if overlap(fp, { wx - 1, Config.BAY_Z0 - 0.5, wx + 1, Config.BAY_Z0 + 1.5 }) or overlap(fp, { wx - 1, Config.BAY_Z1 - 1.5, wx + 1, Config.BAY_Z1 + 0.5 }) then
			return false, "Мешает столб бокса"
		end
		if overlap(fp, { wx - 0.4, Config.BAY_Z0, wx + 0.4, Config.BAY_Z1 }) then
			return false, "Здесь проходит стена бокса"
		end
	end
	for _, other in ipairs(items:GetChildren()) do
		if other ~= ignore then
			local oid, ox, oz, orot = other:GetAttribute("Id"), other:GetAttribute("X"), other:GetAttribute("Z"), other:GetAttribute("R")
			if oid and overlap(fp, Placement.footprint(oid, ox, oz, orot)) then
				return false, "Мешает другой предмет"
			end
		end
	end
	return true, nil
end

-- Сдвиги для подбора места: от ближних к дальним
local NUDGES = {} :: { Vector2 }
for ix = -14, 14 do
	for iz = -14, 14 do
		table.insert(NUDGES, Vector2.new(ix, iz))
	end
end
table.sort(NUDGES, function(a, b)
	if a.Magnitude ~= b.Magnitude then
		return a.Magnitude < b.Magnitude
	end
	return a.X ~= b.X and a.X < b.X or a.X == b.X and a.Y < b.Y
end)

-- Ближайшее свободное место по клеткам
function Placement.nearest(bays: number, items: Instance, id: string, x: number, z: number, rot: number, ignore: Instance?): (number?, number?, string?)
	local sx, sz = Placement.snap(id, x, z, rot)
	local _, why = Placement.canPlace(bays, items, id, sx, sz, rot, ignore)
	local it = Config.Items[id]
	-- оборудование мойки сначала пробуем поставить в ближайший бокс
	if it and it.Bay then
		for _, n in ipairs(NUDGES) do
			if n.Magnitude > 7 then
				break
			end
			if Placement.bayAt(bays, sx + n.X, sz + n.Y) > 0 and Placement.canPlace(bays, items, id, sx + n.X, sz + n.Y, rot, ignore) then
				return sx + n.X, sz + n.Y, nil
			end
		end
	end
	for _, n in ipairs(NUDGES) do
		if Placement.canPlace(bays, items, id, sx + n.X, sz + n.Y, rot, ignore) then
			return sx + n.X, sz + n.Y, nil
		end
	end
	return nil, nil, why
end

return Placement
