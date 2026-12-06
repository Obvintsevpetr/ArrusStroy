-- Лобби — большой новогодний дом изнутри: бревенчатые стены с окнами в зимний лес,
-- камин с огнём, диван и кресла, огромная ёлка с подарками и паровозиком вокруг,
-- праздничный стол, люстры, гирлянды. Ячейки для запуска приватных игр стоят в гостиной.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Builder = require(Shared.Builder)

local LobbyMap = {}

LobbyMap.FREE_COLOR = Color3.fromRGB(80, 220, 255)
LobbyMap.WAIT_COLOR = Color3.fromRGB(255, 200, 60)
LobbyMap.GO_COLOR = Color3.fromRGB(80, 255, 120)

export type PadInfo = { index: number, center: Vector3, ring: BasePart, label: TextLabel }

-- размеры комнаты
local X0, X1, Z0, Z1, HH = -60, 60, -62, 66, 34
local WALL_T = 2
local SILL, WIN_TOP = 8, 22

local LOG = Color3.fromRGB(122, 78, 46)
local DARK_WOOD = Color3.fromRGB(78, 48, 28)
local PLANK = Color3.fromRGB(150, 100, 62)
local WARM = Color3.fromRGB(255, 190, 120)

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?)
	local p = Util.part({
		Name = name,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	return p
end

local function houseLighting()
	Builder.winterLighting(20.6)
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(105, 82, 68)
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 80, 120)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Density = 0.25
	end
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Intensity = 0.9
		bloom.Threshold = 1.2
		bloom.Size = 30
	end
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		cc.TintColor = Color3.fromRGB(255, 240, 225)
		cc.Saturation = 0.15
		cc.Contrast = 0.1
	end
end

-- Стена вдоль оси (alongX = true: стена вдоль X на z = fixed; иначе вдоль Z на x = fixed).
-- wins — центры окон (ширина 12), door — центр двери (ширина 12, высота 18).
local function wall(parent: Instance, alongX: boolean, fixed: number, a0: number, a1: number, wins: { number }, door: number?, inward: number, bulbs: { BasePart })
	local holes = {}
	for _, c in ipairs(wins) do
		table.insert(holes, { c - 6, c + 6, SILL, WIN_TOP, "win" })
	end
	if door then
		table.insert(holes, { door - 6, door + 6, 0, 18, "door" })
	end
	table.sort(holes, function(a, b)
		return a[1] < b[1]
	end)

	local function seg(s0: number, s1: number, y0: number, y1: number)
		if s1 - s0 < 0.01 or y1 - y0 < 0.01 then
			return
		end
		local mid, len = (s0 + s1) / 2, s1 - s0
		local size = alongX and Vector3.new(len, y1 - y0, WALL_T) or Vector3.new(WALL_T, y1 - y0, len)
		local pos = alongX and Vector3.new(mid, (y0 + y1) / 2, fixed) or Vector3.new(fixed, (y0 + y1) / 2, mid)
		box(parent, "Wall", size, CFrame.new(pos), LOG, Enum.Material.WoodPlanks)
	end
	local function at(s: number, y: number, off: number): Vector3
		return alongX and Vector3.new(s, y, fixed + off) or Vector3.new(fixed + off, y, s)
	end

	local cur = a0
	for _, h in ipairs(holes) do
		seg(cur, h[1], 0, HH)
		seg(h[1], h[2], 0, h[3])
		seg(h[1], h[2], h[4], HH)
		cur = h[2]
		local mid, w = (h[1] + h[2]) / 2, h[2] - h[1]
		if h[5] == "win" then
			-- стекло с ночным видом, рама крестом, подоконник и гирлянда
			local gsize = alongX and Vector3.new(w, h[4] - h[3], 0.3) or Vector3.new(0.3, h[4] - h[3], w)
			box(parent, "Glass", gsize, CFrame.new(at(mid, (h[3] + h[4]) / 2, 0)), Color3.fromRGB(120, 150, 210), Enum.Material.Glass, { Transparency = 0.6 })
			local fx = alongX and Vector3.new(w + 1, 0.6, 0.6) or Vector3.new(0.6, 0.6, w + 1)
			local fy = alongX and Vector3.new(0.6, h[4] - h[3], 0.6) or Vector3.new(0.6, h[4] - h[3], 0.6)
			for _, y in ipairs({ h[3], (h[3] + h[4]) / 2, h[4] }) do
				box(parent, "Frame", fx, CFrame.new(at(mid, y, inward * 0.9)), Color3.fromRGB(235, 230, 220))
			end
			for _, s in ipairs({ h[1], mid, h[2] }) do
				box(parent, "Frame", fy, CFrame.new(at(s, (h[3] + h[4]) / 2, inward * 0.9)), Color3.fromRGB(235, 230, 220))
			end
			local sill = alongX and Vector3.new(w + 2, 0.6, 2) or Vector3.new(2, 0.6, w + 2)
			box(parent, "Sill", sill, CFrame.new(at(mid, h[3] - 0.3, inward * 1.5)), DARK_WOOD, Enum.Material.Wood)
			for _, b in ipairs(Builder.garland(parent, at(h[1] - 1, h[4] + 1.2, inward * 1.4), at(h[2] + 1, h[4] + 1.2, inward * 1.4), 9, 1)) do
				table.insert(bulbs, b)
			end
		else
			-- закрытая входная дверь с венком
			local dsize = alongX and Vector3.new(w, 18, 0.8) or Vector3.new(0.8, 18, w)
			box(parent, "Door", dsize, CFrame.new(at(mid, 9, 0)), Color3.fromRGB(140, 35, 35), Enum.Material.Wood)
			local wreath = Util.part({
				Name = "Wreath",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.6, 5, 5),
				CFrame = CFrame.new(at(mid, 12, inward * 0.8)) * (alongX and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()),
				Color = Builder.PINE,
				Material = Enum.Material.Grass,
				Parent = parent,
			})
			box(parent, "Bow", Vector3.new(1.4, 1, 1.4), wreath.CFrame * CFrame.new(0, -2.3, 0), Color3.fromRGB(220, 30, 40))
			box(parent, "Knob", Vector3.new(0.6, 0.6, 0.6), CFrame.new(at(mid + 4, 8, inward * 0.6)), Color3.fromRGB(230, 190, 80), Enum.Material.Metal)
		end
	end
	seg(cur, a1, 0, HH)

	-- плинтус и гирлянда под потолком
	local bsize = alongX and Vector3.new(a1 - a0, 1, 0.6) or Vector3.new(0.6, 1, a1 - a0)
	box(parent, "Baseboard", bsize, CFrame.new(at((a0 + a1) / 2, 0.5, inward * 1.2)), DARK_WOOD, Enum.Material.Wood)
	local step = 20
	local s = a0 + 2
	while s < a1 - 2 do
		local e = math.min(s + step, a1 - 2)
		for _, b in ipairs(Builder.garland(parent, at(s, HH - 3, inward * 1.4), at(e, HH - 3, inward * 1.4), 10, 2)) do
			table.insert(bulbs, b)
		end
		s = e
	end
