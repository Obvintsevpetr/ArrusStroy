-- Солнечный город: дорога с участками по обе стороны, тротуары, пальмы, дома вокруг.
-- Смена дня и ночи: атрибуты workspace Day (номер дня) и Clock (часы 0..24).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Parts = require(Shared.Parts)
local ItemModels = require(Shared.ItemModels)
local City = require(script.Parent.City)
local P = Parts.P

local World = {}

local M = Enum.Material
local ASPHALT = Color3.fromRGB(60, 62, 68)
local SIDEWALK = Color3.fromRGB(205, 200, 190)
local GRASS = Color3.fromRGB(110, 190, 90)
local LINE = Color3.fromRGB(245, 245, 240)

World.folder = nil :: Folder?
World.onNewDay = nil :: ((number) -> ())?

local function palm(parent: Instance, pos: Vector3, h: number, seed: number)
	local rng = Random.new(seed)
	local m = Instance.new("Model")
	m.Name = "Palm"
	local lean = rng:NextNumber(-0.12, 0.12)
	local seg = math.floor(h / 1.6)
	local top = pos
	for k = 0, seg - 1 do
		local p = pos + Vector3.new(lean * k * 1.6 * 0.3 * k / seg, 0.8 + k * 1.6, 0)
		Parts.cylY(m, 1.7, 1.25 - k * 0.04, CFrame.new(p), k % 2 == 0 and Color3.fromRGB(140, 105, 70) or Color3.fromRGB(122, 92, 60), M.Wood)
		top = p
	end
	top += Vector3.new(0, 1, 0)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + rng:NextNumber(0, 0.3)
		local cf = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-18), 0, 0) * CFrame.new(0, 0, -3.4)
		P(m, Vector3.new(1.7, 0.2, 7), cf, Color3.fromRGB(60, 165, 75), M.Grass, { CanCollide = false })
		P(m, Vector3.new(1.2, 0.18, 4), cf * CFrame.new(0, -0.7, -4.6) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(70, 180, 85), M.Grass, { CanCollide = false })
	end
	for k = 0, 2 do
		Parts.ball(m, 0.9, CFrame.new(top + Vector3.new(math.cos(k * 2) * 0.7, -0.8, math.sin(k * 2) * 0.7)), Color3.fromRGB(110, 80, 40))
	end
	m.Parent = parent
end

