-- Строит подготовительный центр в горах: база с шале, точка продажи снежков,
-- магазин, таблички зон, большая ёлка на площади, фонари, лес и горы.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Builder = require(Shared.Builder)
local VehicleModels = require(Shared.VehicleModels)

local GameMap = {}

export type MapInfo = {
	folder: Folder,
	sellPad: BasePart,
	shop: BasePart,
	computer: BasePart,
	unloadPad: BasePart,
	salon: BasePart,
	santaKiosk: BasePart,
	tripKiosk: BasePart,
	eggSpots: { CFrame },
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
	-- ---------- Внутри: ступеньки, дверь, комната улучшений ----------
	local floorTop = center.Y + 1
	for k, top in ipairs({ 0.95, 0.7, 0.45 }) do
		Util.part({
			Name = "Step",
			Size = Vector3.new(8, top - 0.2 + 0.2, 1),
			CFrame = CFrame.new(center + Vector3.new(0, (top - 0.2) / 2, D / 2 + 0.5 + k - 1)),
			Color = Color3.fromRGB(140, 95, 60),
			Material = Enum.Material.WoodPlanks,
			Parent = m,
		})
	end
	-- открытая дверь
	Util.part({
		Name = "Door",
		Size = Vector3.new(0.4, 7.6, 3.8),
		CFrame = CFrame.new(center + Vector3.new(-4 + 0.3, floorTop - center.Y + 3.8, D / 2 - 2.2)),
		Color = Color3.fromRGB(150, 40, 40),
		Material = Enum.Material.Wood,
		CanCollide = false,
		Parent = m,
	})
	Builder.sign(m, CFrame.new(center + Vector3.new(0, 10.3, D / 2 + 0.85)), Vector2.new(10, 1.8), "🖥 УЛУЧШЕНИЯ", nil, Color3.fromRGB(30, 60, 110))

	local function inner(name, size, offset, color, material, extra)
		local p = Util.part({
			Name = name,
			Size = size,
			CFrame = CFrame.new(center + Vector3.new(offset.X, floorTop - center.Y + offset.Y, offset.Z)),
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
			Parent = m,
		})
		if extra then
			for k, v in pairs(extra) do
				p[k] = v
			end
		end
		return p
	end
	-- ковёр
	inner("Rug", Vector3.new(14, 0.08, 9), Vector3.new(0, 0.04, 0), Color3.fromRGB(150, 30, 40), Enum.Material.Fabric, { CanCollide = false })
	inner("RugBorder", Vector3.new(15, 0.06, 10), Vector3.new(0, 0.03, 0), Color3.fromRGB(230, 190, 90), Enum.Material.Fabric, { CanCollide = false })
	-- стол с компьютером у задней стены
	inner("Desk", Vector3.new(9, 0.4, 3.5), Vector3.new(0, 3, -D / 2 + 2.8), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
	for _, dx in ipairs({ -4, 4 }) do
		for _, dz in ipairs({ -1.4, 1.4 }) do
			inner("DeskLeg", Vector3.new(0.4, 2.8, 0.4), Vector3.new(dx, 1.4, -D / 2 + 2.8 + dz), Color3.fromRGB(90, 55, 30), Enum.Material.Wood)
		end
	end
	inner("MonitorStand", Vector3.new(0.6, 1.2, 0.6), Vector3.new(0, 3.8, -D / 2 + 2.2), Color3.fromRGB(40, 40, 50))
	local monitor = inner("UpgradeComputer", Vector3.new(5, 3, 0.4), Vector3.new(0, 5.6, -D / 2 + 2.2), Color3.fromRGB(25, 25, 35))
	local screen = Util.new("SurfaceGui", {
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 60,
		LightInfluence = 0,
		Brightness = 2,
		Parent = monitor,
	})
	Util.new("TextLabel", {
		Size = UDim2.new(1, -20, 1, -20),
		Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Color3.fromRGB(10, 40, 80),
		Text = "⬆ УЛУЧШЕНИЯ\nнажми E",
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.fromRGB(120, 230, 255),
		Parent = screen,
	})
	Util.new("PointLight", { Range = 10, Brightness = 1.2, Color = Color3.fromRGB(110, 200, 255), Parent = monitor })
	inner("Keyboard", Vector3.new(3, 0.15, 1), Vector3.new(0, 3.28, -D / 2 + 3.6), Color3.fromRGB(50, 50, 60))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "UpgradePrompt"
	prompt.ActionText = "Открыть улучшения"
	prompt.ObjectText = "Компьютер улучшений"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = monitor
	-- красное кресло
	inner("ChairSeat", Vector3.new(2.6, 0.5, 2.6), Vector3.new(0, 2, -D / 2 + 6), Color3.fromRGB(200, 40, 45), Enum.Material.Fabric)
	inner("ChairBack", Vector3.new(2.6, 3, 0.5), Vector3.new(0, 3.5, -D / 2 + 7.2), Color3.fromRGB(200, 40, 45), Enum.Material.Fabric)
	inner("ChairLeg", Vector3.new(0.4, 1.8, 0.4), Vector3.new(0, 0.9, -D / 2 + 6), Color3.fromRGB(40, 40, 45))
	-- книжный шкаф
	inner("ShelfBack", Vector3.new(6, 8, 0.3), Vector3.new(W / 2 - 4.5, 4, -D / 2 + 1), Color3.fromRGB(95, 60, 35), Enum.Material.Wood)
	for k = 0, 3 do
		inner("Shelf", Vector3.new(6, 0.3, 1.8), Vector3.new(W / 2 - 4.5, 0.2 + k * 2.4, -D / 2 + 1.9), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
		if k < 3 then
			for b = 0, 7 do
				inner("Book", Vector3.new(0.55, 1.4 + (b % 3) * 0.25, 1.3), Vector3.new(W / 2 - 7.1 + b * 0.68, 0.35 + k * 2.4 + 0.7 + (b % 3) * 0.12, -D / 2 + 1.9),
					Builder.LIGHT_COLORS[(b + k) % #Builder.LIGHT_COLORS + 1])
			end
		end
	end
	-- маленькая ёлка в углу
	local _, smallBulbs = Builder.pine(m, center + Vector3.new(-W / 2 + 4, floorTop - center.Y, -D / 2 + 4), 8, { lights = true, star = true, layers = 3, name = "SmallTree" })
	for _, b in ipairs(smallBulbs) do
		table.insert(bulbs, b)
	end
	-- гирлянда по задней стене внутри
	for _, b in ipairs(Builder.garland(m, center + Vector3.new(-W / 2 + 1, floorTop - center.Y + 9, -D / 2 + 0.8), center + Vector3.new(W / 2 - 1, floorTop - center.Y + 9, -D / 2 + 0.8), 20, 0.8)) do
		table.insert(bulbs, b)
	end

	-- тёплый свет внутри
	local lamp = Util.part({
		Name = "InnerLight",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(center + Vector3.new(0, 9, 0)),
		Transparency = 1,
		CanCollide = false,
		Parent = m,
	})
	Util.new("PointLight", { Range = 30, Brightness = 1, Color = Color3.fromRGB(255, 190, 120), Parent = lamp })
	return m, monitor
end

local function zoneCenter(zone): Vector3
	return Vector3.new(zone.X0 + zone.NX * Config.SQ / 2, 0, zone.Z0 + zone.NZ * Config.SQ / 2)
end

local function rectPart(parent: Instance, r: { number }, y: number, h: number, color: Color3, material: Enum.Material, name: string): BasePart
	return Util.part({
		Name = name,
		Size = Vector3.new(r[3] - r[1], h, r[4] - r[2]),
		CFrame = CFrame.new((r[1] + r[3]) / 2, y, (r[2] + r[4]) / 2),
		Color = color,
		Material = material,
		Parent = parent,
	})
end

-- Рамка из светящихся полос по краю прямоугольника
local function rectFrame(parent: Instance, r: { number }, color: Color3)
	local x0, z0, x1, z1 = r[1], r[2], r[3], r[4]
	local y = 0.27
	for _, e in ipairs({
		{ Vector3.new(x1 - x0, 0.1, 0.8), Vector3.new((x0 + x1) / 2, y, z0) },
		{ Vector3.new(x1 - x0, 0.1, 0.8), Vector3.new((x0 + x1) / 2, y, z1) },
		{ Vector3.new(0.8, 0.1, z1 - z0), Vector3.new(x0, y, (z0 + z1) / 2) },
		{ Vector3.new(0.8, 0.1, z1 - z0), Vector3.new(x1, y, (z0 + z1) / 2) },
	}) do
		Util.part({ Name = "Edge", Size = e[1], CFrame = CFrame.new(e[2]), Color = color, Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
	end
end

-- Гараж слева от дома: автосалон (купить машину) и площадка выгрузки снега из машин.
function GameMap.buildGarage(folder: Instance): { unload: BasePart, kiosk: BasePart }
	local m = Builder.model("Garage", folder)
	rectPart(m, Config.GARAGE_RECT, -0.3, 1, Color3.fromRGB(120, 114, 112), Enum.Material.Pavement, "GaragePlatform")

	-- автосалон
	local salon = Config.SALON_RECT
	rectPart(m, salon, 0.22, 0.05, Color3.fromRGB(40, 60, 110), Enum.Material.SmoothPlastic, "SalonFloor").CanCollide = false
	rectFrame(m, salon, Color3.fromRGB(90, 200, 255))
	local cx = (salon[1] + salon[3]) / 2
	local kiosk = Util.part({
		Name = "SalonKiosk",
		Size = Vector3.new(10, 4, 3),
		CFrame = CFrame.new(cx, 2.2, salon[4] - 3),
		Color = Color3.fromRGB(60, 90, 160),
		Material = Enum.Material.SmoothPlastic,
		Parent = m,
	})
	Builder.billboard(kiosk, "🚜 АВТОСАЛОН", UDim2.fromOffset(260, 56), Vector3.new(0, 7, 0), Color3.fromRGB(150, 220, 255))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "VehiclePrompt"
	prompt.ActionText = "Открыть автосалон"
	prompt.ObjectText = "Машины для уборки снега"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = kiosk
	-- витрина: уменьшенные машины в ряд
	local n = #Config.Vehicles
	local span = salon[3] - salon[1] - 6
	for id = 1, n do
		local x = salon[1] + 3 + (id - 0.5) * span / n
		local car = VehicleModels.build(id, true)
		car:ScaleTo(0.38)
		car:PivotTo(CFrame.new(x, 0.25 + 3 * 0.38, salon[2] + 9) * CFrame.Angles(0, math.pi, 0))
		car.Parent = m
		Util.part({ Name = "Pedestal", Size = Vector3.new(9, 0.3, 9), CFrame = CFrame.new(x, 0.15, salon[2] + 9), Color = Color3.fromRGB(70, 90, 140), Parent = m })
		local tag = Util.part({ Name = "PriceTag", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(x, 6, salon[2] + 9), Transparency = 1, CanCollide = false, Parent = m })
		local v = Config.Vehicles[id]
		Builder.billboard(tag, v.Icon .. " " .. Util.format(v.Price) .. " 💰", UDim2.fromOffset(150, 34), Vector3.zero, Color3.fromRGB(255, 220, 120))
	end

	-- площадка выгрузки
	local un = Config.UNLOAD_RECT
	local unload = rectPart(m, un, 0.22, 0.05, Color3.fromRGB(120, 70, 30), Enum.Material.SmoothPlastic, "UnloadPad")
	unload.CanCollide = false
	rectFrame(m, un, Color3.fromRGB(255, 170, 60))
	Builder.billboard(unload, "⬇ ВЫГРУЗКА СНЕГА ИЗ МАШИН", UDim2.fromOffset(340, 56), Vector3.new(0, 9, 0), Color3.fromRGB(255, 200, 120))
	Util.new("PointLight", { Range = 22, Brightness = 0.8, Color = Color3.fromRGB(255, 170, 80), Parent = unload })
	-- большая снежная куча, куда сваливают снег
	Builder.ball(m, Vector3.new(un[1] + 6, 1, un[2] + 8), 10, Builder.SNOW, Enum.Material.Snow)
	Builder.ball(m, Vector3.new(un[1] + 11, 0.5, un[2] + 14), 7, Builder.SNOW, Enum.Material.Snow)
	return { unload = unload, kiosk = kiosk }
end

-- Киоск «Полёт с Дедом Морозом» на базе справа от шале.
function GameMap.buildSantaKiosk(folder: Instance): BasePart
	local m = Builder.model("SantaKiosk", folder)
	local pos = Vector3.new(29, 0, -14)
	local stand = Util.part({
		Name = "SantaStand",
		Size = Vector3.new(8, 3.6, 3),
		CFrame = CFrame.new(pos + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, math.rad(-90), 0),
		Color = Color3.fromRGB(190, 30, 40),
		Parent = m,
	})
	Util.part({ Name = "Trim", Size = Vector3.new(8.4, 0.4, 3.4), CFrame = stand.CFrame * CFrame.new(0, 1.9, 0), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Metal, Parent = m })
	-- маленькие сани с оленем на крыше киоска
	Util.part({ Name = "MiniSleigh", Size = Vector3.new(2.6, 1.2, 4), CFrame = stand.CFrame * CFrame.new(0, 2.8, 0.5), Color = Color3.fromRGB(200, 30, 40), Parent = m })
	Util.part({ Name = "MiniDeer", Size = Vector3.new(1, 1.4, 2.2), CFrame = stand.CFrame * CFrame.new(0, 2.9, -2.6), Color = Color3.fromRGB(120, 80, 50), Parent = m })
	local nose = Util.part({ Name = "MiniNose", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = stand.CFrame * CFrame.new(0, 3.4, -3.8), Color = Color3.fromRGB(255, 40, 40), Material = Enum.Material.Neon, Parent = m })
	Util.new("PointLight", { Range = 8, Brightness = 0.8, Color = Color3.fromRGB(255, 60, 60), Parent = nose })
	Builder.billboard(stand, "🎅 ПОЛЁТ С ДЕДОМ МОРОЗОМ", UDim2.fromOffset(320, 50), Vector3.new(0, 7.5, 0), Color3.fromRGB(255, 220, 120))
	Builder.billboard(stand, ("💰 %s монет • один круг над долиной"):format(Util.format(Config.SANTA_RIDE_PRICE)), UDim2.fromOffset(320, 30), Vector3.new(0, 5.6, 0), Color3.fromRGB(200, 230, 255))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SantaPrompt"
	prompt.ActionText = "Полететь с Дедом Морозом"
	prompt.ObjectText = ("💰 %s"):format(Util.format(Config.SANTA_RIDE_PRICE))
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = stand
	return stand
end

-- Граница долины: невидимая стена по краю снега и железная дорога с поездом вокруг.
-- Сани для полёта в логово Деда Мороза (открываются после прохождения финальной миссии)
function GameMap.buildTripKiosk(folder: Instance): BasePart
	local SleighModel = require(Shared.SleighModel)
	local m = SleighModel.build({ santa = false, name = "TripSleigh" })
	m:PivotTo(CFrame.new(Config.TRIP_POS + Vector3.new(0, Config.SLEIGH_LIFT, 0)))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m.Parent = folder
	local root = m.PrimaryPart :: BasePart
	Builder.billboard(root, "🏔 ПОЛЁТ В ЛОГОВО ДЕДА МОРОЗА", UDim2.fromOffset(340, 50), Vector3.new(0, 9.5, 0), Color3.fromRGB(255, 220, 120))
	local status = Builder.billboard(root, "🔒 Пока недоступно", UDim2.fromOffset(320, 32), Vector3.new(0, 7.4, 0), Color3.fromRGB(255, 150, 150))
	status.Name = "TripStatus"
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TripPrompt"
	prompt.ActionText = "Слетать в логово"
	prompt.ObjectText = "🔒 Пока недоступно"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	return root
end

function GameMap.buildBorder(folder: Instance)
	-- невидимая стена кольцом прямо перед рельсами: ходить можно везде, но за поезд не выйти
	local walls = Instance.new("Folder")
	walls.Name = "Border"
	walls.Parent = folder
	local H, BR = 400, Config.BORDER_R
	local NW = 160
	local segLen = 2 * math.pi * BR / NW + 1
	for k = 0, NW - 1 do
		local a = (k + 0.5) / NW * math.pi * 2
		local p = Config.VALLEY_C + Vector3.new(math.cos(a) * BR, H / 2 - 20, math.sin(a) * BR)
		Util.part({
			Name = "Wall",
			Size = Vector3.new(segLen, H, 2),
			CFrame = CFrame.lookAt(p, Vector3.new(Config.VALLEY_C.X, p.Y, Config.VALLEY_C.Z)),
			Transparency = 1,
			CastShadow = false,
			Parent = walls,
		})
	end

	-- железная дорога: насыпь, шпалы и два рельса по кругу
	local track = Builder.model("Railway", folder)
	local c, R = Config.VALLEY_C, Config.TRACK_R
	local N = 140
	local seg = 2 * math.pi * R / N + 0.3
	for k = 0, N - 1 do
		local a = (k + 0.5) / N * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local cf = CFrame.lookAt(p, p + tangent)
		Util.part({ Name = "Bed", Size = Vector3.new(11, 0.6, seg), CFrame = cf * CFrame.new(0, 0.3, 0), Color = Color3.fromRGB(85, 80, 78), Material = Enum.Material.Slate, CanCollide = false, CastShadow = false, Parent = track })
		Util.part({ Name = "Sleeper", Size = Vector3.new(8, 0.35, 1.4), CFrame = cf * CFrame.new(0, 0.75, 0), Color = Color3.fromRGB(95, 65, 45), Material = Enum.Material.Wood, CanCollide = false, CastShadow = false, Parent = track })
		for _, x in ipairs({ -2.6, 2.6 }) do
			Util.part({ Name = "Rail", Size = Vector3.new(0.45, 0.5, seg), CFrame = cf * CFrame.new(x, 1.15, 0), Color = Color3.fromRGB(150, 150, 160), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false, Parent = track })
		end
	end
	GameMap.buildTrain(folder)
end

-- Поезд: паровоз и вагоны. Ездит по кругу у каждого игрока (клиент TrainView).
function GameMap.buildTrain(folder: Instance)
	local train = Instance.new("Folder")
	train.Name = "Train"
	train.Parent = folder
	local function car(name: string, order: number, body: Color3, build: (Model, Part) -> ())
		local m = Instance.new("Model")
		m.Name = name
		m:SetAttribute("Order", order)
		local base = Util.part({ Name = "Base", Size = Vector3.new(7, 1, 15), CFrame = CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(40, 40, 46), Material = Enum.Material.Metal, Parent = m })
		m.PrimaryPart = base
		for _, z in ipairs({ -5, 5 }) do
			for _, x in ipairs({ -2.6, 2.6 }) do
				Util.part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.4, 2.4), CFrame = CFrame.new(x, 1.5, z), Color = Color3.fromRGB(30, 30, 34), Material = Enum.Material.Metal, Parent = m })
			end
		end
		build(m, base)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		local ang = -order * Config.TRAIN_GAP / Config.TRACK_R
		local c = Config.VALLEY_C
		local pos = c + Vector3.new(math.cos(ang) * Config.TRACK_R, Config.TRAIN_Y, math.sin(ang) * Config.TRACK_R)
		m:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(-math.sin(ang), 0, math.cos(ang))))
		m.Parent = train
		return m
	end
	-- паровоз (перед смотрит в -Z)
	car("Locomotive", 0, Color3.fromRGB(180, 30, 40), function(m)
		local red = Color3.fromRGB(180, 30, 40)
		Util.part({ Name = "Boiler", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 5.4, 5.4), CFrame = CFrame.new(0, 5.4, -2.5) * CFrame.Angles(0, math.rad(90), 0), Color = red, Parent = m })
		Util.part({ Name = "Cab", Size = Vector3.new(6.6, 6.5, 5), CFrame = CFrame.new(0, 6, 4.6), Color = red, Parent = m })
		Util.part({ Name = "CabRoof", Size = Vector3.new(7.6, 0.5, 6), CFrame = CFrame.new(0, 9.5, 4.6), Color = Color3.fromRGB(30, 30, 36), Parent = m })
		for _, x in ipairs({ -3.32, 3.32 }) do
			Util.part({ Name = "CabWindow", Size = Vector3.new(0.1, 2, 2.6), CFrame = CFrame.new(x, 7.4, 4.6), Color = Color3.fromRGB(255, 210, 140), Material = Enum.Material.Neon, Parent = m })
		end
		local chimney = Util.part({ Name = "Chimney", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 1.6, 1.6), CFrame = CFrame.new(0, 9.4, -5) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(30, 30, 36), Parent = m })
		Util.new("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(230, 230, 240)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(2, 3),
			Rate = 14,
			Speed = NumberRange.new(4, 6),
			EmissionDirection = Enum.NormalId.Right,
			Parent = chimney,
		})
		local lamp = Util.part({ Name = "HeadLamp", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(0, 6.6, -7.1), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon, Parent = m })
		Util.new("SpotLight", { Range = 40, Brightness = 1.5, Angle = 50, Face = Enum.NormalId.Front, Parent = lamp })
		Util.part({ Name = "Cowcatcher", Size = Vector3.new(6.4, 1.8, 1.4), CFrame = CFrame.new(0, 1.8, -8) * CFrame.Angles(math.rad(30), 0, 0), Color = Color3.fromRGB(200, 170, 60), Material = Enum.Material.Metal, Parent = m })
		-- венок с бантом
		Util.part({ Name = "Wreath", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.4, 2.4), CFrame = CFrame.new(0, 5.4, -7.05) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(40, 120, 60), Parent = m })
	end)
	local wagonColors = { Color3.fromRGB(40, 120, 70), Color3.fromRGB(40, 80, 170), Color3.fromRGB(150, 40, 120), Color3.fromRGB(200, 120, 30), Color3.fromRGB(40, 120, 70) }
	for k, color in ipairs(wagonColors) do
		car("Wagon" .. k, k, color, function(m)
			Util.part({ Name = "Body", Size = Vector3.new(6.6, 4.5, 14), CFrame = CFrame.new(0, 5, 0), Color = color, Material = Enum.Material.WoodPlanks, Parent = m })
			Util.part({ Name = "Roof", Size = Vector3.new(7.4, 0.5, 14.6), CFrame = CFrame.new(0, 7.5, 0), Color = Color3.fromRGB(240, 245, 255), Material = Enum.Material.Snow, Parent = m })
			for _, z in ipairs({ -4, 0, 4 }) do
				for _, x in ipairs({ -3.32, 3.32 }) do
					Util.part({ Name = "Window", Size = Vector3.new(0.1, 1.6, 2.2), CFrame = CFrame.new(x, 5.6, z), Color = Color3.fromRGB(255, 210, 140), Material = Enum.Material.Neon, Parent = m })
				end
			end
			-- подарки на крыше
			for j, z in ipairs({ -4, 1, 5 }) do
				Builder.present(m, Vector3.new((j % 2 == 0) and -1.2 or 1.2, 7.75, z), 1.6 + (j % 2) * 0.5)
			end
		end)
	end