end

local function fireplace(parent: Instance, bulbs: { BasePart })
	local m = Builder.model("Fireplace", parent)
	local x, z = X0 + WALL_T / 2, 20
	local stone = Color3.fromRGB(135, 125, 120)
	-- выступ камина и труба до потолка
	box(m, "Breast", Vector3.new(4, HH - 14, 14), CFrame.new(x + 2, 14 + (HH - 14) / 2, z), stone, Enum.Material.Slate)
	box(m, "PillarL", Vector3.new(4, 12, 3), CFrame.new(x + 2, 6, z - 6.5), stone, Enum.Material.Slate)
	box(m, "PillarR", Vector3.new(4, 12, 3), CFrame.new(x + 2, 6, z + 6.5), stone, Enum.Material.Slate)
	box(m, "Top", Vector3.new(4, 2, 16), CFrame.new(x + 2, 13, z), stone, Enum.Material.Slate)
	box(m, "Back", Vector3.new(1, 12, 10), CFrame.new(x + 0.5, 6, z), Color3.fromRGB(40, 30, 28), Enum.Material.Slate)
	box(m, "Hearth", Vector3.new(7, 0.6, 18), CFrame.new(x + 3.5, 0.3, z), Color3.fromRGB(110, 100, 95), Enum.Material.Slate)
	box(m, "Mantel", Vector3.new(5.5, 0.8, 19), CFrame.new(x + 2.8, 14.3, z), DARK_WOOD, Enum.Material.Wood)
	-- дрова и огонь
	for k = -1, 1 do
		local log = Util.part({
			Name = "Log",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6, 1, 1),
			CFrame = CFrame.new(x + 2.5, 1.1 + (k == 0 and 0.8 or 0), z + k * 1.1) * CFrame.Angles(0, math.rad(90 + k * 15), 0),
			Color = Color3.fromRGB(90, 55, 30),
			Material = Enum.Material.Wood,
			Parent = m,
		})
		local _ = log
	end
	local flame = box(m, "Flame", Vector3.new(1, 1, 1), CFrame.new(x + 2.5, 2, z), Color3.new(), nil, { Transparency = 1, CanCollide = false })
	Util.new("Fire", { Size = 6, Heat = 9, Color = Color3.fromRGB(255, 120, 30), SecondaryColor = Color3.fromRGB(255, 220, 80), Parent = flame })
	local light = Util.new("PointLight", { Range = 36, Brightness = 2.2, Color = Color3.fromRGB(255, 140, 60), Shadows = true, Parent = flame })
	task.spawn(function()
		local rng = Random.new()
		while flame.Parent do
			light.Brightness = 1.8 + rng:NextNumber() * 0.9
			task.wait(0.12)
		end
	end)
	-- чулки и гирлянда на полке
	for k = -2, 2 do
		local c = (k % 2 == 0) and Color3.fromRGB(210, 30, 40) or Color3.fromRGB(240, 240, 240)
		box(m, "Stocking", Vector3.new(0.6, 2.4, 1.4), CFrame.new(x + 5.2, 12.6, z + k * 3.4), c, Enum.Material.Fabric)
		box(m, "StockingToe", Vector3.new(0.6, 0.9, 1.4), CFrame.new(x + 5.2, 11.6, z + k * 3.4 + 0.8), c, Enum.Material.Fabric)
	end
	for _, b in ipairs(Builder.garland(m, Vector3.new(x + 5.5, 15, z - 9), Vector3.new(x + 5.5, 15, z + 9), 12, 1)) do
		table.insert(bulbs, b)
	end
	box(m, "Clock", Vector3.new(0.8, 2.4, 2.4), CFrame.new(x + 4, 16.2, z), Color3.fromRGB(230, 200, 120), Enum.Material.Metal)
