-- Логово Деда Мороза: высокая гора за железной дорогой (втрое выше остальных),
-- на вершине — дом Деда Мороза, ракетная установка с паром и лаборатория с котлом и запиской,
-- на склонах — три домика эльфов, в каждом по зелью. Строится, когда игроки взлетают туда.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Builder = require(Shared.Builder)
local SleighModel = require(Shared.SleighModel)

local Lair = {}

local WOOD = Color3.fromRGB(120, 78, 48)
local LOG = Color3.fromRGB(96, 62, 40)
local RED = Color3.fromRGB(190, 35, 40)
local WARM = Color3.fromRGB(255, 205, 130)
local METAL = Color3.fromRGB(150, 155, 165)

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local props: { [string]: any } = {
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	}
	if extra then
		for k, v in pairs(extra) do
			props[k] = v
		end
	end
	return Util.part(props)
end

local function windowLight(parent: Instance, cf: CFrame, w: number, h: number)
	P(parent, Vector3.new(w, h, 0.2), cf, WARM, Enum.Material.Neon, { CanCollide = false })
end

-- Бревенчатый домик. Перед (дверь) смотрит в -Z локально. Возвращает модель и CFrame пола.
local function cabin(parent: Instance, base: CFrame, w: number, d: number, h: number, name: string, roofColor: Color3?): (Model, CFrame)
	local m = Builder.model(name, parent)
	P(m, Vector3.new(w, 1, d), base * CFrame.new(0, 0.5, 0), Color3.fromRGB(110, 80, 60), Enum.Material.WoodPlanks)
	local t = 1
	-- задняя и боковые стены
	P(m, Vector3.new(w, h, t), base * CFrame.new(0, 1 + h / 2, d / 2 - t / 2), LOG, Enum.Material.Wood)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(t, h, d), base * CFrame.new(s * (w / 2 - t / 2), 1 + h / 2, 0), LOG, Enum.Material.Wood)
		windowLight(m, base * CFrame.new(s * (w / 2 + 0.05), 1 + h * 0.55, 0) * CFrame.Angles(0, math.rad(90), 0), 3, 2.4)
	end
	-- передняя стена с дверным проёмом 6 шириной
	local side = (w - 6) / 2
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(side, h, t), base * CFrame.new(s * (3 + side / 2), 1 + h / 2, -d / 2 + t / 2), LOG, Enum.Material.Wood)
	end
	P(m, Vector3.new(6, h - 8, t), base * CFrame.new(0, 1 + 8 + (h - 8) / 2, -d / 2 + t / 2), LOG, Enum.Material.Wood)
	windowLight(m, base * CFrame.new(-(3 + side / 2), 1 + h * 0.55, -d / 2 - 0.05), 2.6, 2.2)
	windowLight(m, base * CFrame.new(3 + side / 2, 1 + h * 0.55, -d / 2 - 0.05), 2.6, 2.2)
	-- двускатная крыша со снегом
	local rise = math.min(w, d) * 0.35
	local half = w / 2 + 1.2
	local slope = math.sqrt(half * half + rise * rise)
	local angle = math.atan2(rise, half)
	for _, s in ipairs({ -1, 1 }) do
		local roof = P(m, Vector3.new(slope, 0.8, d + 2.4), base * CFrame.new(s * half / 2, 1 + h + rise / 2, 0) * CFrame.Angles(0, 0, -s * angle), roofColor or RED)
		P(m, Vector3.new(slope, 0.5, d + 2.6), roof.CFrame * CFrame.new(0, 0.6, 0), Builder.SNOW, Enum.Material.Snow)
	end
	-- фронтон
	for k = 1, 4 do
		local ww = w * (1 - (k - 0.5) / 4)
		for _, z in ipairs({ -d / 2 + t / 2, d / 2 - t / 2 }) do
			P(m, Vector3.new(ww, rise / 4, t), base * CFrame.new(0, 1 + h + (k - 0.5) * rise / 4, z), WOOD, Enum.Material.WoodPlanks)
		end
	end
	-- тёплый свет внутри
	local lamp = P(m, Vector3.new(1, 1, 1), base * CFrame.new(0, h - 1, 0), WARM, Enum.Material.Neon, { Shape = Enum.PartType.Ball, CanCollide = false })
	Util.new("PointLight", { Range = math.max(w, d) * 1.1, Brightness = 1.2, Color = WARM, Parent = lamp })
	-- фонарь у двери
	local lantern = P(m, Vector3.new(0.9, 1.2, 0.9), base * CFrame.new(4, 7, -d / 2 - 0.8), WARM, Enum.Material.Neon, { CanCollide = false })
	Util.new("PointLight", { Range = 18, Brightness = 1, Color = WARM, Parent = lantern })
	return m, base * CFrame.new(0, 1, 0)
