-- Строит новогоднее лобби: площадь, большая ёлка, подарки, снеговики, фонари,
-- гирлянды, входная арка и ячейки для запуска приватных игр.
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

function LobbyMap.build(): { PadInfo }
	Builder.clearDefault()
	Builder.winterLighting(18.1)

	local map = Instance.new("Folder")
	map.Name = "Lobby"
	map.Parent = workspace
	local allBulbs = {}
	local function addBulbs(list)
		for _, b in ipairs(list) do
			table.insert(allBulbs, b)
		end
	end

	-- Земля и площадь
	Util.part({
		Name = "Ground",
		Size = Vector3.new(500, 2, 500),
		CFrame = CFrame.new(0, -1, 0),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		Parent = map,
	})
	Builder.disc(map, Vector3.new(0, 0, 10), 130, 1, 0.1, Color3.fromRGB(150, 140, 135), Enum.Material.Cobblestone)
	Builder.disc(map, Vector3.new(0, 0, 50), 34, 1, 0.3, Color3.fromRGB(120, 60, 50), Enum.Material.Brick)

	-- Точка появления
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.1, -48), Vector3.new(0, 0.1, 0))
	spawn.Color = Color3.fromRGB(200, 60, 60)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = map

	-- Большая ёлка с гирляндой и звездой
	local _, treeBulbs = Builder.pine(map, Vector3.new(0, 0.3, 50), 46, { name = "BigTree", lights = true, star = true, layers = 5 })
	addBulbs(treeBulbs)
	for i = 1, 14 do
		local a = (i / 14) * math.pi * 2
		local r = 11 + (i % 3) * 1.5
		Builder.present(map, Vector3.new(math.cos(a) * r, 0.3, 50 + math.sin(a) * r), 1.6 + (i % 3) * 0.7)
	end

	-- Входная арка с названием
	for _, x in ipairs({ -22, 22 }) do
		Util.part({
			Name = "ArchPost",
			Size = Vector3.new(2, 18, 2),
			CFrame = CFrame.new(x, 9, -28),
			Color = Builder.WOOD,
			Material = Enum.Material.Wood,
			Parent = map,
		})
		Builder.pine(map, Vector3.new(x * 1.25, 0, -28), 14)
	end
	Builder.sign(map, CFrame.new(0, 16, -28), Vector2.new(46, 6), "❄ НОВОГОДНИЙ СНЕГОПАД ❄", nil, Color3.fromRGB(150, 30, 40))
	addBulbs(Builder.garland(map, Vector3.new(-22, 13, -28.8), Vector3.new(22, 13, -28.8), 30, 1.5))

	-- Ячейки для запуска игры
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
		-- стойки и перекладина
		for _, dx in ipairs({ -Config.PAD_RADIUS - 1, Config.PAD_RADIUS + 1 }) do
			Util.part({
				Name = "Post",
				Size = Vector3.new(1, 11, 1),
				CFrame = CFrame.new(center + Vector3.new(dx, 5.5, 0)),
				Color = Color3.fromRGB(240, 240, 250),
				Material = Enum.Material.SmoothPlastic,
				Parent = padModel,
			})
			-- красные полоски как у леденца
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
		addBulbs(Builder.garland(padModel, center + Vector3.new(-Config.PAD_RADIUS - 1, 10, -0.6), center + Vector3.new(Config.PAD_RADIUS + 1, 10, -0.6), 10, 1.2))
		local label = Builder.billboard(topBar, "Свободно", UDim2.fromOffset(260, 60), Vector3.new(0, 4, 0), Color3.fromRGB(180, 255, 200))
		table.insert(pads, { index = i, center = center, ring = ring, label = label })
	end

	-- Фонари по кругу и гирлянды между ними
	local lampPositions = {}
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local pos = Vector3.new(math.cos(a) * 62, 0, 10 + math.sin(a) * 62)
		Builder.lamp(map, pos, 11)
		table.insert(lampPositions, pos)
	end
	for i = 1, #lampPositions do
		local a = lampPositions[i] + Vector3.new(0, 11, 0)
		local b = lampPositions[i % #lampPositions + 1] + Vector3.new(0, 11, 0)
		addBulbs(Builder.garland(map, a, b, 16, 2.5))
	end

	-- Снеговики
	Builder.snowman(map, Vector3.new(-40, 0, -30), 1.2, math.rad(-30))
	Builder.snowman(map, Vector3.new(40, 0, -30), 1.2, math.rad(30))
	Builder.snowman(map, Vector3.new(-30, 0, 45), 1, math.rad(-120))
	Builder.snowman(map, Vector3.new(30, 0, 45), 1, math.rad(120))

	-- Лес и горы вокруг
	Builder.forest(map, Vector3.new(0, 0, 10), 80, 220, 90)
	Builder.mountains(Vector3.new(0, 0, 10), 330)

	Builder.animateBulbs(allBulbs)
	return pads
end

return LobbyMap