-- Дом на фоне: несколько этажей, окна, крыша
local function building(parent: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3, seed: number)
	local rng = Random.new(seed)
	local m = Instance.new("Model")
	m.Name = "Building"
	P(m, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), color, M.SmoothPlastic)
	P(m, Vector3.new(w + 1, 1, d + 1), cf * CFrame.new(0, h + 0.5, 0), Color3.fromRGB(220, 220, 215), M.Concrete)
	local floors = math.floor((h - 2) / 7)
	local cols = math.floor(w / 7)
	for f = 0, floors - 1 do
		for c = 0, cols - 1 do
			local x = -w / 2 + 3.5 + c * 7
			local y = 4 + f * 7
			-- у входа окна нет
			if f == 0 and math.abs(x) < 4 then
				continue
			end
			-- свет в окнах зажигает клиент (NightLights), когда темнеет
			local lit = rng:NextNumber() < 0.45
			local win = P(m, Vector3.new(3.6, 4, 0.3), cf * CFrame.new(x, y, -d / 2 - 0.1), Color3.fromRGB(90, 140, 190), M.Glass, { Name = lit and "NightWindow" or "Window", CanCollide = false })
			if lit then
				win:SetAttribute("Night", true)
			end
		end
	end
	-- пояса между этажами, цоколь, углы, окна на торцах
	local trimC = color:Lerp(Color3.new(1, 1, 1), 0.55)
	local soft = { CanCollide = false, CastShadow = false }
	P(m, Vector3.new(w + 0.5, 2.2, d + 0.5), cf * CFrame.new(0, 1.1, 0), Color3.fromRGB(125, 122, 125), M.Slate)
	for f = 0, floors - 1 do
		P(m, Vector3.new(w + 0.5, 0.35, d + 0.5), cf * CFrame.new(0, 1.75 + f * 7, 0), trimC, M.Concrete, table.clone(soft))
		P(m, Vector3.new(w + 0.12, 3, 4), cf * CFrame.new(0, 4.3 + f * 7, -d / 4), Color3.fromRGB(90, 140, 190), M.Glass, table.clone(soft))
	end
	for side = -1, 1, 2 do
		P(m, Vector3.new(1.4, h, 0.5), cf * CFrame.new(side * (w / 2 - 0.6), h / 2, -d / 2 - 0.1), trimC, M.Concrete, table.clone(soft))
	end
	-- балконы на одной колонне окон (плита, ограждение, цветы)
	local bc = rng:NextInteger(0, math.max(0, cols - 1))
	for f = 1, floors - 1 do
		local b = cf * CFrame.new(-w / 2 + 3.5 + bc * 7, 1.9 + f * 7, -d / 2 - 1.1)
		P(m, Vector3.new(5.4, 0.35, 2.2), b, Color3.fromRGB(225, 225, 222), M.Concrete, { CanCollide = false })
		P(m, Vector3.new(5.4, 1.5, 0.2), b * CFrame.new(0, 0.9, -1), trimC, M.SmoothPlastic, table.clone(soft))
		if (f + seed) % 2 == 0 then
			P(m, Vector3.new(4.4, 0.6, 0.5), b * CFrame.new(0, 1.9, -1), f % 2 == 0 and Color3.fromRGB(255, 110, 150) or Color3.fromRGB(80, 175, 85), M.Grass, table.clone(soft))
		end
	end
	-- крыша: бак для воды или кондиционер, выход, антенна
	if seed % 2 == 0 then
		Parts.cylY(m, 5, 5, cf * CFrame.new(w / 4, h + 5, 3), Color3.fromRGB(150, 105, 70), M.WoodPlanks)
		Parts.cylY(m, 0.6, 5.6, cf * CFrame.new(w / 4, h + 7.7, 3), Color3.fromRGB(95, 70, 55), M.Metal)
		P(m, Vector3.new(4, 2, 4), cf * CFrame.new(w / 4, h + 1.7, 3), Color3.fromRGB(80, 84, 92), M.Metal)
	else
		P(m, Vector3.new(5, 2.6, 4), cf * CFrame.new(w / 4, h + 2.2, 2), Color3.fromRGB(200, 205, 210), M.Metal)
	end
	P(m, Vector3.new(5, 4.5, 5), cf * CFrame.new(-w / 4, h + 3.1, 4), trimC, M.SmoothPlastic)
	Parts.cylY(m, 8, 0.25, cf * CFrame.new(-w / 4, h + 9, 4), Color3.fromRGB(180, 185, 195), M.Metal, table.clone(soft))
	-- навес и вход
	P(m, Vector3.new(8, 0.4, 3), cf * CFrame.new(0, 7.5, -d / 2 - 1.5), Color3.fromRGB(255, 120, 90), M.SmoothPlastic)
	P(m, Vector3.new(4, 6, 0.3), cf * CFrame.new(0, 3, -d / 2 - 0.1), Color3.fromRGB(70, 50, 40), M.Wood)
	m.Parent = parent
end