end

-- Украшения по всей долине: ёлочки с гирляндами, снеговики, леденцы, подарки.
-- Стоят прямо на снегу и не мешают (сквозь них можно пройти и проехать).
function GameMap.decorate(folder: Instance, avoid: { CFrame }, bulbs: { BasePart })
	local m = Builder.model("Decorations", folder)
	local rng = Random.new(1231)
	local c0, R = Config.VALLEY_C, Config.VALLEY_R
	local placed: { Vector3 } = {}
	for _, cf in ipairs(avoid) do
		table.insert(placed, cf.Position)
	end
	table.insert(placed, Vector3.new(-100, 0, 60)) -- большая ёлка
	local function free(p: Vector3, gap: number): boolean
		if (p - c0).Magnitude > R - 22 or Config.inMountain(p.X, p.Z, 12) then
			return false
		end
		if Config.inRect(p.X, p.Z, { -48, -48, 48, 48 }) or Config.inRect(p.X, p.Z, { -106, -48, -36, 26 }) then
			return false
		end
		for _, q in ipairs(placed) do
			if (Vector3.new(q.X, 0, q.Z) - p).Magnitude < gap then
				return false
			end
		end
		return true
	end
	local kinds = { "pine", "pine", "pine", "snowman", "cane", "gifts" }
	local count, tries = 0, 0
	while count < 260 and tries < 8000 do
		tries += 1
		local a = rng:NextNumber(0, math.pi * 2)
		local d = math.sqrt(rng:NextNumber(0.02, 1)) * (R - 22)
		local p = c0 + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if free(p, 26) then
			table.insert(placed, p)
			count += 1
			local kind = kinds[rng:NextInteger(1, #kinds)]
			if kind == "pine" then
				local _, b = Builder.pine(m, p + Vector3.new(0, Config.FLOOR, 0), rng:NextNumber(10, 16), { lights = true, star = rng:NextNumber() < 0.5, layers = 3, name = "DecoTree" })
				for _, x in ipairs(b) do
					table.insert(bulbs, x)
				end
			elseif kind == "snowman" then
				Builder.snowman(m, p + Vector3.new(0, Config.FLOOR, 0), rng:NextNumber(0.8, 1.2), rng:NextNumber(0, math.pi * 2))
			elseif kind == "cane" then
				for k = 0, 1 do
					local q = p + Vector3.new(k * 3 - 1.5, 0, 0)
					for s = 0, 5 do
						Util.part({ Name = "Cane", Size = Vector3.new(0.7, 1, 0.7), CFrame = CFrame.new(q + Vector3.new(0, Config.FLOOR + 0.5 + s, 0)), Color = s % 2 == 0 and Color3.fromRGB(220, 30, 40) or Color3.new(1, 1, 1), Parent = m })
					end
					Util.part({ Name = "Cane", Size = Vector3.new(0.7, 0.7, 2), CFrame = CFrame.new(q + Vector3.new(0, Config.FLOOR + 6.3, 0.65)), Color = Color3.fromRGB(220, 30, 40), Parent = m })
				end
			else
				for k = 1, 4 do
					Builder.present(m, p + Vector3.new(rng:NextNumber(-2.5, 2.5), Config.FLOOR, rng:NextNumber(-2.5, 2.5)), rng:NextNumber(1.2, 2.2))
				end
			end
		end
	end
	-- украшения без столкновений
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
		end
	end
end

function GameMap.build(): MapInfo
	Builder.clearDefault()
	Builder.nightLighting()

	local folder = Instance.new("Folder")
	folder.Name = "Map"
	folder.Parent = workspace
	local bulbs: { BasePart } = {}

	Util.part({
		Name = "Ground",
		Size = Vector3.new(2040, 2, 2040),
		CFrame = CFrame.new(Config.VALLEY_C.X, -1, Config.VALLEY_C.Z),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		Parent = folder,
	})

	-- База
	Util.part({
		Name = "BasePlatform",
		Size = Vector3.new(80, 1, 80),
		CFrame = CFrame.new(0, -0.3, 0),
		Color = Color3.fromRGB(140, 130, 125),
		Material = Enum.Material.Pavement,
		Parent = folder,
	})
	local _, computer = buildChalet(folder, Vector3.new(0, 0.2, -18), bulbs)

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
		if not pos then
			continue -- «Снежная долина» без табличек
		end
		Util.part({
			Name = "SignPost",
			Size = Vector3.new(0.6, 7, 0.6),
			CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0)),
			Color = Builder.WOOD,
			CanCollide = false,
			Parent = folder,
		})
		Builder.sign(
			folder,
			CFrame.new(pos + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, zone.SignYaw or 0, 0),
			Vector2.new(16, 3.2),
			zone.Moon and ("%s • %d квадратов"):format(zone.Name, zone.NX * zone.NZ) or ("%d. %s • %d квадратов"):format(i, zone.Name, zone.NX * zone.NZ),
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

	-- Фонари сеткой по всей долине (столбы не мешают ездить) и по углам базы
	local c0 = Config.VALLEY_C
	for x = -600, 600, 100 do
		for z = -500, 700, 100 do
			local p = Vector3.new(x, 0, z)
			local inBase = Config.inRect(x, z, { -44, -44, 44, 44 }) or Config.inRect(x, z, { -104, -44, -40, 24 })
			if (p - c0).Magnitude < Config.VALLEY_R - 25 and not inBase and not Config.inMountain(x, z, 8) then
				local lamp = Builder.lamp(folder, p, 10)
				for _, d in ipairs(lamp:GetDescendants()) do
					if d:IsA("BasePart") then
						d.CanCollide = false
					end
				end
			end
		end
	end
	for _, p in ipairs({ Vector3.new(-37, 0, 37), Vector3.new(37, 0, 37), Vector3.new(37, 0, -37), Vector3.new(-37, 0, -37) }) do
		Builder.lamp(folder, p, 10)
	end

	local garage = GameMap.buildGarage(folder)
	local santaKiosk = GameMap.buildSantaKiosk(folder)
	local tripKiosk = GameMap.buildTripKiosk(folder)
	GameMap.buildBorder(folder)
	-- Секреты в разных уголках долины: смотрят в сторону центра
	local eggSpots = {}
	for _, p in ipairs({
		Vector3.new(-30, 0, -92), -- йети за шале, на заднем дворе
		Vector3.new(-128, 0, 172), -- сани на вершине лыжного склона
		Vector3.new(-132, 0, -48), -- иглу в углу сада снеговиков
		Vector3.new(132, 0, -48), -- пингвины в конце тропы у катка
		Vector3.new(-92, 0, 62), -- сундук прямо под большой ёлкой
		Vector3.new(32, 0, 292), -- снеговик-великан в конце дороги к горам
		Vector3.new(-420, 0, 95), -- золотая ёлка на дальнем западном краю
		Vector3.new(380, 0, 330), -- кристалл на дальнем северо-востоке
	}) do
		local look = (p - c0).Magnitude > 1 and c0 or p + Vector3.new(0, 0, 1)
		table.insert(eggSpots, CFrame.lookAt(Vector3.new(p.X, Config.FLOOR, p.Z), Vector3.new(look.X, Config.FLOOR, look.Z)))
	end
	GameMap.decorate(folder, eggSpots, bulbs)

	-- Снеговики и подарки на базе
	Builder.snowman(folder, Vector3.new(-30, 0, 26), 1, math.rad(200))
	Builder.snowman(folder, Vector3.new(30, 0, 26), 1, math.rad(160))
	for i = 1, 6 do
		Builder.present(folder, Vector3.new(7 + i * 2.4, 0.2, -4), 1.4 + (i % 2) * 0.6)
	end

	-- Лес у подножия гор и за железной дорогой, горы кольцом вокруг долины
	Builder.mountainsFrom(Config.Mountains)
	-- между горами и железной дорогой (туда можно дойти через горы) и за ней
	Builder.forest(folder, Config.VALLEY_C, Config.MOUNTAIN_D + 30, Config.TRACK_R - 14, 170, function(pos)
		return not Config.inMountain(pos.X, pos.Z, 6)
	end)
	Builder.forest(folder, Config.VALLEY_C, Config.TRACK_R + 15, 1000, 140)

	Builder.animateBulbs(bulbs)

	return {
		folder = folder,
		sellPad = sellPad,
		shop = counter,
		computer = computer,
		unloadPad = garage.unload,
		salon = garage.kiosk,
		santaKiosk = santaKiosk,
		tripKiosk = tripKiosk,
		eggSpots = eggSpots,
	}
end

return GameMap
