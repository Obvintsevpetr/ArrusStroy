-- Строит подготовительный центр в горах: база с шале, точка продажи снежков,
-- магазин, таблички зон, большая ёлка на площади, фонари, лес и горы.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Builder = require(Shared.Builder)

local GameMap = {}

export type MapInfo = {
	folder: Folder,
	sellPad: BasePart,
	shop: BasePart,
}

local SELL_POS = Vector3.new(-20, 0, 14)
local SHOP_POS = Vector3.new(20, 0, 14)

-- Шале: стены, двускатная крыша, труба, окна, гирлянда по краю крыши.
local function buildChalet(parent: Instance, center: Vector3, bulbs: { BasePart })
	local m = Builder.model("Chalet", parent)
	local W, D, H = 34, 22, 12
	local wallColor = Color3.fromRGB(125, 80, 50)
	local function wall(size: Vector3, offset: Vector3)
		Util.part({
			Name = "Wall",
			Size = size,
			CFrame = CFrame.new(center + offset),
			Color = wallColor,
			Material = Enum.Material.WoodPlanks,
			Parent = m,
		})
	end
	Util.part({
		Name = "Floor",
		Size = Vector3.new(W, 1, D),
		CFrame = CFrame.new(center + Vector3.new(0, 0.5, 0)),
		Color = Color3.fromRGB(150, 105, 70),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	wall(Vector3.new(W, H, 1), Vector3.new(0, H / 2 + 1, -D / 2)) -- задняя
	wall(Vector3.new(1, H, D), Vector3.new(-W / 2, H / 2 + 1, 0)) -- левая
	wall(Vector3.new(1, H, D), Vector3.new(W / 2, H / 2 + 1, 0)) -- правая
	-- передняя стена с проёмом для двери
	local doorW = 8
	local side = (W - doorW) / 2
	wall(Vector3.new(side, H, 1), Vector3.new(-(doorW / 2 + side / 2), H / 2 + 1, D / 2))
	wall(Vector3.new(side, H, 1), Vector3.new(doorW / 2 + side / 2, H / 2 + 1, D / 2))
	wall(Vector3.new(doorW, H - 8, 1), Vector3.new(0, 1 + 8 + (H - 8) / 2, D / 2))

	-- светящиеся окна
	for _, x in ipairs({ -11, 11 }) do
		Util.part({
			Name = "Window",
			Size = Vector3.new(5, 4, 0.3),
			CFrame = CFrame.new(center + Vector3.new(x, 7, D / 2 + 0.55)),
			Color = Color3.fromRGB(255, 200, 120),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = m,
		})
	end

	-- двускатная крыша
	local angle = math.rad(28)
	local half = D / 2 + 2
	local slab = half / math.cos(angle)
	local rise = math.tan(angle) * half
	local wallTop = H + 1
	for _, sign in ipairs({ 1, -1 }) do
		local roof = Util.part({
			Name = "Roof",
			Size = Vector3.new(W + 4, 1, slab),
			CFrame = CFrame.new(center + Vector3.new(0, wallTop + rise / 2, sign * half / 2)) * CFrame.Angles(sign * angle, 0, 0),
			Color = Color3.fromRGB(150, 35, 40),
			Parent = m,
		})
		-- снег на крыше
		Util.part({
			Name = "RoofSnow",
			Size = Vector3.new(W + 4.2, 0.6, slab * 0.9),
			CFrame = roof.CFrame * CFrame.new(0, 0.75, 0),
			Color = Builder.SNOW,
			Material = Enum.Material.Snow,
			CanCollide = false,
			Parent = m,
		})
		-- гирлянда вдоль нижнего края крыши
		local edgeZ = sign * (half - 0.5)
		local garland = Builder.garland(
			m,
			center + Vector3.new(-W / 2 - 1, wallTop - 0.6, edgeZ),
			center + Vector3.new(W / 2 + 1, wallTop - 0.6, edgeZ),
			22,
			0.8
		)
		for _, b in ipairs(garland) do
			table.insert(bulbs, b)
		end
	end
	-- фронтоны (треугольники) — ступеньками
	for _, z in ipairs({ -D / 2, D / 2 }) do
		for step = 1, 4 do
			local width = W * (1 - step / 4.6)
			Util.part({
				Name = "Gable",
				Size = Vector3.new(width, rise / 4, 1),
				CFrame = CFrame.new(center + Vector3.new(0, wallTop + (step - 0.5) * rise / 4, z)),
				Color = wallColor,
				Material = Enum.Material.WoodPlanks,
				Parent = m,
			})
		end
	end
	Util.part({
		Name = "Chimney",
		Size = Vector3.new(3, 8, 3),
		CFrame = CFrame.new(center + Vector3.new(9, wallTop + rise, -3)),
		Color = Color3.fromRGB(120, 60, 50),
		Material = Enum.Material.Brick,
		Parent = m,
	})
	-- тёплый свет внутри
	local lamp = Util.part({
		Name = "InnerLight",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(center + Vector3.new(0, 9, 0)),
		Transparency = 1,
		CanCollide = false,
		Parent = m,
	})
	Util.new("PointLight", { Range = 30, Brightness = 1.5, Color = Color3.fromRGB(255, 190, 120), Parent = lamp })
	return m
end

local function zoneCenter(zone): Vector3
	return Vector3.new(zone.X0 + zone.NX * Config.SQ / 2, 0, zone.Z0 + zone.NZ * Config.SQ / 2)
end

local function insideAnyZone(pos: Vector3, margin: number): boolean
	for _, zone in ipairs(Config.Zones) do
		local hx = zone.NX * Config.SQ / 2 + margin
		local hz = zone.NZ * Config.SQ / 2 + margin
		local c = zoneCenter(zone)
		if math.abs(pos.X - c.X) < hx and math.abs(pos.Z - c.Z) < hz then
			return true
		end
	end
	return false
end

function GameMap.build(): MapInfo
	Builder.clearDefault()
	Builder.winterLighting(17.4)

	local folder = Instance.new("Folder")
	folder.Name = "Map"
	folder.Parent = workspace
	local bulbs: { BasePart } = {}

	Util.part({
		Name = "Ground",
		Size = Vector3.new(1000, 2, 1000),
		CFrame = CFrame.new(0, -1, 100),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		Parent = folder,
	})

	-- База
	Util.part({
		Name = "BasePlatform",
		Size = Vector3.new(70, 1, 66),
		CFrame = CFrame.new(0, -0.3, 0),
		Color = Color3.fromRGB(140, 130, 125),
		Material = Enum.Material.Pavement,
		Parent = folder,
	})
	buildChalet(folder, Vector3.new(0, 0.2, -18), bulbs)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "BaseSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.3, 10), Vector3.new(0, 0.3, 40))
	spawn.Color = Color3.fromRGB(200, 60, 60)
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = folder

	-- Точка продажи снежков
	local sellPad = Builder.disc(folder, SELL_POS, 13, 0.5, 0.5, Color3.fromRGB(60, 170, 255), Enum.Material.Neon)
	sellPad.Name = "SellPad"
	sellPad.CanCollide = false
	Builder.billboard(sellPad, "❄ ПРОДАТЬ СНЕЖКИ ❄", UDim2.fromOffset(300, 60), Vector3.new(0, 7, 0), Color3.fromRGB(170, 230, 255))
	Util.new("PointLight", { Range = 16, Brightness = 1.5, Color = Color3.fromRGB(80, 180, 255), Parent = sellPad })
	-- большой сугроб-приёмник рядом
	Builder.ball(folder, SELL_POS + Vector3.new(-8, 1.5, -3), 7, Builder.SNOW, Enum.Material.Snow)

	-- Магазин
	local shopModel = Builder.model("Shop", folder)
	local counter = Util.part({
		Name = "ShopCounter",
		Size = Vector3.new(12, 4, 4),
		CFrame = CFrame.new(SHOP_POS + Vector3.new(0, 2.2, 0)),
		Color = Color3.fromRGB(140, 90, 55),
		Material = Enum.Material.WoodPlanks,
		Parent = shopModel,
	})
	for _, dx in ipairs({ -5.5, 5.5 }) do
		Util.part({
			Name = "Pole",
			Size = Vector3.new(0.6, 10, 0.6),
			CFrame = CFrame.new(SHOP_POS + Vector3.new(dx, 5, -1.5)),
			Color = Builder.WOOD,
			Parent = shopModel,
		})
	end
	-- полосатый навес
	for k = 0, 5 do
		Util.part({
			Name = "Awning",
			Size = Vector3.new(2.2, 0.4, 6),
			CFrame = CFrame.new(SHOP_POS + Vector3.new(-5.5 + k * 2.2, 10, 0)) * CFrame.Angles(math.rad(12), 0, 0),
			Color = (k % 2 == 0) and Color3.fromRGB(220, 40, 50) or Color3.fromRGB(245, 245, 245),
			Parent = shopModel,
		})
	end
	Builder.billboard(counter, "🛒 МАГАЗИН", UDim2.fromOffset(240, 56), Vector3.new(0, 10, 0), Color3.fromRGB(255, 220, 120))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = "Открыть магазин"
	prompt.ObjectText = "Лопаты и сумки"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter

	-- Таблички зон
	for i, zone in ipairs(Config.Zones) do
		local pos = zone.Sign
		Util.part({
			Name = "SignPost",
			Size = Vector3.new(0.6, 7, 0.6),
			CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0)),
			Color = Builder.WOOD,
			Parent = folder,
		})
		Builder.sign(
			folder,
			CFrame.new(pos + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, zone.SignYaw or 0, 0),
			Vector2.new(16, 3.2),
			("%d. %s • %d квадратов"):format(i, zone.Name, zone.NX * zone.NZ),
			nil,
			Color3.fromRGB(30, 80, 60)
		)
	end

	-- Большая ёлка в центре площади (зона с Hole)
	for _, zone in ipairs(Config.Zones) do
		if zone.Hole then
			Builder.disc(folder, zoneCenter(zone), zone.Hole * 2, 1, 0.6, Color3.fromRGB(120, 60, 50), Enum.Material.Brick)
			local _, treeBulbs = Builder.pine(folder, zoneCenter(zone) + Vector3.new(0, 0.6, 0), 40, { lights = true, star = true, layers = 5, name = "MainTree" })
			for _, b in ipairs(treeBulbs) do
				table.insert(bulbs, b)
			end
		end
	end

	-- Фонари вдоль дорожек от базы
	for z = 36, 210, 22 do
		for _, x in ipairs({ -26, 26 }) do
			if not insideAnyZone(Vector3.new(x, 0, z), 1) then
				Builder.lamp(folder, Vector3.new(x, 0, z), 10)
			end
		end
	end
	for _, x in ipairs({ -46, -60, 46, 60 }) do
		Builder.lamp(folder, Vector3.new(x, 0, 20), 10)
	end

	-- Снеговики и подарки на базе
	Builder.snowman(folder, Vector3.new(-30, 0, 26), 1, math.rad(200))
	Builder.snowman(folder, Vector3.new(30, 0, 26), 1, math.rad(160))
	for i = 1, 6 do
		Builder.present(folder, Vector3.new(7 + i * 2.4, 0.2, -4), 1.4 + (i % 2) * 0.6)
	end

	-- Лес (не ставим деревья на зоны, базу и дорогу для автобуса) и горы
	Builder.forest(folder, Vector3.new(0, 0, 100), 40, 300, 170, function(pos)
		if insideAnyZone(pos, 10) then
			return false
		end
		if math.abs(pos.X) < 45 and pos.Z > -45 and pos.Z < 40 then
			return false -- база
		end
		if math.abs(pos.X) < 30 and pos.Z > 0 then
			return false -- дорога для автобуса
		end
		return true
	end)
	Builder.mountains(Vector3.new(0, 0, 100), 360, 90)

	Builder.animateBulbs(bulbs)

	return {
		folder = folder,
		sellPad = sellPad,
		shop = counter,
	}
end

return GameMap