end

local function livingRoom(parent: Instance)
	local m = Builder.model("LivingRoom", parent)
	local red = Color3.fromRGB(165, 35, 40)
	-- ковёр
	box(m, "Rug", Vector3.new(26, 0.1, 30), CFrame.new(-42, 0.05, 20), Color3.fromRGB(130, 30, 35), Enum.Material.Fabric, { CanCollide = false })
	box(m, "RugBorder", Vector3.new(28, 0.08, 32), CFrame.new(-42, 0.04, 20), Color3.fromRGB(225, 185, 90), Enum.Material.Fabric, { CanCollide = false })
	-- диван лицом к камину
	box(m, "SofaSeat", Vector3.new(5, 2.4, 16), CFrame.new(-31, 1.2, 20), red, Enum.Material.Fabric)
	box(m, "SofaBack", Vector3.new(2, 5, 16), CFrame.new(-28.5, 2.5, 20), red, Enum.Material.Fabric)
	for _, dz in ipairs({ -8.5, 8.5 }) do
		box(m, "SofaArm", Vector3.new(6, 3.6, 1.4), CFrame.new(-30, 1.8, 20 + dz), red, Enum.Material.Fabric)
	end
	for _, dz in ipairs({ -4, 0, 4 }) do
		box(m, "Pillow", Vector3.new(1, 2, 2.6), CFrame.new(-29.5, 3.6, 20 + dz) * CFrame.Angles(0, 0, math.rad(-15)), Color3.fromRGB(240, 220, 170), Enum.Material.Fabric)
	end
	-- кресла
	for _, dz in ipairs({ -12, 12 }) do
		local base = CFrame.new(-44, 0, 20 + dz)
		box(m, "ArmchairSeat", Vector3.new(5, 2.4, 5), base * CFrame.new(0, 1.2, 0), Color3.fromRGB(60, 100, 70), Enum.Material.Fabric)
		box(m, "ArmchairBack", Vector3.new(5, 4.5, 1.4), base * CFrame.new(0, 2.6, dz > 0 and 2.6 or -2.6), Color3.fromRGB(60, 100, 70), Enum.Material.Fabric)
	end
	-- журнальный столик с какао
	box(m, "CoffeeTable", Vector3.new(6, 0.5, 8), CFrame.new(-40, 2.2, 20), DARK_WOOD, Enum.Material.Wood)
	box(m, "CoffeeLeg", Vector3.new(4, 2, 6), CFrame.new(-40, 1, 20), Color3.fromRGB(60, 38, 22), Enum.Material.Wood)
	for _, dz in ipairs({ -1.5, 1.5 }) do
		box(m, "Mug", Vector3.new(0.8, 1, 0.8), CFrame.new(-40, 2.95, 20 + dz), Color3.fromRGB(240, 240, 240))
	end