end

-- Гора: тонкие слои-цилиндры сужаются кверху (склон ~36°, по нему можно подняться)
local function mountain()
	local terrain = workspace.Terrain
	local c = Config.LAIR_C
	for y = 0, Config.LAIR_H - 4, 4 do
		local r = Config.lairRadius(y + 2)
		terrain:FillCylinder(CFrame.new(c + Vector3.new(0, y + 2, 0)), 4, r, Enum.Material.Snow)
	end
	-- скалы на склонах
	local rng = Random.new(1225)
	for _ = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local y = rng:NextNumber(10, Config.LAIR_H - 30)
		local r = Config.lairRadius(y)
		terrain:FillBall(c + Vector3.new(math.cos(a) * r, y, math.sin(a) * r), rng:NextNumber(6, 14), Enum.Material.Rock)
	end
end

local function elfHouse(parent: Instance, i: number, potion: any): BasePart
	local c = Config.LAIR_C
	local a = math.rad(potion.Angle)
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local y = potion.Y
	local pos = c + dir * (Config.lairRadius(y) - 6) + Vector3.new(0, y, 0)
	-- дверь смотрит вниз по склону
	local base = CFrame.lookAt(pos, pos + dir)
	local terrain = workspace.Terrain
	-- ровная площадка под домиком: коробки по сетке вокселей (высота кратна 4) — пол без бугров снега
	terrain:FillBlock(CFrame.new(pos + Vector3.new(0, 16, 0)), Vector3.new(36, 32, 36), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(pos + Vector3.new(0, -6, 0)), Vector3.new(36, 12, 36), Enum.Material.Snow)
	-- cabin смотрит в -Z, lookAt тоже смотрит в -Z → дверь наружу
	local house, floor = cabin(parent, base, 18, 16, 10, "ElfHouse" .. i, Color3.fromRGB(40, 120, 70))
	-- стол и зелье
	local tableTop = P(house, Vector3.new(4, 0.4, 3), floor * CFrame.new(0, 3, 4), WOOD, Enum.Material.WoodPlanks)
	for _, x in ipairs({ -1.6, 1.6 }) do
		for _, z in ipairs({ -1.1, 1.1 }) do
			P(house, Vector3.new(0.3, 3, 0.3), floor * CFrame.new(x, 1.5, 4 + z), WOOD)
		end
	end
	local bottle = P(house, Vector3.new(1, 1.6, 1), tableTop.CFrame * CFrame.new(0, 1, 0), Color3.fromRGB(220, 240, 255), Enum.Material.Glass, { Name = "Potion", Transparency = 0.4, CanCollide = false })
	local liquid = P(bottle, Vector3.new(0.8, 1.1, 0.8), bottle.CFrame * CFrame.new(0, -0.2, 0), potion.Color, Enum.Material.Neon, { CanCollide = false })
	liquid.Name = "Liquid"
	P(bottle, Vector3.new(0.4, 0.5, 0.4), bottle.CFrame * CFrame.new(0, 1, 0), WOOD, nil, { CanCollide = false })
	Util.new("PointLight", { Range = 10, Brightness = 2, Color = potion.Color, Parent = liquid })
	Util.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(potion.Color),
		LightEmission = 1,
		Size = NumberSequence.new(0.4, 0),
		Lifetime = NumberRange.new(1, 1.6),
		Rate = 8,
		Speed = NumberRange.new(1, 2),
		SpreadAngle = Vector2.new(30, 30),
		Parent = liquid,
	})
	Builder.sign(house, floor * CFrame.new(0, 11.2, -8.6), Vector2.new(9, 1.6), "🧝 Домик эльфа", nil, Color3.fromRGB(30, 80, 50))
	return bottle
