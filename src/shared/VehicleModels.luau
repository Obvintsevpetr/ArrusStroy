-- Модели машин для уборки снега. Перед машины смотрит в -Z, точка (0,0,0) — где стоит игрок
-- (HumanoidRootPart), земля на y = -3. Отвал впереди, на расстоянии Config.PLOW_FORWARD.
local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local VehicleModels = {}

local GROUND = -3
local DARK = Color3.fromRGB(35, 35, 42)
local GOLD = Color3.fromRGB(255, 205, 60)

local function P(m: Model, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	return Util.part({
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Shape = shape or Enum.PartType.Block,
		Parent = m,
	})
end

local function wheel(m: Model, x: number, z: number, d: number)
	P(m, Vector3.new(1.2, d, d), CFrame.new(x, GROUND + d / 2, z), DARK, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	P(m, Vector3.new(1.3, d * 0.45, d * 0.45), CFrame.new(x, GROUND + d / 2, z), Color3.fromRGB(200, 200, 210), Enum.Material.Metal, Enum.PartType.Cylinder)
end

local function track(m: Model, x: number, z0: number, z1: number, h: number)
	P(m, Vector3.new(1.6, h, z1 - z0), CFrame.new(x, GROUND + h / 2, (z0 + z1) / 2), DARK, Enum.Material.Slate)
end

-- Отвал (снежный нож) на всю ширину очистки.
local function blade(m: Model, w: number, color: Color3, material: Enum.Material?)
	local z = -Config.PLOW_FORWARD
	P(m, Vector3.new(w, 2, 0.5), CFrame.new(0, GROUND + 1.05, z) * CFrame.Angles(math.rad(-12), 0, 0), color, material or Enum.Material.Metal)
	P(m, Vector3.new(w, 0.25, 0.7), CFrame.new(0, GROUND + 0.15, z + 0.1), Color3.fromRGB(60, 60, 66), Enum.Material.Metal)
	-- штанги от отвала к машине
	for _, x in ipairs({ -1.5, 1.5 }) do
		P(m, Vector3.new(0.4, 0.4, 3.2), CFrame.new(x, GROUND + 1.3, z + 1.8), Color3.fromRGB(70, 70, 78), Enum.Material.Metal)
	end
end

local function eyes(m: Model, cf: CFrame, spread: number, size: number)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(size, size, size), cf * CFrame.new(s * spread, 0, 0), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		P(m, Vector3.new(size * 0.5, size * 0.5, size * 0.5), cf * CFrame.new(s * spread, 0, -size * 0.35), Color3.fromRGB(20, 20, 30), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
end

local BUILD = {}

-- 1. Оранжевый трактор с кабиной и мигалкой
BUILD[1] = function(m: Model, v)
	P(m, Vector3.new(5, 2.2, 8), CFrame.new(0, GROUND + 2.2, 0.5), v.Color)
	P(m, Vector3.new(4.6, 1.6, 3), CFrame.new(0, GROUND + 3.9, -2.2), v.Color) -- капот
	-- кабина-рамка вокруг водителя
	for _, x in ipairs({ -2.3, 2.3 }) do
		for _, z in ipairs({ -1, 2.4 }) do
			P(m, Vector3.new(0.3, 4, 0.3), CFrame.new(x, GROUND + 5.3, z), DARK)
		end
	end
	P(m, Vector3.new(5, 0.3, 3.8), CFrame.new(0, GROUND + 7.4, 0.7), v.Color)
	local light = P(m, Vector3.new(0.8, 0.5, 0.8), CFrame.new(0, GROUND + 7.8, 0.7), v.Accent, Enum.Material.Neon)
	light.Name = "Beacon"
	wheel(m, -2.9, -2.4, 2.4)
	wheel(m, 2.9, -2.4, 2.4)
	wheel(m, -2.9, 3, 3.2)
	wheel(m, 2.9, 3, 3.2)
	blade(m, v.Width, v.Accent)
end

-- 2. Снегоход-йети: белый мех, лыжи, глаза и рожки
BUILD[2] = function(m: Model, v)
	P(m, Vector3.new(6, 2.6, 9), CFrame.new(0, GROUND + 2.2, 0.5), v.Color, Enum.Material.Fabric)
	P(m, Vector3.new(5, 2.6, 3.4), CFrame.new(0, GROUND + 3.6, -3), v.Color, Enum.Material.Fabric)
	P(m, Vector3.new(4.4, 1.8, 0.4), CFrame.new(0, GROUND + 3.4, -4.75), v.Accent) -- морда
	eyes(m, CFrame.new(0, GROUND + 4.4, -4.8), 1.1, 0.9)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.5, 1.6, 0.5), CFrame.new(s * 2, GROUND + 5.3, -3.2) * CFrame.Angles(0, 0, s * math.rad(-25)), Color3.fromRGB(230, 220, 190))
		P(m, Vector3.new(0.5, 0.3, 11), CFrame.new(s * 2.4, GROUND + 0.15, 0) , v.Accent, Enum.Material.Metal) -- лыжа
	end
	track(m, 0, -1, 4.5, 1.2)
	blade(m, v.Width, v.Accent)
end

-- 3. Ледяной вездеход на гусеницах
BUILD[3] = function(m: Model, v)
	P(m, Vector3.new(7, 2.4, 10), CFrame.new(0, GROUND + 2.6, 0.8), v.Color, Enum.Material.Ice)
	local cab = P(m, Vector3.new(6, 0.3, 5), CFrame.new(0, GROUND + 7.6, 1), v.Accent, Enum.Material.Ice)
	cab.Transparency = 0.2
	for _, x in ipairs({ -2.9, 2.9 }) do
		for _, z in ipairs({ -1.4, 3.4 }) do
			P(m, Vector3.new(0.4, 3.8, 0.4), CFrame.new(x, GROUND + 5.7, z), v.Accent, Enum.Material.Ice)
		end
	end
	-- ледяные кристаллы на крыше
	for k, x in ipairs({ -1.8, 0, 1.8 }) do
		local c = P(m, Vector3.new(0.8, 1.6 + (k % 2) * 0.8, 0.8), CFrame.new(x, GROUND + 8.6, 1) * CFrame.Angles(0, math.rad(45), math.rad(10 * (k - 2))), Color3.fromRGB(150, 230, 255), Enum.Material.Glass)
		c.Transparency = 0.25
	end
	track(m, -3.8, -3.5, 5.5, 2.2)
	track(m, 3.8, -3.5, 5.5, 2.2)
	blade(m, v.Width, Color3.fromRGB(200, 240, 255), Enum.Material.Ice)
end

-- 4. Трактор, в котором сидит огромный йети
BUILD[4] = function(m: Model, v)
	P(m, Vector3.new(8, 2.6, 11), CFrame.new(0, GROUND + 2.8, 1), v.Color)
	P(m, Vector3.new(7, 2, 3.5), CFrame.new(0, GROUND + 4.6, -3), v.Color)
	-- йети за спиной водителя
	local fur = v.Accent
	P(m, Vector3.new(6, 5, 3.5), CFrame.new(0, GROUND + 7, 4.2), fur, Enum.Material.Fabric)
	P(m, Vector3.new(4.2, 3.4, 3.2), CFrame.new(0, GROUND + 11, 4.2), fur, Enum.Material.Fabric)
	P(m, Vector3.new(2.8, 1.6, 0.4), CFrame.new(0, GROUND + 10.6, 2.6), Color3.fromRGB(120, 170, 220))
	eyes(m, CFrame.new(0, GROUND + 11.6, 2.55), 0.8, 0.7)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1.6, 5, 1.6), CFrame.new(s * 3.6, GROUND + 7.6, 2.4) * CFrame.Angles(math.rad(-50), 0, 0), fur, Enum.Material.Fabric)
	end
	wheel(m, -4.5, -2.5, 3.4)
	wheel(m, 4.5, -2.5, 3.4)
	wheel(m, -4.5, 4.2, 4.4)
	wheel(m, 4.5, 4.2, 4.4)
	blade(m, v.Width, Color3.fromRGB(240, 245, 255))
