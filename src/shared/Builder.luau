-- Строитель новогодних декораций: ёлки, снеговики, подарки, фонари, гирлянды, горы.
-- Всё собирается из обычных деталей, поэтому работает сразу, без моделей из Toolbox.
local Lighting = game:GetService("Lighting")
local Util = require(script.Parent.Util)

local Builder = {}

Builder.SNOW = Color3.fromRGB(242, 246, 255)
Builder.PINE = Color3.fromRGB(32, 92, 54)
Builder.WOOD = Color3.fromRGB(110, 72, 45)
Builder.LIGHT_COLORS = {
	Color3.fromRGB(255, 60, 60),
	Color3.fromRGB(255, 200, 50),
	Color3.fromRGB(60, 220, 110),
	Color3.fromRGB(70, 150, 255),
	Color3.fromRGB(255, 110, 210),
}

local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- повернуть цилиндр «блином»

-- Убрать стандартный Baseplate и стандартные точки появления из шаблона Studio.
function Builder.clearDefault()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") then
			obj:Destroy()
		end
	end
end

local function ensure(className: string, parent: Instance): any
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local inst = Instance.new(className)
	inst.Parent = parent
	return inst
end

-- Зимнее вечернее освещение с лёгкой дымкой и свечением гирлянд.
function Builder.winterLighting(clockTime: number)
	Lighting.ClockTime = clockTime
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(70, 80, 115)
	Lighting.OutdoorAmbient = Color3.fromRGB(125, 135, 175)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6

	local atmosphere = ensure("Atmosphere", Lighting)
	atmosphere.Density = 0.33
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(200, 215, 240)
	atmosphere.Decay = Color3.fromRGB(110, 125, 180)
	atmosphere.Glare = 0.3
	atmosphere.Haze = 1.4

	local bloom = ensure("BloomEffect", Lighting)
	bloom.Intensity = 0.7
	bloom.Size = 28
	bloom.Threshold = 1.4

	local cc = ensure("ColorCorrectionEffect", Lighting)
	cc.TintColor = Color3.fromRGB(235, 241, 255)
	cc.Saturation = 0.12
	cc.Contrast = 0.08

	local rays = ensure("SunRaysEffect", Lighting)
	rays.Intensity = 0.06
end

-- Глубокая новогодняя ночь: звёзды, луна, тёмно-синие тени, сильное свечение огней.
function Builder.nightLighting()
	Lighting.ClockTime = 0.3
	Lighting.Brightness = 1.8
	Lighting.Ambient = Color3.fromRGB(62, 72, 118)
	Lighting.OutdoorAmbient = Color3.fromRGB(115, 130, 180)
	Lighting.ColorShift_Top = Color3.fromRGB(120, 140, 200)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.8
	Lighting.ExposureCompensation = 0.45
	Lighting.EnvironmentSpecularScale = 1 -- лёд и снег поблёскивают
	Lighting.ShadowSoftness = 0.25

	local sky = ensure("Sky", Lighting)
	sky.StarCount = 5000
	sky.CelestialBodiesShown = true
	sky.MoonAngularSize = 14
	sky.SunAngularSize = 0

	local atmosphere = ensure("Atmosphere", Lighting)
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.05
	atmosphere.Color = Color3.fromRGB(70, 90, 150)
	atmosphere.Decay = Color3.fromRGB(30, 40, 90)
	atmosphere.Glare = 0
	atmosphere.Haze = 0.6

	local bloom = ensure("BloomEffect", Lighting)
	bloom.Intensity = 0.35
	bloom.Size = 20
	bloom.Threshold = 1.1

	local cc = ensure("ColorCorrectionEffect", Lighting)
	cc.TintColor = Color3.fromRGB(225, 235, 255)
	cc.Saturation = 0.2
	cc.Contrast = 0.12
	cc.Brightness = 0.02

	local rays = ensure("SunRaysEffect", Lighting)
	rays.Intensity = 0

	-- лёгкое размытие вдали — глубина кадра
	local dof = ensure("DepthOfFieldEffect", Lighting)
	dof.FarIntensity = 0.12
	dof.FocusDistance = 80
	dof.InFocusRadius = 120
	dof.NearIntensity = 0