end

local function santaHouse(parent: Instance, top: number)
	local c = Config.LAIR_C
	local pos = c + Vector3.new(0, top, -30)
	-- дверь смотрит на площадку с санями (+Z)
	local base = CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
	local house, floor = cabin(parent, base, 30, 20, 13, "SantaHouse", RED)
	-- труба с дымом
	local chimney = P(house, Vector3.new(3, 8, 3), floor * CFrame.new(8, 17, 4), Color3.fromRGB(150, 70, 55), Enum.Material.Brick)
	Util.new("Smoke", { Color = Color3.fromRGB(220, 220, 230), Opacity = 0.15, RiseVelocity = 6, Size = 3, Parent = chimney })
	-- гирлянда по фасаду
	local bulbs = Builder.garland(house, (floor * CFrame.new(-15, 12.5, -10.6)).Position, (floor * CFrame.new(15, 12.5, -10.6)).Position, 18, 1.2)
	Builder.animateBulbs(bulbs)
	Builder.sign(house, floor * CFrame.new(0, 10.8, -10.7), Vector2.new(14, 2), "🎅 Дом Деда Мороза", nil, Color3.fromRGB(130, 25, 30))
	-- ёлочки по бокам
	for _, x in ipairs({ -20, 20 }) do
		Builder.pine(parent, (floor * CFrame.new(x, -1, -6)).Position, 16, { lights = true, star = true, layers = 4 })
	end
end

