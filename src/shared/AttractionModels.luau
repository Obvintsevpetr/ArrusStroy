-- Развлечения, которые игрок ставит возле базы после прохождения финальной миссии.
-- Модель стоит на земле в точке (0,0,0), перед смотрит в -Z. Вращающаяся часть — модель "Rotor"
-- (атрибуты Mode = "spin"/"swing", Axis = "Y"/"Z"/"X", Speed), её крутят игроки у себя.
-- Деталь "Bouncer" подбрасывает игрока (батут), "FireworkFountain" — пускает салют.
local Util = require(script.Parent.Util)
local Builder = require(script.Parent.Builder)

local AttractionModels = {}

local RED = Color3.fromRGB(210, 40, 50)
local WHITE = Color3.fromRGB(245, 245, 250)
local GOLD = Color3.fromRGB(255, 205, 60)
local WOOD = Color3.fromRGB(130, 85, 50)
local BLUE = Color3.fromRGB(70, 140, 230)
local METAL = Color3.fromRGB(160, 165, 175)

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	return Util.part({
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Shape = shape or Enum.PartType.Block,
		Parent = parent,
	})
end

local function cyl(parent: Instance, height: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	-- вертикальный цилиндр (у Roblox ось цилиндра — X)
	return P(parent, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, Enum.PartType.Cylinder)
end

local function rotor(m: Model, hub: CFrame, mode: string, axis: string, speed: number): Model
	local r = Instance.new("Model")
	r.Name = "Rotor"
	r:SetAttribute("Mode", mode)
	r:SetAttribute("Axis", axis)
	r:SetAttribute("Speed", speed)
	r.Parent = m
	local h = Util.part({ Name = "Hub", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = hub, Transparency = 1, CanCollide = false, CanQuery = false, Parent = r })
	r.PrimaryPart = h
	return r
end

local ghost = false
local function animate(bulbs: { BasePart })
	if not ghost then
		Builder.animateBulbs(bulbs)
	end
end

local BUILD: { [string]: (Model) -> () } = {}

-- 🎠 Карусель
BUILD.carousel = function(m)
	cyl(m, 1, 26, CFrame.new(0, 0.5, 0), Color3.fromRGB(120, 60, 50), Enum.Material.WoodPlanks)
	cyl(m, 16, 1.6, CFrame.new(0, 8, 0), GOLD, Enum.Material.Metal)
	local r = rotor(m, CFrame.new(0, 0, 0), "spin", "Y", 0.6)
	cyl(r, 0.6, 24, CFrame.new(0, 1.3, 0), Color3.fromRGB(240, 220, 180), Enum.Material.WoodPlanks)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local pos = Vector3.new(math.cos(a) * 8.5, 0, math.sin(a) * 8.5)
		local face = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
		cyl(r, 13, 0.4, face * CFrame.new(0, 8, 0), GOLD, Enum.Material.Metal)
		local color = Builder.LIGHT_COLORS[k % #Builder.LIGHT_COLORS + 1]
		P(r, Vector3.new(1.4, 1.8, 3.6), face * CFrame.new(0, 4.4, 0), color)
		P(r, Vector3.new(1.2, 2, 1.2), face * CFrame.new(0, 5.6, -1.8) * CFrame.Angles(math.rad(-20), 0, 0), color)
	end
	-- крыша-шатёр с огоньками
	for k = 0, 3 do
		local d = 28 - k * 7
		cyl(r, 1.2, d, CFrame.new(0, 14.6 + k * 1.2, 0), k % 2 == 0 and RED or WHITE, Enum.Material.Fabric)
	end
	P(r, Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 19.6, 0), GOLD, Enum.Material.Neon, Enum.PartType.Ball)
	local bulbs = {}
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		table.insert(bulbs, Builder.bulb(r, Vector3.new(math.cos(a) * 13.6, 14, math.sin(a) * 13.6), 0.7, k % 4 == 0))
	end
	animate(bulbs)
end

-- 🎡 Колесо обозрения
BUILD.ferris = function(m)
	local H = 26
	for _, z in ipairs({ -3, 3 }) do
		for _, s in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1, H + 2, 1), CFrame.new(s * 6, H / 2, z) * CFrame.Angles(0, 0, s * math.rad(-14)), METAL, Enum.Material.Metal)
		end
	end
	P(m, Vector3.new(16, 1, 9), CFrame.new(0, 0.5, 0), Color3.fromRGB(90, 90, 100), Enum.Material.Concrete)
	local hub = CFrame.new(0, H, 0)
	P(m, Vector3.new(1.4, 1.4, 8), hub, GOLD, Enum.Material.Metal)
	local r = rotor(m, hub, "spin", "Z", 0.22)
	local R = 18
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		for _, z in ipairs({ -2.6, 2.6 }) do
			P(r, Vector3.new(0.4, R, 0.4), hub * CFrame.Angles(0, 0, a) * CFrame.new(0, R / 2, z), WHITE, Enum.Material.Metal)
			local seg = 2 * math.pi * R / 16 + 0.4
			local neon = P(r, Vector3.new(seg, 0.5, 0.5), hub * CFrame.Angles(0, 0, a) * CFrame.new(0, R, z), Builder.LIGHT_COLORS[k % #Builder.LIGHT_COLORS + 1], Enum.Material.Neon)
			neon.CanCollide = false
		end
		if k % 2 == 0 then
			local cabin = hub * CFrame.Angles(0, 0, a) * CFrame.new(0, R, 0)
			P(r, Vector3.new(3.4, 3, 3.4), CFrame.new(cabin.Position - Vector3.new(0, 2, 0)), Builder.LIGHT_COLORS[(k // 2) % #Builder.LIGHT_COLORS + 1]).Name = "Cabin"
		end
	end
end

-- 🤸 Батут
BUILD.trampoline = function(m)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		P(m, Vector3.new(0.6, 3, 0.6), CFrame.new(math.cos(a) * 7, 1.5, math.sin(a) * 7), METAL, Enum.Material.Metal)
		P(m, Vector3.new(5.6, 0.8, 1.2), CFrame.new(math.cos(a) * 7.2, 3.2, math.sin(a) * 7.2) * CFrame.Angles(0, -a + math.pi / 2, 0), BLUE)
	end
	local mat = cyl(m, 0.4, 13, CFrame.new(0, 3, 0), Color3.fromRGB(30, 30, 40), Enum.Material.Fabric)
	mat.Name = "Bouncer"
	local glow = cyl(m, 0.1, 6, CFrame.new(0, 3.25, 0), Color3.fromRGB(80, 200, 255), Enum.Material.Neon)
	glow.CanCollide = false
	-- ступенька
	P(m, Vector3.new(3, 1.6, 2), CFrame.new(0, 0.8, 8.4), WOOD, Enum.Material.WoodPlanks)
end

local function wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

-- 🛝 Ледяная горка: лестница на башню и скат вперёд
BUILD.slide = function(m)
	local H = 14
	P(m, Vector3.new(8, 1, 8), CFrame.new(0, H, 6), Color3.fromRGB(200, 230, 255), Enum.Material.Ice)
	for _, x in ipairs({ -3.6, 3.6 }) do
		for _, z in ipairs({ 2.4, 9.6 }) do
			P(m, Vector3.new(0.8, H, 0.8), CFrame.new(x, H / 2, z), WOOD, Enum.Material.Wood)
		end
	end
	-- ступеньки сзади
	for k = 1, 14 do
		P(m, Vector3.new(5, 1, 1.6), CFrame.new(0, k - 0.5, 10 + (15 - k) * 1.2), WOOD, Enum.Material.WoodPlanks)
	end
	-- скат: клин высотой H, длиной 34, низ впереди (-Z)
	wedge(m, Vector3.new(7, H, 34), CFrame.new(0, H / 2, 2 - 17) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(170, 220, 255), Enum.Material.Ice)
	for _, x in ipairs({ -3.8, 3.8 }) do
		wedge(m, Vector3.new(0.6, H + 1.4, 34), CFrame.new(x, (H + 1.4) / 2, 2 - 17) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(80, 160, 230), Enum.Material.SmoothPlastic)
	end
	local flag = P(m, Vector3.new(0.3, 4, 0.3), CFrame.new(3.6, H + 2.5, 9.6), WOOD)
	P(m, Vector3.new(0.1, 1.4, 2.4), flag.CFrame * CFrame.new(0, 1.2, -1.2), RED)
end

-- 🏰 Снежная крепость
BUILD.fort = function(m)
	local S = 22
	for k = 0, 3 do
		local a = k * math.pi / 2
		local face = CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -S / 2)
		local front = k == 0
		if front then
			for _, x in ipairs({ -7, 7 }) do
				P(m, Vector3.new(8, 6, 2), face * CFrame.new(x, 3, 0), Builder.SNOW, Enum.Material.Snow)
			end
		else
			P(m, Vector3.new(S, 6, 2), face * CFrame.new(0, 3, 0), Builder.SNOW, Enum.Material.Snow)
		end
		for x = -S / 2 + 1, S / 2 - 1, 4 do
			if not front or math.abs(x) > 3 then
				P(m, Vector3.new(2, 1.6, 2), face * CFrame.new(x, 6.8, 0), Builder.SNOW, Enum.Material.Snow)
			end
		end
	end
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			cyl(m, 10, 5, CFrame.new(x * S / 2, 5, z * S / 2), Color3.fromRGB(230, 240, 255), Enum.Material.Snow)
			cyl(m, 1, 6, CFrame.new(x * S / 2, 10.5, z * S / 2), Color3.fromRGB(200, 225, 255), Enum.Material.Ice)
		end
	end
	local pole = P(m, Vector3.new(0.3, 6, 0.3), CFrame.new(S / 2, 14, -S / 2), WOOD)
	P(m, Vector3.new(0.1, 1.8, 3), pole.CFrame * CFrame.new(0, 2, -1.5), BLUE)
	-- кучка снежков
	for k = 1, 6 do
		Builder.ball(m, Vector3.new(-4 + (k % 3) * 1.4, 0.7 + (k > 3 and 1 or 0), 2 + (k % 2)), 1.2, Builder.SNOW, Enum.Material.Snow)
	end
end

-- 🎄 Ёлка с огнями
BUILD.tree = function(m)
	local _, bulbs = Builder.pine(m, Vector3.zero, 30, { lights = true, star = true, layers = 5 })
	animate(bulbs)
	for k = 1, 5 do
		local a = k * 1.25
		Builder.present(m, Vector3.new(math.cos(a) * 7, 0, math.sin(a) * 7), 1.4 + (k % 2) * 0.8)
	end
end

-- ☃ Семья снеговиков
BUILD.snowmen = function(m)
	Builder.snowman(m, Vector3.new(0, 0, 0), 1.6, math.pi)
	Builder.snowman(m, Vector3.new(-6, 0, 1), 1.1, math.pi + 0.3)
	Builder.snowman(m, Vector3.new(5, 0, 1), 0.7, math.pi - 0.3)
end

-- 🪢 Качели
BUILD.swings = function(m)
	for _, x in ipairs({ -7, 7 }) do
		for _, z in ipairs({ -2, 2 }) do
			P(m, Vector3.new(0.6, 10.6, 0.6), CFrame.new(x, 5, z * 0.6) * CFrame.Angles(math.rad(z * 5), 0, 0), WOOD, Enum.Material.Wood)
		end
	end
	local top = CFrame.new(0, 10, 0)
	P(m, Vector3.new(15, 0.8, 0.8), top, WOOD, Enum.Material.Wood)
	for i, x in ipairs({ -3.5, 3.5 }) do
		local r = rotor(m, top * CFrame.new(x, 0, 0), "swing", "X", 1.6 + i * 0.2)
		for _, dx in ipairs({ -1.2, 1.2 }) do
			P(r, Vector3.new(0.15, 7.5, 0.15), top * CFrame.new(x + dx, -3.75, 0), METAL, Enum.Material.Metal)
		end
		P(r, Vector3.new(3, 0.4, 1.6), top * CFrame.new(x, -7.6, 0), i == 1 and RED or BLUE)
	end
end

-- 🎆 Салютная установка
BUILD.fireworks = function(m)
	P(m, Vector3.new(6, 2, 6), CFrame.new(0, 1, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local tube = cyl(m, 3, 1, CFrame.new(math.cos(a) * 1.8, 3.2, math.sin(a) * 1.8) * CFrame.Angles(math.cos(a) * 0.2, 0, math.sin(a) * 0.2), Builder.LIGHT_COLORS[k % #Builder.LIGHT_COLORS + 1])
		tube.Material = Enum.Material.SmoothPlastic
	end
	local core = P(m, Vector3.new(1, 1, 1), CFrame.new(0, 4, 0), GOLD, Enum.Material.Neon, Enum.PartType.Ball)
	core.Name = "FireworkFountain"
	Util.new("PointLight", { Range = 12, Brightness = 1, Color = GOLD, Parent = core })
end

-- ⛸ Каток
BUILD.rink = function(m)
	cyl(m, 0.3, 34, CFrame.new(0, 0.15, 0), Color3.fromRGB(170, 215, 245), Enum.Material.Ice)
	local bulbs = {}
	for k = 0, 19 do
		local a = k / 20 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 17.6, 0, math.sin(a) * 17.6)
		if k ~= 15 then -- проход
			P(m, Vector3.new(5.6, 1.4, 0.5), CFrame.lookAt(p + Vector3.new(0, 0.7, 0), Vector3.new(0, 0.7, 0)), WHITE, Enum.Material.WoodPlanks)
		end
		if k % 2 == 0 then
			P(m, Vector3.new(0.3, 5, 0.3), CFrame.new(p + Vector3.new(0, 2.5, 0)), METAL, Enum.Material.Metal)
			table.insert(bulbs, Builder.bulb(m, p + Vector3.new(0, 5.2, 0), 0.7, k % 4 == 0))
		end
	end
	animate(bulbs)
end

-- ☕ Ларёк с какао
BUILD.cocoa = function(m)
	P(m, Vector3.new(10, 4, 4), CFrame.new(0, 2, 0), WOOD, Enum.Material.WoodPlanks)
	for _, x in ipairs({ -4.6, 4.6 }) do
		P(m, Vector3.new(0.5, 9, 0.5), CFrame.new(x, 4.5, 1.6), WOOD)
	end
	for k = 0, 4 do
		P(m, Vector3.new(2.2, 0.4, 6), CFrame.new(-4.4 + k * 2.2, 9, -0.6) * CFrame.Angles(math.rad(14), 0, 0), k % 2 == 0 and Color3.fromRGB(120, 70, 40) or WHITE)
	end
	for k = 0, 2 do
		local cup = cyl(m, 1, 1, CFrame.new(-2 + k * 2, 4.5, -1.2), WHITE)
		Util.new("Smoke", { Color = Color3.fromRGB(240, 240, 240), Opacity = 0.08, RiseVelocity = 2, Size = 0.4, Parent = cup })
	end
	local lamp = P(m, Vector3.new(1, 1, 1), CFrame.new(0, 8, 0.5), Color3.fromRGB(255, 210, 140), Enum.Material.Neon, Enum.PartType.Ball)
	Util.new("PointLight", { Range = 16, Brightness = 1.2, Color = Color3.fromRGB(255, 200, 130), Parent = lamp })
	Builder.sign(m, CFrame.new(0, 6.3, -2.2), Vector2.new(8, 1.6), "☕ Горячее какао", nil, Color3.fromRGB(110, 60, 35))
end

-- isGhost = true — полупрозрачный образец для выбора места (без мигающих гирлянд)
function AttractionModels.build(key: string, isGhost: boolean?): Model?
	local fn = BUILD[key]
	if not fn then
		return nil
	end
	ghost = isGhost == true
	local m = Instance.new("Model")
	m.Name = "Attraction_" .. key
	local base = Util.part({ Name = "Base", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(), Transparency = 1, CanCollide = false, CanQuery = false, Parent = m })
	m.PrimaryPart = base
	fn(m)
	ghost = false
	return m
end

return AttractionModels