end

local function diningTable(parent: Instance)
	local m = Builder.model("Dining", parent)
	local cx, cz = 38, 32
	box(m, "Table", Vector3.new(10, 0.6, 20), CFrame.new(cx, 3.6, cz), DARK_WOOD, Enum.Material.Wood)
	box(m, "Cloth", Vector3.new(10.6, 0.1, 20.6), CFrame.new(cx, 3.95, cz), Color3.fromRGB(200, 40, 45), Enum.Material.Fabric)
	box(m, "Runner", Vector3.new(3, 0.12, 20.8), CFrame.new(cx, 4.0, cz), Color3.fromRGB(240, 220, 160), Enum.Material.Fabric)
	for _, dx in ipairs({ -4.4, 4.4 }) do
		for _, dz in ipairs({ -9, 9 }) do
			box(m, "Leg", Vector3.new(0.6, 3.3, 0.6), CFrame.new(cx + dx, 1.65, cz + dz), DARK_WOOD, Enum.Material.Wood)
		end
	end
	for k = -2, 2 do
		for _, side in ipairs({ -1, 1 }) do
			local px = cx + side * 7
			box(m, "ChairSeat", Vector3.new(3, 0.5, 3), CFrame.new(px, 2.2, cz + k * 4), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
			box(m, "ChairBack", Vector3.new(0.5, 4, 3), CFrame.new(px + side * 1.3, 4.2, cz + k * 4), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
			box(m, "ChairLeg", Vector3.new(2.4, 2, 2.4), CFrame.new(px, 1, cz + k * 4), Color3.fromRGB(90, 55, 30), Enum.Material.Wood, { Transparency = 0 })
			-- тарелка с печеньем
			local plate = Util.part({
				Name = "Plate",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.15, 2, 2),
				CFrame = CFrame.new(cx + side * 3, 4.1, cz + k * 4) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(245, 245, 250),
				Parent = m,
			})
			Util.part({
				Name = "Cookie",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.25, 1, 1),
				CFrame = plate.CFrame * CFrame.new(0.2, 0, 0),
				Color = Color3.fromRGB(200, 140, 70),
				Parent = m,
			})
		end
	end
	-- пряничный домик
	box(m, "Ginger", Vector3.new(2.4, 1.8, 3), CFrame.new(cx, 4.95, cz), Color3.fromRGB(170, 105, 50))
	for _, s in ipairs({ -1, 1 }) do
		box(m, "GingerRoof", Vector3.new(1.8, 0.3, 3.4), CFrame.new(cx + s * 0.7, 6.1, cz) * CFrame.Angles(0, 0, math.rad(-s * 40)), Color3.fromRGB(250, 250, 255))
	end
	-- свечи
	for _, dz in ipairs({ -6, 6 }) do
		box(m, "Candle", Vector3.new(0.5, 2, 0.5), CFrame.new(cx, 5.05, cz + dz), Color3.fromRGB(245, 240, 230))
		local f = box(m, "CandleFlame", Vector3.new(0.35, 0.6, 0.35), CFrame.new(cx, 6.35, cz + dz), Color3.fromRGB(255, 190, 80), Enum.Material.Neon, { CanCollide = false })
		Util.new("PointLight", { Range = 10, Brightness = 1, Color = WARM, Parent = f })
	end