-- Ракетная установка: площадка, вышка и ракета, из-под которой валит пар
local function rocket(parent: Instance, top: number)
	local m = Builder.model("RocketLauncher", parent)
	local base = CFrame.new(Config.LAIR_C + Vector3.new(42, top, 4))
	P(m, Vector3.new(18, 1, 18), base * CFrame.new(0, 0.5, 0), Color3.fromRGB(90, 92, 100), Enum.Material.Concrete)
	-- вышка из четырёх балок с перекладинами
	for _, x in ipairs({ 6, 9 }) do
		for _, z in ipairs({ -1.5, 1.5 }) do
			P(m, Vector3.new(0.6, 30, 0.6), base * CFrame.new(x, 16, z), Color3.fromRGB(200, 60, 50), Enum.Material.Metal)
		end
	end
	for k = 1, 6 do
		P(m, Vector3.new(3.6, 0.4, 3.6), base * CFrame.new(7.5, 2 + k * 4.5, 0), Color3.fromRGB(200, 60, 50), Enum.Material.Metal)
	end
	P(m, Vector3.new(4.5, 0.5, 1), base * CFrame.new(4.3, 22, 0), METAL, Enum.Material.Metal)
	-- ракета
	local body = CFrame.new((base * CFrame.new(0, 14, 0)).Position)
	P(m, Vector3.new(22, 6, 6), body * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 245), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	for _, y in ipairs({ -6, 4 }) do
		P(m, Vector3.new(1.4, 6.2, 6.2), body * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), RED, nil, { Shape = Enum.PartType.Cylinder })
	end
	P(m, Vector3.new(3, 5, 5), body * CFrame.new(0, 12.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 245), nil, { Shape = Enum.PartType.Cylinder })
	P(m, Vector3.new(2.4, 3.4, 3.4), body * CFrame.new(0, 14.6, 0) * CFrame.Angles(0, 0, math.rad(90)), RED, nil, { Shape = Enum.PartType.Cylinder })
	P(m, Vector3.new(2.4, 2.4, 2.4), body * CFrame.new(0, 16, 0), RED, nil, { Shape = Enum.PartType.Ball })
	local window = P(m, Vector3.new(0.4, 2, 2), body * CFrame.new(-3, 6, 0), Color3.fromRGB(150, 220, 255), Enum.Material.Neon)
	window.Name = "Porthole"
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		P(m, Vector3.new(0.5, 5, 3.4), body * CFrame.Angles(0, a, 0) * CFrame.new(0, -9, 3.6), RED)
	end
	-- пар
	local nozzle = P(m, Vector3.new(4, 1, 4), body * CFrame.new(0, -11.5, 0), Color3.fromRGB(60, 60, 66), Enum.Material.Metal)
	for _, offset in ipairs({ Vector3.new(0, -1, 0), Vector3.new(5, -1, 4), Vector3.new(-5, -1, -4) }) do
		local att = Util.new("Attachment", { Position = offset, Parent = nozzle })
		Util.new("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(240, 245, 255)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 12) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(3, 5),
			Rate = 10,
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(70, 70),
			Acceleration = Vector3.new(0, 3, 0),
			Drag = 0.6,
			RotSpeed = NumberRange.new(-30, 30),
			Parent = att,
		})
	end
	local glow = P(m, Vector3.new(1, 1, 1), base * CFrame.new(0, 2, 0), Color3.fromRGB(255, 160, 80), Enum.Material.Neon, { Transparency = 1, CanCollide = false })
	Util.new("PointLight", { Range = 26, Brightness = 1.5, Color = Color3.fromRGB(255, 170, 110), Parent = glow })
	Builder.sign(m, base * CFrame.new(-9.4, 4, 0) * CFrame.Angles(0, math.rad(90), 0), Vector2.new(10, 1.8), "🚀 Ракета гномов", nil, Color3.fromRGB(60, 20, 70))
end