end

function Builder.model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Builder.ball(parent: Instance, pos: Vector3, size: number, color: Color3, material: Enum.Material?): Part
	return Util.part({
		Name = "Ball",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		CFrame = CFrame.new(pos),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

-- Плоский круг (диск). top — высота верхней грани.
function Builder.disc(parent: Instance, center: Vector3, diameter: number, thickness: number, top: number, color: Color3, material: Enum.Material?): Part
	return Util.part({
		Name = "Disc",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, diameter, diameter),
		CFrame = CFrame.new(center.X, top - thickness / 2, center.Z) * FLAT,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

-- Светящийся шарик гирлянды. withLight — добавить настоящий источник света.
function Builder.bulb(parent: Instance, pos: Vector3, size: number, withLight: boolean?): Part
	local color = Builder.LIGHT_COLORS[math.random(1, #Builder.LIGHT_COLORS)]
	local b = Builder.ball(parent, pos, size, color, Enum.Material.Neon)
	b.Name = "Bulb"
	b.CanCollide = false
	b.CastShadow = false
	if withLight then
		Util.new("PointLight", { Range = 5, Brightness = 0.5, Color = color, Parent = b })
	end
	return b
end

-- Ёлка из ярусов. opts: { lights = bool, star = bool }
-- Возвращает модель и список лампочек (их можно анимировать).
function Builder.pine(parent: Instance, pos: Vector3, height: number, opts: { [string]: any }?)
	local o = opts or {}
	local model = Builder.model(o.name or "Pine", parent)
	local bulbs = {}
	-- у каждой ёлки свой оттенок хвои и чуть разный поворот
	local seed = (pos.X * 12.9898 + pos.Z * 78.233) % 1
	local shade = 0.85 + seed * 0.3
	local pine = Color3.new(math.min(1, Builder.PINE.R * shade), math.min(1, Builder.PINE.G * shade), math.min(1, Builder.PINE.B * shade))
	local darker = pine:Lerp(Color3.new(0, 0.08, 0.04), 0.35)
	local spin = seed * math.pi

	local trunkH = height * 0.22
	Util.part({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(trunkH, height * 0.1, height * 0.1),
		CFrame = CFrame.new(pos + Vector3.new(0, trunkH / 2, 0)) * FLAT,
		Color = Builder.WOOD,
		Material = Enum.Material.Wood,
		Parent = model,
	})
	-- сугроб у ствола
	Util.part({
		Name = "SnowMound",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(height * 0.32, height * 0.1, height * 0.32),
		CFrame = CFrame.new(pos + Vector3.new(0, height * 0.01, 0)),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		CanCollide = false,
		Parent = model,
	})

	local layers = o.layers or 4
	local topY = 0
	for i = 1, layers do
		local t = (i - 1) / layers
		local w = height * 0.6 * (1 - t * 0.78)
		local h = height * 0.2
		local y = trunkH * 0.7 + t * height * 0.62 + h / 2
		topY = y + h / 2
		local cf = CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, spin + ((i % 2 == 0) and math.rad(22.5) or 0), 0)
		-- ярус — восьмигранник из двух повёрнутых брусков, нижний темнее
		Util.part({ Name = "Leaves", Size = Vector3.new(w, h, w), CFrame = cf, Color = pine, Material = Enum.Material.Grass, Parent = model })
		Util.part({ Name = "Leaves", Size = Vector3.new(w * 0.92, h * 0.9, w * 0.92), CFrame = cf * CFrame.Angles(0, math.rad(45), 0) * CFrame.new(0, -h * 0.04, 0), Color = darker, Material = Enum.Material.Grass, Parent = model })
		-- снежная шапка: круглая, с краем, свисающим на ветки
		Util.part({
			Name = "SnowCap",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, w * 0.82, w * 0.82),
			CFrame = CFrame.new(cf.Position + Vector3.new(0, h / 2 + 0.2, 0)) * FLAT,
			Color = Builder.SNOW,
			Material = Enum.Material.Snow,
			CanCollide = false,
			Parent = model,
		})
		Util.part({
			Name = "SnowCap",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(w * 0.55, 0.9, w * 0.55),
			CFrame = CFrame.new(cf.Position + Vector3.new(0, h / 2 + 0.45, 0)),
			Color = Builder.SNOW,
			Material = Enum.Material.Snow,
			CanCollide = false,
			Parent = model,
		})
		if o.lights then
			-- лампочки на четырёх гранях яруса
			local perSide = math.max(2, math.floor(w / 3.5))
			local bulbSize = math.clamp(height * 0.03, 0.5, 1.3)
			for side = 0, 3 do
				local faceCf = cf * CFrame.Angles(0, side * math.pi / 2, 0)
				for k = 1, perSide do
					local along = (k - 0.5) / perSide - 0.5
					local local_ = Vector3.new(along * w * 0.9, (math.random() - 0.5) * h * 0.6, w / 2 + bulbSize * 0.3)
					local bulb = Builder.bulb(model, faceCf:PointToWorldSpace(local_), bulbSize, (k + side) % 3 == 0)
					table.insert(bulbs, bulb)
				end
			end
		end
	end

	if o.star then
		local starSize = math.max(1.5, height * 0.07)
		local star = Builder.ball(model, pos + Vector3.new(0, topY + starSize * 0.6, 0), starSize, Color3.fromRGB(255, 215, 80), Enum.Material.Neon)
		star.Name = "Star"
		Util.new("PointLight", { Range = 22, Brightness = 1.2, Color = Color3.fromRGB(255, 220, 140), Parent = star })
		Util.new("Sparkles", { SparkleColor = Color3.fromRGB(255, 230, 150), Parent = star })
	end

	return model, bulbs
end

function Builder.snowman(parent: Instance, pos: Vector3, scale: number?, facing: number?)
	local s = scale or 1
	local m = Builder.model("Snowman", parent)
	local base = CFrame.new(pos) * CFrame.Angles(0, facing or 0, 0)
	local function at(x, y, z)
		return base:PointToWorldSpace(Vector3.new(x, y, z) * s)
	end
	Builder.ball(m, at(0, 2, 0), 4 * s, Builder.SNOW, Enum.Material.Snow)
	Builder.ball(m, at(0, 5, 0), 3 * s, Builder.SNOW, Enum.Material.Snow)
	Builder.ball(m, at(0, 7.4, 0), 2.2 * s, Builder.SNOW, Enum.Material.Snow)
	-- глаза, морковка, шапка, шарф
	Builder.ball(m, at(-0.4, 7.7, -1), 0.3 * s, Color3.new(0.05, 0.05, 0.05))
	Builder.ball(m, at(0.4, 7.7, -1), 0.3 * s, Color3.new(0.05, 0.05, 0.05))
	Util.part({
		Name = "Carrot",
		Size = Vector3.new(0.3, 0.3, 1.2) * s,
		CFrame = CFrame.new(at(0, 7.35, -1.4)) * (base - base.Position),
		Color = Color3.fromRGB(255, 130, 30),
		Parent = m,
	})
	Util.part({
		Name = "Hat",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 1.6, 1.6) * s,
		CFrame = CFrame.new(at(0, 8.9, 0)) * FLAT,
		Color = Color3.fromRGB(25, 25, 30),
		Parent = m,
	})
	Util.part({
		Name = "Scarf",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 2.6, 2.6) * s,
		CFrame = CFrame.new(at(0, 6.4, 0)) * FLAT,
		Color = Color3.fromRGB(210, 40, 50),
		Material = Enum.Material.Fabric,
		Parent = m,
	})
	return m
end

function Builder.present(parent: Instance, pos: Vector3, size: number, color: Color3?)
	local m = Builder.model("Present", parent)
	local boxColor = color or Builder.LIGHT_COLORS[math.random(1, #Builder.LIGHT_COLORS)]
	local ribbon = Color3.fromRGB(255, 240, 200)
	local cf = CFrame.new(pos + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, math.random() * math.pi, 0)
	Util.part({ Name = "Box", Size = Vector3.new(size, size, size), CFrame = cf, Color = boxColor, Parent = m })
	Util.part({ Name = "Ribbon", Size = Vector3.new(size * 1.02, size * 1.02, size * 0.18), CFrame = cf, Color = ribbon, Parent = m })
	Util.part({ Name = "Ribbon", Size = Vector3.new(size * 0.18, size * 1.02, size * 1.02), CFrame = cf, Color = ribbon, Parent = m })
	Builder.ball(m, cf.Position + Vector3.new(0, size / 2 + size * 0.12, 0), size * 0.3, ribbon)
	return m
end

function Builder.lamp(parent: Instance, pos: Vector3, height: number?)
	local h = height or 10
	local m = Builder.model("Lamp", parent)
	local IRON = Color3.fromRGB(35, 35, 40)
	-- кованый столб: основание, столб, кольцо, фонарь с крышкой
	Util.part({ Name = "Foot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 1.4, 1.4), CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0)) * FLAT, Color = IRON, Material = Enum.Material.Metal, Parent = m })
	Util.part({ Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.5, 0.5), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * FLAT, Color = IRON, Material = Enum.Material.Metal, Parent = m })
	Util.part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 0.9, 0.9), CFrame = CFrame.new(pos + Vector3.new(0, h * 0.6, 0)) * FLAT, Color = Color3.fromRGB(200, 160, 60), Material = Enum.Material.Metal, Parent = m })
	Util.part({ Name = "Cage", Size = Vector3.new(1.6, 0.25, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, h - 0.1, 0)), Color = IRON, Material = Enum.Material.Metal, Parent = m })
	local glow = Builder.ball(m, pos + Vector3.new(0, h + 0.75, 0), 1.25, Color3.fromRGB(255, 205, 140), Enum.Material.Neon)
	glow.Name = "Glow"
	glow.Transparency = 0.15
	Util.part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 2, 2), CFrame = CFrame.new(pos + Vector3.new(0, h + 1.6, 0)) * FLAT, Color = IRON, Material = Enum.Material.Metal, Parent = m })
	Util.part({ Name = "CapSnow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.9, 0.5, 1.9), CFrame = CFrame.new(pos + Vector3.new(0, h + 1.85, 0)), Color = Builder.SNOW, Material = Enum.Material.Snow, CanCollide = false, Parent = m })
	Util.new("PointLight", { Range = 22, Brightness = 0.9, Color = Color3.fromRGB(255, 205, 140), Parent = glow })
	-- тёплое пятно света на снегу под фонарём
	Util.new("SpotLight", { Range = h + 8, Brightness = 1.4, Angle = 80, Face = Enum.NormalId.Bottom, Color = Color3.fromRGB(255, 200, 130), Parent = glow })
	return m
end

-- Гирлянда между двумя точками с провисанием.
function Builder.garland(parent: Instance, a: Vector3, b: Vector3, count: number, sag: number?)
	local bulbs = {}
	for i = 0, count do
		local t = i / count
		local p = a:Lerp(b, t) - Vector3.new(0, (sag or 1.5) * math.sin(math.pi * t), 0)
		table.insert(bulbs, Builder.bulb(parent, p, 0.55, i % 4 == 0))
	end
	return bulbs
end

-- Гирлянды переливаются разными цветами.
function Builder.animateBulbs(bulbs: { BasePart })
	task.spawn(function()
		local step = 0
		while true do
			step += 1
			for i, bulb in ipairs(bulbs) do
				if bulb.Parent then
					local color = Builder.LIGHT_COLORS[(i + step) % #Builder.LIGHT_COLORS + 1]
					bulb.Color = color
					local light = bulb:FindFirstChildOfClass("PointLight")
					if light then
						light.Color = color
					end
				end
			end
			task.wait(0.7)
		end
	end)
end

-- Табличка с надписью на передней стороне (передняя сторона смотрит на -Z).
function Builder.sign(parent: Instance, cf: CFrame, size: Vector2, text: string, textColor: Color3?, bgColor: Color3?)
	local board = Util.part({
		Name = "Sign",
		Size = Vector3.new(size.X, size.Y, 0.6),
		CFrame = cf,
		Color = bgColor or Color3.fromRGB(120, 40, 40),
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	local gui = Util.new("SurfaceGui", {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40,
		LightInfluence = 0,
		Parent = board,
	})
	Util.new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = textColor or Color3.fromRGB(255, 245, 220),
		Parent = gui,
	}, {
		Util.new("UIPadding", {
			PaddingLeft = UDim.new(0.04, 0),
			PaddingRight = UDim.new(0.04, 0),
			PaddingTop = UDim.new(0.08, 0),
			PaddingBottom = UDim.new(0.08, 0),
		}),
		Util.new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(60, 20, 20) }),
	})
	return board
end

-- Надпись, висящая в воздухе над объектом.
function Builder.billboard(adornee: BasePart, text: string, size: UDim2, offset: Vector3, color: Color3?): TextLabel
	-- размер в стадах (а не в пикселях): вдали надпись уменьшается, как обычный предмет
	if size.X.Scale == 0 and size.Y.Scale == 0 then
		size = UDim2.fromScale(size.X.Offset / 20, size.Y.Offset / 20)
	end
	local gui = Util.new("BillboardGui", {
		Size = size,
		StudsOffsetWorldSpace = offset,
		AlwaysOnTop = false,
		MaxDistance = 250,
		LightInfluence = 0,
		Parent = adornee,
	})
	return Util.new("TextLabel", {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = color or Color3.new(1, 1, 1),
		Parent = gui,
	}, {
		Util.new("UIStroke", { Thickness = 2.5, Color = Color3.fromRGB(20, 30, 60) }),
	})
end

-- Кольцо гор вокруг центра. gapAngle — направление (в градусах), где оставить проход.
-- Возвращает вершины гор: { pos = центр горы на земле, r = радиус }.
function Builder.mountains(center: Vector3, distance: number, gapAngle: number?, step: number?): { any }
	local terrain = workspace.Terrain
	local rng = Random.new(2025)
	local peaks = {}
	local st = step or 15
	for deg = 0, 360 - st, st do
		local skip = false
		if gapAngle then
			local diff = math.abs(((deg - gapAngle + 180) % 360) - 180)
			skip = diff < 22
		end
		if not skip then
			local a = math.rad(deg + rng:NextNumber(-5, 5))
			local r = rng:NextNumber(70, 115)
			local d = distance + rng:NextNumber(-20, 40)
			local pos = center + Vector3.new(math.cos(a) * d, -r * 0.35, math.sin(a) * d)
			terrain:FillBall(pos, r, Enum.Material.Rock)
			terrain:FillBall(pos + Vector3.new(0, r * 0.42, 0), r * 0.68, Enum.Material.Snow)
			table.insert(peaks, { pos = Vector3.new(pos.X, 0, pos.Z), r = r })
		end
	end
	return peaks
end

-- Горы по готовому списку {x, z, r} (Config.Mountains — одинаковый у сервера и игроков).
function Builder.mountainsFrom(list: { any })
	local terrain = workspace.Terrain
	for _, mt in ipairs(list) do
		local pos = Vector3.new(mt.x, -mt.r * 0.35, mt.z)
		terrain:FillBall(pos, mt.r, Enum.Material.Rock)
		terrain:FillBall(pos + Vector3.new(0, mt.r * 0.42, 0), mt.r * 0.68, Enum.Material.Snow)
	end
end

-- Лес из заснеженных ёлок. isFree(pos) решает, можно ли ставить дерево в этой точке.
function Builder.forest(parent: Instance, center: Vector3, minR: number, maxR: number, count: number, isFree: ((Vector3) -> boolean)?)
	local rng = Random.new(77)
	local placed = 0
	local tries = 0
	while placed < count and tries < count * 6 do
		tries += 1
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(minR, maxR)
		local pos = center + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if not isFree or isFree(pos) then
			Builder.pine(parent, pos, rng:NextNumber(14, 30))
			placed += 1
		end
	end
end

return Builder