end

local function bookshelfAndClock(parent: Instance)
	local m = Builder.model("Shelves", parent)
	local x = X1 - WALL_T / 2 - 1
	-- книжный шкаф
	box(m, "ShelfBack", Vector3.new(0.6, 18, 12), CFrame.new(x, 9, -44), DARK_WOOD, Enum.Material.Wood)
	for _, dz in ipairs({ -6, 6 }) do
		box(m, "ShelfSide", Vector3.new(3, 18, 0.6), CFrame.new(x - 1.5, 9, -44 + dz), DARK_WOOD, Enum.Material.Wood)
	end
	for k = 0, 5 do
		box(m, "Shelf", Vector3.new(3, 0.5, 12), CFrame.new(x - 1.5, 0.25 + k * 3.5, -44), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
		if k < 5 then
			for b = 0, 13 do
				local hgt = 2.2 + (b * 7 % 5) * 0.2
				box(m, "Book", Vector3.new(2.2, hgt, 0.7), CFrame.new(x - 1.6, 0.5 + k * 3.5 + hgt / 2, -49.5 + b * 0.82), Builder.LIGHT_COLORS[(b + k) % #Builder.LIGHT_COLORS + 1])
			end
		end
	end
	-- напольные часы
	box(m, "ClockCase", Vector3.new(2.5, 14, 4), CFrame.new(x - 1, 7, 0), Color3.fromRGB(95, 55, 30), Enum.Material.Wood)
	local face = Util.part({
		Name = "ClockFace",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 3, 3),
		CFrame = CFrame.new(x - 2.35, 11.5, 0),
		Color = Color3.fromRGB(250, 240, 210),
		Parent = m,
	})
	box(m, "Hand", Vector3.new(0.1, 1.2, 0.15), face.CFrame * CFrame.new(-0.2, 0.5, 0), Color3.new(0, 0, 0))
	box(m, "Hand", Vector3.new(0.1, 0.15, 0.9), face.CFrame * CFrame.new(-0.2, 0, 0.4), Color3.new(0, 0, 0))
	box(m, "Pendulum", Vector3.new(0.2, 4, 1.4), CFrame.new(x - 2.3, 5, 0), Color3.fromRGB(230, 190, 80), Enum.Material.Metal)
end

local function chandelier(parent: Instance, pos: Vector3, bulbs: { BasePart })
	local m = Builder.model("Chandelier", parent)
	box(m, "Chain", Vector3.new(0.3, HH - pos.Y, 0.3), CFrame.new(pos.X, (HH + pos.Y) / 2, pos.Z), Color3.fromRGB(60, 50, 40), Enum.Material.Metal)
	local ring = Util.part({
		Name = "Ring",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 9, 9),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(200, 160, 70),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	Util.new("PointLight", { Range = 48, Brightness = 1.4, Color = WARM, Shadows = true, Parent = ring })
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local b = Builder.bulb(m, pos + Vector3.new(math.cos(a) * 4.3, 0.8, math.sin(a) * 4.3), 0.8, false)
		b.Color = Color3.fromRGB(255, 220, 150)
		local _ = bulbs
	end
end

local function treeAndTrain(parent: Instance, bulbs: { BasePart })
	local center = Vector3.new(0, 0, 44)
	box(parent, "TreeSkirt", Vector3.new(16, 0.3, 16), CFrame.new(center + Vector3.new(0, 0.15, 0)), Color3.fromRGB(200, 40, 45), Enum.Material.Fabric)
	local _, treeBulbs = Builder.pine(parent, center + Vector3.new(0, 0.3, 0), 30, { name = "BigTree", lights = true, star = true, layers = 5 })
	for _, b in ipairs(treeBulbs) do
		table.insert(bulbs, b)
	end
	-- подарки
	for i = 1, 16 do
		local a = (i / 16) * math.pi * 2
		local r = 9.5 + (i % 3) * 1.2
		Builder.present(parent, center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), 1.4 + (i % 3) * 0.6)
	end
	-- рельсы паровозика вокруг ёлки
	local R = 16
	local track = Builder.model("Track", parent)
	for k = 0, 47 do
		local a = k / 48 * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * R, 0.1, math.sin(a) * R)
		box(track, "Sleeper", Vector3.new(2.8, 0.2, 0.6), CFrame.lookAt(p, center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(90, 60, 35), Enum.Material.Wood, { CanCollide = false })
		for _, rr in ipairs({ R - 0.8, R + 0.8 }) do
			local a2 = (k + 1) / 48 * math.pi * 2
			local p1 = center + Vector3.new(math.cos(a) * rr, 0.3, math.sin(a) * rr)
			local p2 = center + Vector3.new(math.cos(a2) * rr, 0.3, math.sin(a2) * rr)
			box(track, "Rail", Vector3.new(0.2, 0.2, (p2 - p1).Magnitude + 0.05), CFrame.lookAt((p1 + p2) / 2, p2), Color3.fromRGB(150, 150, 160), Enum.Material.Metal, { CanCollide = false })
		end
	end
	-- сам паровозик: клиент двигает модель Train по кругу
	local train = Builder.model("Train", parent)
	train:SetAttribute("CenterX", center.X)
	train:SetAttribute("CenterZ", center.Z)
	train:SetAttribute("Radius", R)
	local cars = {
		{ "Engine", Color3.fromRGB(200, 30, 40) },
		{ "Car1", Color3.fromRGB(40, 140, 70) },
		{ "Car2", Color3.fromRGB(50, 90, 200) },
		{ "Car3", Color3.fromRGB(230, 180, 40) },
	}
	for i, c in ipairs(cars) do
		local car = Builder.model(c[1], train)
		car:SetAttribute("Order", i - 1)
		local body = box(car, "Body", Vector3.new(1.8, 1.6, 3), CFrame.new(0, 1.3, 0), c[2], nil, { CanCollide = false })
		car.PrimaryPart = body
		for _, dz in ipairs({ -1, 1 }) do
			for _, dx in ipairs({ -1, 1 }) do
				Util.part({
					Name = "Wheel",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.3, 0.9, 0.9),
					CFrame = CFrame.new(dx * 0.95, 0.5, dz * 1),
					Color = Color3.fromRGB(30, 30, 30),
					CanCollide = false,
					Parent = car,
				})
			end
		end
		if i == 1 then
			box(car, "Cabin", Vector3.new(1.8, 1.4, 1.2), CFrame.new(0, 2.8, 0.9), c[2], nil, { CanCollide = false })
			box(car, "Chimney", Vector3.new(0.6, 1.2, 0.6), CFrame.new(0, 2.7, -1), Color3.fromRGB(30, 30, 30), nil, { CanCollide = false })
			local smoke = box(car, "Smoke", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 3.4, -1), Color3.new(), nil, { Transparency = 1, CanCollide = false })
			Util.new("Smoke", { Size = 0.6, RiseVelocity = 3, Opacity = 0.15, Color = Color3.fromRGB(230, 230, 230), Parent = smoke })
			box(car, "Lamp", Vector3.new(0.6, 0.6, 0.2), CFrame.new(0, 1.6, -1.55), Color3.fromRGB(255, 230, 150), Enum.Material.Neon, { CanCollide = false })
		else
			box(car, "Load", Vector3.new(1.2, 0.9, 1.6), CFrame.new(0, 2.5, 0), Builder.LIGHT_COLORS[i], nil, { CanCollide = false })
		end
	end