local function build(): Folder
	local f = Instance.new("Folder")
	f.Name = "City"
	f.Parent = workspace
	local half = 1000
	local span = half * 2
	local roadHalf = Config.ROAD_HALF
	local sw = Config.SIDEWALK
	-- земля
	P(f, Vector3.new(2040, 2, 1000), CFrame.new(0, -1.05, 0), GRASS, M.Grass, { Name = "Ground" })
	-- дорога
	P(f, Vector3.new(span, 0.4, roadHalf * 2), CFrame.new(0, 0.05, 0), ASPHALT, M.Asphalt, { Name = "Road" })
	-- разметка: сплошная по центру, пунктир по полосам
	P(f, Vector3.new(span, 0.42, 0.35), CFrame.new(0, 0.06, 0.35), Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false })
	P(f, Vector3.new(span, 0.42, 0.35), CFrame.new(0, 0.06, -0.35), Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false })
	for x = -half, half, 14 do
		for _, z in ipairs({ -roadHalf + 0.6, roadHalf - 0.6 }) do
			P(f, Vector3.new(6, 0.42, 0.3), CFrame.new(x, 0.06, z), LINE, M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- тротуары и бордюры
	for side = -1, 1, 2 do
		P(f, Vector3.new(span, 0.7, sw), CFrame.new(0, 0.2, side * (roadHalf + sw / 2)), SIDEWALK, M.Concrete, { Name = "Sidewalk" })
		P(f, Vector3.new(span, 0.75, 0.5), CFrame.new(0, 0.22, side * (roadHalf + 0.25)), Color3.fromRGB(235, 235, 230), M.Concrete)
	end
	-- пальмы вдоль тротуара (между участками)
	local seed = 1
	local gaps = { -387, -190, 0, 190, 387 }
	for _, x in ipairs(gaps) do
		for side = -1, 1, 2 do
			for dx = -12, 12, 12 do
				local px = x + dx
				if Config.sidewalkFree(px, side, 2) and not (x == 0 and dx == 0) then
					seed += 1
					palm(f, Vector3.new(px, 0.5, side * (roadHalf + sw / 2)), 12 + (seed % 3) * 2, seed)
				end
			end
		end
	end
	-- светофорные столбы с фонарями по краям участков
	for x = -400, 400, 50 do
		for side = -1, 1, 2 do
			if not Config.sidewalkFree(x, side, 2) then
				continue
			end
			local lamp = ItemModels.build("lamp")
			lamp:PivotTo(CFrame.new(x, 0.55, side * (roadHalf + 1.2)) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0))
			lamp:ScaleTo(1.4)
			lamp.Parent = f
		end
	end
	-- дома на фоне: за участками
	local colors = {
		Color3.fromRGB(255, 220, 180), Color3.fromRGB(180, 220, 255), Color3.fromRGB(255, 190, 200),
		Color3.fromRGB(200, 240, 200), Color3.fromRGB(250, 240, 200), Color3.fromRGB(220, 200, 255),
	}
	local back = roadHalf + sw + Config.PLOT_D + 30
	for side = -1, 1, 2 do
		local x = -860
		local k = 0
		while x < 860 do
			k += 1
			local w = 26 + (k * 7) % 18
			local h = 26 + (k * 13) % 40
			if math.abs(math.abs(x + w / 2) - City.CROSS_X) > City.CROSS_HALF + w / 2 + 8 then
				local cf = CFrame.new(x + w / 2, 0, side * (back + 14)) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0)
				building(f, cf, w, 22, h, colors[(k % #colors) + 1], k * 31 + side)
			end
			x += w + 6
		end
	end
	-- концы улицы: дома поперёк, чтобы мир казался закрытым
	for side = -1, 1, 2 do
		for k = 0, 3 do
			local cf = CFrame.new(side * (half - 80), 0, -90 + k * 60) * CFrame.Angles(0, side > 0 and math.pi / 2 or -math.pi / 2, 0)
			building(f, cf, 50, 30, 40 + k * 10, colors[k + 1], 900 + k + side)
		end
	end
	City.build(f)
	-- точка появления: середина тротуара
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.4, 4)
	spawn.CFrame = CFrame.new(Config.PLOT_SPACING / 2, 0.6, roadHalf + sw / 2)
	spawn.Color = Color3.fromRGB(60, 200, 220)
	spawn.Material = M.Neon
	spawn.Transparency = 0.4
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = f
	return f
end

local function setupLighting()
	Lighting.ClockTime = Config.DAY_START_HOUR
	Lighting.Brightness = 2.2
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.8
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
	Lighting.Ambient = Color3.fromRGB(70, 70, 80)
	Lighting.GeographicLatitude = 30
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.25
	atmo.Haze = 0.6
	atmo.Color = Color3.fromRGB(200, 225, 255)
	atmo.Decay = Color3.fromRGB(110, 150, 200)
	atmo.Glare = 0.2
	atmo.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 9
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 26
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Color"
	cc.Saturation = 0.12
	cc.Contrast = 0.06
	cc.Brightness = 0.02
	cc.Parent = Lighting
	-- облака
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = Instance.new("Clouds")
		clouds.Cover = 0.55
		clouds.Density = 0.5
		clouds.Color = Color3.fromRGB(255, 255, 255)
		clouds.Parent = terrain
	end
	local sun = Instance.new("SunRaysEffect")
	sun.Intensity = 0.04
	sun.Spread = 0.6
	sun.Parent = Lighting
end

-- Ночь: 21..6 часов
function World.isNight(clock: number?): boolean
	local c = clock or Lighting.ClockTime
	return c >= 20.5 or c < 6
end

local function dayCycle()
	local day = 1
	workspace:SetAttribute("Day", day)
	local hoursPerSec = 24 / Config.DAY_LENGTH
	local clock = Config.DAY_START_HOUR
	local wasNight = nil
	while true do
		local dt = task.wait(0.25)
		clock += dt * hoursPerSec
		if clock >= 24 then
			clock -= 24
		end
		-- новый рабочий день начинается в 8 утра
		local prev = workspace:GetAttribute("Clock") or clock
		if prev < Config.DAY_START_HOUR and clock >= Config.DAY_START_HOUR then
			day += 1
			workspace:SetAttribute("Day", day)
			if World.onNewDay then
				task.spawn(World.onNewDay, day)
			end
		end
		workspace:SetAttribute("Clock", clock)
		Lighting.ClockTime = clock
		local night = World.isNight(clock)
		if night ~= wasNight then
			wasNight = night
			-- яркость, окна, вывески и фонари плавно меняет клиент (NightLights)
			workspace:SetAttribute("Night", night)
		end
	end
end

function World.start()
	setupLighting()
	World.folder = build()
	City.start()
	task.spawn(dayCycle)
end

return World