end

-- 5. Сани Деда Мороза: красные с золотом, полозья-завитки, мешок подарков
BUILD[5] = function(m: Model, v)
	P(m, Vector3.new(8, 2.8, 12), CFrame.new(0, GROUND + 3, 1.5), v.Color, Enum.Material.SmoothPlastic)
	P(m, Vector3.new(8.4, 0.5, 12.4), CFrame.new(0, GROUND + 4.5, 1.5), v.Accent, Enum.Material.Metal)
	P(m, Vector3.new(8, 4, 1), CFrame.new(0, GROUND + 6.4, 7), v.Color) -- высокая спинка
	P(m, Vector3.new(8.4, 0.5, 1.3), CFrame.new(0, GROUND + 8.5, 7), v.Accent, Enum.Material.Metal)
	P(m, Vector3.new(7, 2.6, 2), CFrame.new(0, GROUND + 4.8, -4.2) * CFrame.Angles(math.rad(-25), 0, 0), v.Color)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.6, 0.6, 14), CFrame.new(s * 3.6, GROUND + 0.4, 1), v.Accent, Enum.Material.Metal)
		P(m, Vector3.new(0.6, 3, 0.6), CFrame.new(s * 3.6, GROUND + 1.5, -6.2) * CFrame.Angles(math.rad(-30), 0, 0), v.Accent, Enum.Material.Metal)
		for _, z in ipairs({ -3, 5 }) do
			P(m, Vector3.new(0.4, 1.8, 0.4), CFrame.new(s * 3.6, GROUND + 1.5, z), v.Accent, Enum.Material.Metal)
		end
	end
	-- мешок с подарками
	P(m, Vector3.new(4.5, 4.5, 4), CFrame.new(0, GROUND + 7.2, 4.4), Color3.fromRGB(150, 100, 60), Enum.Material.Fabric, Enum.PartType.Ball)
	for k, c in ipairs({ Color3.fromRGB(60, 180, 90), Color3.fromRGB(80, 140, 240), GOLD }) do
		P(m, Vector3.new(1.4, 1.4, 1.4), CFrame.new(-2 + k * 1.3, GROUND + 9.3, 4.4) * CFrame.Angles(0, k, 0), c)
	end
	local star = P(m, Vector3.new(1, 1, 1), CFrame.new(0, GROUND + 9.6, 7.2), GOLD, Enum.Material.Neon, Enum.PartType.Ball)
	star.Name = "Beacon"
	blade(m, v.Width, GOLD)
end

-- Построить модель. anchored = true для витрины в салоне, false — для езды (приварится к игроку).
function VehicleModels.build(id: number, anchored: boolean): Model
	local v = Config.Vehicles[id]
	local m = Instance.new("Model")
	m.Name = "Vehicle_" .. id
	local root = P(m, Vector3.new(1, 1, 1), CFrame.new(), v.Color)
	root.Name = "Root"
	root.Transparency = 1
	m.PrimaryPart = root
	BUILD[id](m, v)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = anchored
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CastShadow = anchored
		end
	end
	return m
end

return VehicleModels