end

local function outside(map: Instance)
	-- снег снаружи, фонари, снеговики, лес и горы видны в окна
	Util.part({
		Name = "Snow",
		Size = Vector3.new(700, 2, 700),
		CFrame = CFrame.new(0, -1.05, 2),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		Parent = map,
	})
	for i = 0, 15 do
		local a = (i / 16) * math.pi * 2
		Builder.lamp(map, Vector3.new(math.cos(a) * 96, 0, 2 + math.sin(a) * 96), 11)
	end
	Builder.snowman(map, Vector3.new(-82, 0, -30), 1.4, math.rad(-90))
	Builder.snowman(map, Vector3.new(82, 0, 20), 1.4, math.rad(90))
	Builder.snowman(map, Vector3.new(-20, 0, 90), 1.2, math.rad(180))
	Builder.forest(map, Vector3.new(0, 0, 2), 105, 230, 110)
	Builder.mountains(Vector3.new(0, 0, 2), 330)
end

function LobbyMap.build(): { PadInfo }
	Builder.clearDefault()
	houseLighting()

	local map = Instance.new("Folder")
	map.Name = "Lobby"
	map.Parent = workspace
	local allBulbs = {}

	-- пол, потолок с балками
	box(map, "Floor", Vector3.new(X1 - X0, 1, Z1 - Z0), CFrame.new((X0 + X1) / 2, -0.5, (Z0 + Z1) / 2), PLANK, Enum.Material.WoodPlanks)
	box(map, "Ceiling", Vector3.new(X1 - X0 + 4, 1, Z1 - Z0 + 4), CFrame.new((X0 + X1) / 2, HH + 0.5, (Z0 + Z1) / 2), Color3.fromRGB(110, 72, 45), Enum.Material.WoodPlanks)
	for z = Z0 + 8, Z1 - 4, 16 do
		box(map, "Beam", Vector3.new(X1 - X0, 2, 2), CFrame.new(0, HH - 1, z), DARK_WOOD, Enum.Material.Wood)
	end
	-- снаружи крыша-сугроб, чтобы дом выглядел домом из окон соседей (и сверху)
	box(map, "RoofSnow", Vector3.new(X1 - X0 + 10, 2, Z1 - Z0 + 10), CFrame.new(0, HH + 2, 2), Builder.SNOW, Enum.Material.Snow)

	-- стены
	local hw = WALL_T / 2
	wall(map, true, Z0 - hw, X0 - WALL_T, X1 + WALL_T, { -38, 38 }, 0, 1, allBulbs) -- южная, с дверью
	wall(map, true, Z1 + hw, X0 - WALL_T, X1 + WALL_T, { -40, -16, 16, 40 }, nil, -1, allBulbs) -- северная
	wall(map, false, X1 + hw, Z0, Z1, { -20, 22, 48 }, nil, -1, allBulbs) -- восточная
	wall(map, false, X0 - hw, Z0, Z1, { -36, -12, 52 }, nil, 1, allBulbs) -- западная (камин на z=20)

	-- баннер над дверью
	Builder.sign(map, CFrame.new(0, 25, Z0 + 0.6) * CFrame.Angles(0, math.pi, 0), Vector2.new(48, 6), "❄ НОВОГОДНИЙ СНЕГОПАД ❄", nil, Color3.fromRGB(150, 30, 40))

	fireplace(map, allBulbs)
	livingRoom(map)
	diningTable(map)
	bookshelfAndClock(map)
	treeAndTrain(map, allBulbs)
	chandelier(map, Vector3.new(-24, 26, -20), allBulbs)
	chandelier(map, Vector3.new(24, 26, -20), allBulbs)
	chandelier(map, Vector3.new(-30, 26, 30), allBulbs)
	chandelier(map, Vector3.new(30, 26, 30), allBulbs)

	-- точка появления у входа
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.2, -48), Vector3.new(0, 0.2, 0))
	spawn.Color = Color3.fromRGB(180, 40, 45)
	spawn.Material = Enum.Material.Fabric
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = map

	-- ячейки для запуска игры
	local pads: { PadInfo } = {}
	local spacing = 24
	local startX = -spacing * (Config.PAD_COUNT - 1) / 2
	for i = 1, Config.PAD_COUNT do
		local center = Vector3.new(startX + (i - 1) * spacing, 0.3, -4)
		local padModel = Builder.model("Pad" .. i, map)
		Builder.disc(padModel, center, Config.PAD_RADIUS * 2 + 1.5, 0.4, 0.45, Color3.fromRGB(30, 40, 70))
		local ring = Builder.disc(padModel, center, Config.PAD_RADIUS * 2 + 2.5, 0.3, 0.35, LobbyMap.FREE_COLOR, Enum.Material.Neon)
		ring.Name = "Ring"
		ring.CanCollide = false
		for _, dx in ipairs({ -Config.PAD_RADIUS - 1, Config.PAD_RADIUS + 1 }) do
			Util.part({
				Name = "Post",
				Size = Vector3.new(1, 11, 1),
				CFrame = CFrame.new(center + Vector3.new(dx, 5.5, 0)),
				Color = Color3.fromRGB(240, 240, 250),
				Parent = padModel,
			})
			for k = 0, 4 do
				Util.part({
					Name = "Stripe",
					Size = Vector3.new(1.08, 0.6, 1.08),
					CFrame = CFrame.new(center + Vector3.new(dx, 1.5 + k * 2, 0)) * CFrame.Angles(0, 0, math.rad(20)),
					Color = Color3.fromRGB(220, 40, 50),
					CanCollide = false,
					Parent = padModel,
				})
			end
		end
		local topBar = Builder.sign(
			padModel,
			CFrame.new(center + Vector3.new(0, 11.5, 0)),
			Vector2.new(Config.PAD_RADIUS * 2 + 3, 3),
			"ЯЧЕЙКА " .. i,
			nil,
			Color3.fromRGB(30, 90, 60)
		)
		for _, b in ipairs(Builder.garland(padModel, center + Vector3.new(-Config.PAD_RADIUS - 1, 10, -0.6), center + Vector3.new(Config.PAD_RADIUS + 1, 10, -0.6), 10, 1.2)) do
			table.insert(allBulbs, b)
		end
		local label = Builder.billboard(topBar, "Свободно", UDim2.fromScale(12, 2.6), Vector3.new(0, 3.2, 0), Color3.fromRGB(180, 255, 200))
		table.insert(pads, { index = i, center = center, ring = ring, label = label })
	end

	outside(map)
	Builder.animateBulbs(allBulbs)
	return pads
end

return LobbyMap
