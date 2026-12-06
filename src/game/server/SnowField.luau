-- Снежные зоны. Каждая зона — сетка клеток, у каждой клетки своя глубина снега (в метрах).
-- Лопата снимает Depth метров с клетки (и с соседних, если у лопаты есть Radius).
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local SnowField = {}

type Tile = {
	zone: number,
	ix: number,
	iz: number,
	x: number,
	z: number,
	depth: number,
	part: BasePart?,
}

local SPM = Config.STUDS_PER_METER
local TILE = Config.TILE
local FLOOR_TOP = 0.2
local SNOW_COLOR = Color3.fromRGB(240, 245, 255)

local tiles: { [BasePart]: Tile } = {}
local grids: { [number]: { [number]: { [number]: Tile } } } = {}
local zoneTilesLeft: { [number]: number } = {}
local tilesLeft = 0
local metersLeft = 0

-- События: зона очищена (имя зоны) и весь снег убран.
SnowField.ZoneCleared = Instance.new("BindableEvent")
SnowField.AllCleared = Instance.new("BindableEvent")

local function tileShape(t: Tile): (CFrame, Vector3)
	local h = t.depth * SPM
	return CFrame.new(t.x, FLOOR_TOP + h / 2, t.z), Vector3.new(TILE, h, TILE)
end

function SnowField.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Snow"
	folder.Parent = parent

	local total = 0
	for zi, zone in ipairs(Config.Zones) do
		local nx, nz = zone.Tiles[1], zone.Tiles[2]
		local zoneFolder = Instance.new("Folder")
		zoneFolder.Name = zone.Name
		zoneFolder.Parent = folder

		-- покрытие под снегом (то, что откроется после уборки)
		Util.part({
			Name = "Floor",
			Size = Vector3.new(nx * TILE, 1, nz * TILE),
			CFrame = CFrame.new(zone.Center.X, FLOOR_TOP - 0.5, zone.Center.Z),
			Material = zone.Floor,
			Color = zone.FloorColor,
			Parent = zoneFolder,
		})

		grids[zi] = {}
		zoneTilesLeft[zi] = 0
		local x0 = zone.Center.X - nx * TILE / 2 + TILE / 2
		local z0 = zone.Center.Z - nz * TILE / 2 + TILE / 2
		for ix = 1, nx do
			grids[zi][ix] = {}
			for iz = 1, nz do
				local x = x0 + (ix - 1) * TILE
				local z = z0 + (iz - 1) * TILE
				local inHole = zone.Hole ~= nil
					and Vector2.new(x - zone.Center.X, z - zone.Center.Z).Magnitude < zone.Hole
				if not inHole then
					-- немного неровный снег: сугробы глубже, проталины мельче
					local noise = math.noise(x * 0.07, z * 0.07, zi * 3.3)
					local depth = math.max(0.3, Util.round(zone.Depth + noise * 0.6, 1))
					local t: Tile = { zone = zi, ix = ix, iz = iz, x = x, z = z, depth = depth }
					local cf, size = tileShape(t)
					local p = Util.part({
						Name = "Snow",
						Size = size,
						CFrame = cf,
						Material = Enum.Material.Snow,
						Color = SNOW_COLOR,
						Parent = zoneFolder,
					})
					p:SetAttribute("IsSnow", true)
					t.part = p
					tiles[p] = t
					grids[zi][ix][iz] = t
					zoneTilesLeft[zi] += 1
					tilesLeft += 1
					total += depth
				end
			end
		end
	end

	metersLeft = Util.round(total)
	workspace:SetAttribute("SnowTotal", metersLeft)
	workspace:SetAttribute("SnowLeft", metersLeft)
end

function SnowField.getTile(part: Instance): Tile?
	if part:IsA("BasePart") then
		return tiles[part]
	end
	return nil
end

-- Клетка со снегом в этой точке (по горизонтали), если есть.
function SnowField.tileAt(pos: Vector3): Tile?
	for zi, zone in ipairs(Config.Zones) do
		local nx, nz = zone.Tiles[1], zone.Tiles[2]
		local lx = pos.X - (zone.Center.X - nx * TILE / 2)
		local lz = pos.Z - (zone.Center.Z - nz * TILE / 2)
		if lx >= 0 and lz >= 0 and lx < nx * TILE and lz < nz * TILE then
			local col = grids[zi][math.floor(lx / TILE) + 1]
			local t = col and col[math.floor(lz / TILE) + 1]
			if t and t.depth > 0 then
				return t
			end
			return nil
		end
	end
	return nil
end

function SnowField.tilePosition(t: Tile): Vector3
	return Vector3.new(t.x, FLOOR_TOP + t.depth * SPM, t.z)
end

local function updateVisual(t: Tile)
	local p = t.part
	if not p then
		return
	end
	if t.depth <= 0.001 then
		t.depth = 0
		t.part = nil
		tiles[p] = nil
		p.CanCollide = false
		p.CanQuery = false
		TweenService:Create(p, TweenInfo.new(0.15), {
			Size = Vector3.new(TILE, 0.05, TILE),
			CFrame = CFrame.new(t.x, FLOOR_TOP + 0.025, t.z),
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, 0.25)
	else
		local cf, size = tileShape(t)
		TweenService:Create(p, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Size = size, CFrame = cf }):Play()
	end
end

-- Копнуть. budgetMeters — сколько метров снега ещё влезет в сумку.
-- Возвращает, сколько метров снега реально убрано.
function SnowField.dig(center: Tile, depthPerHit: number, radius: number, budgetMeters: number): number
	local grid = grids[center.zone]
	local targets = {}
	for dx = -radius, radius do
		local col = grid[center.ix + dx]
		if col then
			for dz = -radius, radius do
				local t = col[center.iz + dz]
				if t and t.depth > 0 then
					table.insert(targets, { tile = t, dist = dx * dx + dz * dz })
				end
			end
		end
	end
	-- сначала центральная клетка, потом ближайшие
	table.sort(targets, function(a, b)
		return a.dist < b.dist
	end)

	local removed = 0
	for _, entry in ipairs(targets) do
		if budgetMeters < 0.01 then
			break
		end
		local t: Tile = entry.tile
		local take = Util.round(math.min(t.depth, depthPerHit, budgetMeters))
		if take > 0 then
			t.depth = Util.round(t.depth - take)
			budgetMeters -= take
			removed += take
			if t.depth <= 0.001 then
				zoneTilesLeft[t.zone] -= 1
				tilesLeft -= 1
				if zoneTilesLeft[t.zone] == 0 then
					SnowField.ZoneCleared:Fire(Config.Zones[t.zone].Name)
				end
			end
			updateVisual(t)
		end
	end

	removed = Util.round(removed)
	metersLeft = math.max(0, Util.round(metersLeft - removed))
	if tilesLeft <= 0 then
		metersLeft = 0
	end
	workspace:SetAttribute("SnowLeft", metersLeft)
	if tilesLeft <= 0 then
		SnowField.AllCleared:Fire()
	end
	return removed
end

function SnowField.tilesLeft(): number
	return tilesLeft
end

return SnowField