-- Лаборатория: открытая сторона к центру площадки; стол с запиской и котёл
local function lab(parent: Instance, top: number): (BasePart, BasePart, BasePart)
	local m = Builder.model("Lab", parent)
	local pos = Config.LAIR_C + Vector3.new(-42, top, 4)
	local base = CFrame.lookAt(pos, Config.LAIR_C + Vector3.new(0, top, 4)) -- -Z смотрит на центр
	local w, d, h = 20, 16, 11
	P(m, Vector3.new(w, 1, d), base * CFrame.new(0, 0.5, 0), Color3.fromRGB(200, 205, 215), Enum.Material.Marble)
	P(m, Vector3.new(w, h, 1), base * CFrame.new(0, 1 + h / 2, d / 2 - 0.5), Color3.fromRGB(170, 190, 210), Enum.Material.SmoothPlastic)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1, h, d), base * CFrame.new(s * (w / 2 - 0.5), 1 + h / 2, 0), Color3.fromRGB(170, 190, 210))
	end
	local roof = P(m, Vector3.new(w + 1, 0.6, d + 1), base * CFrame.new(0, 1 + h + 0.3, 0), Color3.fromRGB(150, 210, 255), Enum.Material.Glass, { Transparency = 0.4 })
	P(m, Vector3.new(w + 1.2, 0.4, d + 1.2), roof.CFrame * CFrame.new(0, 0.5, 0), Builder.SNOW, Enum.Material.Snow, { Transparency = 0.2 })
	-- полки с колбами на задней стене
	for row = 0, 1 do
		P(m, Vector3.new(w - 4, 0.3, 1.4), base * CFrame.new(0, 5 + row * 3, d / 2 - 1.5), WOOD, Enum.Material.WoodPlanks)
		for k = 0, 6 do
			local col = Builder.LIGHT_COLORS[(k + row) % #Builder.LIGHT_COLORS + 1]
			P(m, Vector3.new(0.7, 1.2, 0.7), base * CFrame.new(-7 + k * 2.3, 5.8 + row * 3, d / 2 - 1.5), col, Enum.Material.Neon, { CanCollide = false })
		end
	end
	-- стол с запиской
	local tableTop = P(m, Vector3.new(6, 0.4, 3.4), base * CFrame.new(-5, 3.2, 1), WOOD, Enum.Material.WoodPlanks)
	for _, x in ipairs({ -2.6, 2.6 }) do
		for _, z in ipairs({ -1.4, 1.4 }) do
			P(m, Vector3.new(0.3, 3, 0.3), base * CFrame.new(-5 + x, 1.6, 1 + z), WOOD)
		end
	end
	local note = P(m, Vector3.new(1.8, 0.06, 2.4), tableTop.CFrame * CFrame.new(0, 0.24, 0) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(250, 240, 210), nil, { Name = "LairNote", CanCollide = false })
	Util.new("PointLight", { Range = 6, Brightness = 1, Color = WARM, Parent = note })
	local candle = P(m, Vector3.new(0.4, 1, 0.4), tableTop.CFrame * CFrame.new(2.2, 0.7, -0.8), Color3.fromRGB(240, 240, 230))
	Util.new("Fire", { Size = 1, Heat = 2, Parent = candle })
	-- котёл
	local cauldronPos = base * CFrame.new(5, 0, 1)
	local pot = P(m, Vector3.new(3, 5, 5), cauldronPos * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(35, 35, 40), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	pot.Name = "Cauldron"
	local brew = P(m, Vector3.new(0.4, 4.4, 4.4), cauldronPos * CFrame.new(0, 4.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 90, 200), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	brew.Name = "Brew"
	Util.new("PointLight", { Range = 14, Brightness = 1.5, Color = Color3.fromRGB(150, 110, 255), Parent = brew })
	Util.new("ParticleEmitter", {
		Name = "Bubbles",
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(180, 140, 255)),
		LightEmission = 1,
		Size = NumberSequence.new(0.5, 0),
		Lifetime = NumberRange.new(1, 2),
		Rate = 6,
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(20, 20),
		Parent = brew,
	})
	-- огонь под котлом
	local logs = P(m, Vector3.new(3, 0.6, 3), cauldronPos * CFrame.new(0, 1.2, 0), LOG, Enum.Material.Wood, { CanCollide = false })
	Util.new("Fire", { Size = 3, Heat = 4, Parent = logs })
	Builder.sign(m, base * CFrame.new(0, 1 + h - 1.6, -d / 2 - 0.2), Vector2.new(12, 1.8), "⚗ Лаборатория", nil, Color3.fromRGB(40, 60, 110))
	return note, pot, brew
end

-- Хитрый гном: колпак, борода, табличка над головой. Прыгать и смеяться его заставляют игроки (StoryView).
local GNOME_SAYS = {
	"Ха-ха! Как же хорошо, что мы подорвали Деда Мороза — Нового года не будет!",
	"Хи-хи-хи! Наша ракета попала прямо в сани!",
	"Ха-ха-ха! Все подарки теперь наши!",
	"Хе-хе! Никто не найдёт зелья!",
	"Ха-ха! Как же хорошо, что мы подорвали Деда Мороза — Нового года не будет!",
	"Хо-хо… то есть ХА-ХА-ХА! 😈",
}
local function gnome(parent: Instance, pos: Vector3, look: Vector3, i: number)
	local m = Builder.model("Gnome", parent)
	local base = CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
	local coats = { Color3.fromRGB(40, 120, 60), Color3.fromRGB(70, 50, 130), Color3.fromRGB(40, 90, 150) }
	local coat = coats[(i - 1) % #coats + 1]
	local function G(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
		return Util.part({ Size = size, CFrame = base * cf, Color = color, Shape = shape or Enum.PartType.Block, Material = mat or Enum.Material.SmoothPlastic, CanCollide = false, Parent = m })
	end
	local body = G(Vector3.new(2.4, 2.6, 2), CFrame.new(0, 1.9, 0), coat, nil, Enum.Material.Fabric)
	body.Name = "Body"
	G(Vector3.new(2.5, 0.4, 2.1), CFrame.new(0, 1.2, 0), Color3.fromRGB(60, 40, 30), nil, Enum.Material.Leather) -- пояс
	for _, x in ipairs({ -0.6, 0.6 }) do
		G(Vector3.new(0.8, 0.6, 1.2), CFrame.new(x, 0.3, -0.2), Color3.fromRGB(50, 35, 25), nil, Enum.Material.Leather)
		G(Vector3.new(0.6, 1.8, 0.6), CFrame.new(x * 2.4, 2.6, 0) * CFrame.Angles(0, 0, x > 0 and -0.9 or 0.9), coat, nil, Enum.Material.Fabric) -- руки вверх
	end
	G(Vector3.new(1.8, 1.8, 1.8), CFrame.new(0, 4, 0), Color3.fromRGB(240, 200, 170), Enum.PartType.Ball)
	G(Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 4, -0.95), Color3.fromRGB(230, 140, 130), Enum.PartType.Ball) -- нос
	G(Vector3.new(1.7, 1.4, 0.9), CFrame.new(0, 3.2, -0.6), Color3.fromRGB(245, 245, 250), nil, Enum.Material.Fabric) -- борода
	for _, x in ipairs({ -0.4, 0.4 }) do
		G(Vector3.new(0.3, 0.15, 0.1), CFrame.new(x, 4.35, -0.88) * CFrame.Angles(0, 0, x > 0 and 0.4 or -0.4), Color3.fromRGB(20, 20, 20)) -- хитрые брови
	end
	-- высокий колпак
	local hat = Color3.fromRGB(200, 30, 40)
	for k = 0, 3 do
		local w = 1.9 - k * 0.42
		G(Vector3.new(w, 0.9, w), CFrame.new(0, 5 + k * 0.85, k * 0.12), hat, nil, Enum.Material.Fabric)
	end
	G(Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 8.4, 0.5), Color3.fromRGB(255, 220, 90), Enum.PartType.Ball, Enum.Material.Neon)
	body.PivotOffset = CFrame.new(0, -1.9, 0) -- опорная точка — у ног
	m.PrimaryPart = body
	m:SetAttribute("Base", base)
	local label = Builder.billboard(body, GNOME_SAYS[(i - 1) % #GNOME_SAYS + 1], UDim2.fromOffset(300, 70), Vector3.new(0, 8.5, 0), Color3.fromRGB(255, 120, 120))
	label.Name = "GnomeSay"
	label.TextWrapped = true
end

export type LairInfo = { folder: Folder, note: BasePart, cauldron: BasePart, brew: BasePart, potions: { BasePart }, tripSleigh: BasePart }

function Lair.build(mapFolder: Instance): LairInfo
	local folder = Instance.new("Folder")
	folder.Name = "Lair"
	folder.Parent = mapFolder
	local c = Config.LAIR_C

	Util.part({
		Name = "LairGround",
		-- вплотную к земле курорта (её край — VALLEY_C.Z + 1020), без щели
		Size = Vector3.new(2040, 2, (c.Z + 700) - (Config.VALLEY_C.Z + 1020)),
		CFrame = CFrame.new(Config.VALLEY_C.X, -1, ((c.Z + 700) + (Config.VALLEY_C.Z + 1020)) / 2),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		Parent = folder,
	})
	-- невидимая стена вокруг логова
	local n = 64
	local seg = 2 * math.pi * Config.LAIR_WALL / n + 2
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * Config.LAIR_WALL, 250, math.sin(a) * Config.LAIR_WALL)
		Util.part({
			Name = "LairWall",
			Size = Vector3.new(seg, 500, 2),
			CFrame = CFrame.lookAt(p, Vector3.new(c.X, 250, c.Z)),
			Transparency = 1,
			CanQuery = false,
			CastShadow = false,
			Parent = folder,
		})
	end

	mountain()
	-- вершина: ровно на высоте LAIR_H под домом, ракетой и лабораторией (без снега сквозь полы)
	local top0 = Config.LAIR_H
	for _, box in ipairs({
		{ Vector3.new(0, 0, -30), Vector3.new(64, 0, 36) },
		{ Vector3.new(42, 0, 4), Vector3.new(26, 0, 26) },
		{ Vector3.new(-42, 0, 4), Vector3.new(28, 0, 28) },
		{ Config.ROCKET_LAIR - Config.LAIR_C - Vector3.new(0, Config.LAIR_H, 0), Vector3.new(28, 0, 28) },
	}) do
		local p = c + box[1] + Vector3.new(0, top0, 0)
		workspace.Terrain:FillBlock(CFrame.new(p + Vector3.new(0, 20, 0)), Vector3.new(box[2].X, 40, box[2].Z), Enum.Material.Air)
		workspace.Terrain:FillBlock(CFrame.new(p + Vector3.new(0, -6, 0)), Vector3.new(box[2].X, 12, box[2].Z), Enum.Material.Snow)
	end
	local top = Config.LAIR_H
	local potions = {}
	for i, potion in ipairs(Config.Potions) do
		potions[i] = elfHouse(folder, i, potion)
	end
	santaHouse(folder, top)
	rocket(folder, top)
	local note, cauldron, brew = lab(folder, top)
	-- фонари на вершине
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 + 0.3
		Builder.lamp(folder, c + Vector3.new(math.cos(a) * 60, top, math.sin(a) * 60), 10)
	end
	Builder.forest(folder, c, Config.LAIR_R0 + 10, Config.LAIR_WALL - 20, 110)

	-- гномы-злодеи: у своей ракеты, у дома и у лаборатории
	local top1 = c + Vector3.new(0, top, 0)
	for i, spot in ipairs({
		{ Vector3.new(28, 0, 18), Vector3.new(0, 0, 40) },
		{ Vector3.new(30, 0, -10), Vector3.new(0, 0, 20) },
		{ Vector3.new(54, 0, 20), Vector3.new(20, 0, 40) },
		{ Vector3.new(14, 0, -10), Vector3.new(0, 0, 40) },
		{ Vector3.new(-26, 0, -14), Vector3.new(0, 0, 30) },
		{ Vector3.new(-14, 0, 22), Vector3.new(10, 0, 50) },
	}) do
		gnome(folder, top1 + spot[1], top1 + spot[2], i)
	end

	-- сани для полёта обратно на курорт (после прохождения финальной миссии)
	local trip = SleighModel.build({ santa = false, name = "TripHomeSleigh" })
	trip:PivotTo(CFrame.new(Config.TRIP_LAIR + Vector3.new(0, Config.SLEIGH_LIFT, 0)))
	for _, d in ipairs(trip:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	trip.Parent = folder
	local tripRoot = trip.PrimaryPart :: BasePart
	Builder.billboard(tripRoot, "🛷 ДОМОЙ, НА КУРОРТ", UDim2.fromOffset(280, 46), Vector3.new(0, 9, 0), Color3.fromRGB(255, 220, 120))
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "TripHomePrompt"
	pr.ActionText = "Лететь на курорт"
	pr.ObjectText = "Сани"
	pr.HoldDuration = 0.5
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr.Parent = tripRoot

	return { folder = folder, note = note, cauldron = cauldron, brew = brew, potions = potions, tripSleigh = tripRoot }
end

return Lair
