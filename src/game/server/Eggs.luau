-- Пасхалки на вершинах гор: фигурка + золотая снежинка. Подошёл к снежинке — получил монеты.
-- Найденные секреты хранятся в атрибуте игрока "Eggs" ("0101…") и в ячейке сохранения.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Builder = require(Shared.Builder)
local Lang = require(Shared.Lang)

local Eggs = {}

local GOLD = Color3.fromRGB(255, 205, 60)
local PICK_RADIUS = 11

-- Обработчик награды задаёт сервер игры: (player, coins) -> ()
Eggs.onReward = nil :: ((Player, number) -> ())?
Eggs.notify = nil :: ((Player, string) -> ())?

local flakes: { Vector3 } = {}

-- ---------------- фигурки ----------------
local function P(m: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
	return Util.part({
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Shape = shape or Enum.PartType.Block,
		Parent = m,
	})
end

local BUILD = {}

function BUILD.yeti(m: Model, base: CFrame)
	local fur = Color3.fromRGB(235, 242, 255)
	local skin = Color3.fromRGB(120, 170, 220)
	P(m, Vector3.new(7, 9, 5), base * CFrame.new(0, 5.5, 0), fur, Enum.Material.Fabric)
	P(m, Vector3.new(5, 5, 4.4), base * CFrame.new(0, 12, 0), fur, Enum.Material.Fabric)
	P(m, Vector3.new(3.4, 2.6, 0.4), base * CFrame.new(0, 11.8, -2.2), skin)
	for _, x in ipairs({ -0.8, 0.8 }) do
		P(m, Vector3.new(0.6, 0.6, 0.2), base * CFrame.new(x, 12.3, -2.45), Color3.new(0.05, 0.05, 0.1))
	end
	P(m, Vector3.new(1.6, 0.4, 0.2), base * CFrame.new(0, 11, -2.45), Color3.fromRGB(40, 30, 60))
	-- одна рука машет вверх
	P(m, Vector3.new(2, 7, 2), base * CFrame.new(-4.4, 5, 0), fur, Enum.Material.Fabric)
	P(m, Vector3.new(2, 7, 2), base * CFrame.new(4.6, 11, 0) * CFrame.Angles(0, 0, math.rad(-150)), fur, Enum.Material.Fabric)
	for _, x in ipairs({ -1.8, 1.8 }) do
		P(m, Vector3.new(2.4, 2, 3.2), base * CFrame.new(x, 1, -0.4), fur, Enum.Material.Fabric)
	end
end

function BUILD.sleigh(m: Model, base: CFrame)
	local red = Color3.fromRGB(200, 30, 40)
	P(m, Vector3.new(6, 2.6, 10), base * CFrame.new(0, 2.3, 0), red)
	P(m, Vector3.new(6, 3, 1), base * CFrame.new(0, 4.4, 4.6), red)
	P(m, Vector3.new(6.2, 0.5, 0.5), base * CFrame.new(0, 3.7, -4.9), GOLD, Enum.Material.Metal)
	for _, x in ipairs({ -2.6, 2.6 }) do
		P(m, Vector3.new(0.5, 0.5, 12), base * CFrame.new(x, 0.6, -0.5), GOLD, Enum.Material.Metal)
		P(m, Vector3.new(0.5, 2, 0.5), base * CFrame.new(x, 1.3, -6.2), GOLD, Enum.Material.Metal)
	end
	Builder.ball(m, (base * CFrame.new(0, 5.4, 1.5)).Position, 4.2, Color3.fromRGB(150, 100, 60), Enum.Material.Fabric)
	Builder.present(m, (base * CFrame.new(-1.5, 3.6, -2.5)).Position, 1.6)
	Builder.present(m, (base * CFrame.new(1.5, 3.6, -2)).Position, 1.3)
end

function BUILD.igloo(m: Model, base: CFrame)
	local ice = Color3.fromRGB(225, 238, 255)
	Builder.ball(m, base.Position, 14, ice, Enum.Material.Ice)
	P(m, Vector3.new(4.6, 4.6, 5), base * CFrame.new(0, 2.3, -7), ice, Enum.Material.Ice)
	P(m, Vector3.new(3, 3.6, 0.3), base * CFrame.new(0, 1.8, -9.55), Color3.fromRGB(25, 35, 60))
	local glow = P(m, Vector3.new(1, 1, 1), base * CFrame.new(0, 3, 0), Color3.fromRGB(255, 180, 90), Enum.Material.Neon)
	glow.Transparency = 1
	Util.new("PointLight", { Range = 16, Brightness = 2, Color = Color3.fromRGB(255, 170, 80), Parent = glow })
end

function BUILD.penguins(m: Model, base: CFrame)
	for i, off in ipairs({ Vector3.new(-3, 0, 0), Vector3.new(0, 0, -1.5), Vector3.new(3, 0, 0.5) }) do
		local s = i == 2 and 1.3 or 1
		local cf = base * CFrame.new(off) * CFrame.Angles(0, math.rad((i - 2) * 25), 0)
		P(m, Vector3.new(2.2, 3, 2) * s, cf * CFrame.new(0, 1.5 * s, 0), Color3.fromRGB(25, 28, 40), nil, Enum.PartType.Ball)
		P(m, Vector3.new(1.6, 2.2, 0.6) * s, cf * CFrame.new(0, 1.4 * s, -0.75 * s), Color3.new(1, 1, 1), nil, Enum.PartType.Ball)
		P(m, Vector3.new(1.6, 1.6, 1.6) * s, cf * CFrame.new(0, 3.4 * s, 0), Color3.fromRGB(25, 28, 40), nil, Enum.PartType.Ball)
		P(m, Vector3.new(0.4, 0.25, 0.8) * s, cf * CFrame.new(0, 3.3 * s, -0.9 * s), Color3.fromRGB(255, 150, 30))
		P(m, Vector3.new(1, 0.3, 1) * s, cf * CFrame.new(0, 0.15, -0.4 * s), Color3.fromRGB(255, 150, 30))
	end
	Util.part({
		Size = Vector3.new(0.4, 8, 8),
		CFrame = base * CFrame.new(0, 0.2, 2) * CFrame.Angles(0, 0, math.rad(90)),
		Shape = Enum.PartType.Cylinder,
		Color = Color3.fromRGB(150, 205, 245),
		Material = Enum.Material.Ice,
		Parent = m,
	})
end

function BUILD.chest(m: Model, base: CFrame)
	local wood = Color3.fromRGB(110, 65, 30)
	P(m, Vector3.new(6, 3.4, 4), base * CFrame.new(0, 1.7, 0), wood, Enum.Material.Wood)
	P(m, Vector3.new(6.2, 0.5, 4.2), base * CFrame.new(0, 3.2, 0), GOLD, Enum.Material.Metal)
	P(m, Vector3.new(6, 0.6, 4), base * CFrame.new(0, 4.6, 2.2) * CFrame.Angles(math.rad(-70), 0, 0), wood, Enum.Material.Wood)
	for k = 1, 9 do
		local x, z = ((k - 1) % 3 - 1) * 1.6, (((k - 1) // 3) - 1) * 1.1
		local coin = P(m, Vector3.new(0.25, 1.1, 1.1), base * CFrame.new(x, 3.5 + (k % 2) * 0.3, z) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Enum.Material.Neon, Enum.PartType.Cylinder)
		coin.CanCollide = false
	end
	local glow = P(m, Vector3.new(1, 1, 1), base * CFrame.new(0, 5, 0), GOLD, Enum.Material.Neon)
	glow.Transparency = 1
	Util.new("PointLight", { Range = 14, Brightness = 2, Color = GOLD, Parent = glow })
end

function BUILD.giant(m: Model, base: CFrame)
	Builder.snowman(m, base.Position, 2.6, math.rad(180))
end

function BUILD.goldtree(m: Model, base: CFrame)
	local tree = Builder.pine(m, base.Position, 22, { lights = true, star = true, layers = 4, name = "GoldTree" })
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Leaves" then
			d.Color = Color3.fromRGB(235, 185, 40)
			d.Material = Enum.Material.Foil
		end
	end
end

function BUILD.crystal(m: Model, base: CFrame)
	local rng = Random.new(5)
	for k = 1, 7 do
		local h = rng:NextNumber(5, 12)
		local a = math.rad(k * 51)
		local cf = base * CFrame.new(math.cos(a) * 2, h / 2 - 0.5, math.sin(a) * 2) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), a, rng:NextNumber(-0.4, 0.4))
		local c = P(m, Vector3.new(1.6, h, 1.6), cf, Color3.fromRGB(120, 230, 255), Enum.Material.Glass)
		c.Transparency = 0.25
	end
	local glow = P(m, Vector3.new(1.5, 1.5, 1.5), base * CFrame.new(0, 3, 0), Color3.fromRGB(150, 240, 255), Enum.Material.Neon)
	Util.new("PointLight", { Range = 18, Brightness = 2.5, Color = Color3.fromRGB(120, 230, 255), Parent = glow })
end

-- Золотая снежинка: три перекрещённые палочки + свет + искры.
local function makeFlake(parent: Instance, pos: Vector3, id: number): Model
	local m = Builder.model("EggFlake", parent)
	m:SetAttribute("EggId", id)
	local core = P(m, Vector3.new(1.4, 1.4, 1.4), CFrame.new(pos), GOLD, Enum.Material.Neon, Enum.PartType.Ball)
	core.Name = "Core"
	for k = 0, 2 do
		local arm = P(m, Vector3.new(0.5, 6, 0.5), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(k * 60)), GOLD, Enum.Material.Neon)
		arm.CanCollide = false
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CastShadow = false
		end
	end
	Util.new("PointLight", { Range = 24, Brightness = 3, Color = GOLD, Parent = core })
	Util.new("Sparkles", { SparkleColor = GOLD, Parent = core })
	m.PrimaryPart = core
	return m
end

-- Высота поверхности горы в точке (луч сверху вниз по рельефу).
local function surfaceAt(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -700, 0), params)
	return hit and hit.Position.Y or 0
end

function Eggs.build(parent: Instance, peaks: { any })
	local folder = Instance.new("Folder")
	folder.Name = "Eggs"
	folder.Parent = parent
	local n = #Config.Eggs
	if #peaks == 0 then
		return
	end
	for i, egg in ipairs(Config.Eggs) do
		-- вершины берём равномерно по кругу гор
		local peak = peaks[math.clamp(math.floor((i - 0.5) * #peaks / n) + 1, 1, #peaks)]
		local x, z = peak.pos.X, peak.pos.Z
		local y = surfaceAt(x, z)
		-- смотрим в сторону курорта
		local base = CFrame.lookAt(Vector3.new(x, y - 0.6, z), Vector3.new(0, y - 0.6, 100))
		local m = Builder.model("Egg_" .. egg.Kind, folder)
		local build = BUILD[egg.Kind]
		if build then
			build(m, base)
		end
		local flakePos = (base * CFrame.new(-9, 7, -4)).Position
		flakePos = Vector3.new(flakePos.X, math.max(flakePos.Y, surfaceAt(flakePos.X, flakePos.Z) + 5), flakePos.Z)
		makeFlake(folder, flakePos, i)
		flakes[i] = flakePos
	end
end

-- ---------------- найденные секреты ----------------
local function getMask(player: Player): string
	local s = player:GetAttribute("Eggs")
	if type(s) ~= "string" or #s ~= #Config.Eggs then
		s = string.rep("0", #Config.Eggs)
	end
	return s
end

-- из сохранения: строка "0101…" (лишнее отбрасываем, недостающее — нули)
function Eggs.load(player: Player, saved: any)
	local n = #Config.Eggs
	local s = type(saved) == "string" and saved or ""
	s = string.sub(s .. string.rep("0", n), 1, n)
	player:SetAttribute("Eggs", s)
end

function Eggs.save(player: Player): string
	return getMask(player)
end

local function found(player: Player, i: number)
	local mask = getMask(player)
	if string.sub(mask, i, i) == "1" then
		return
	end
	mask = string.sub(mask, 1, i - 1) .. "1" .. string.sub(mask, i + 1)
	player:SetAttribute("Eggs", mask)
	local _, count = string.gsub(mask, "1", "")
	local egg = Config.Eggs[i]
	if Eggs.onReward then
		Eggs.onReward(player, egg.Reward)
	end
	if Eggs.notify then
		Eggs.notify(player, Lang.t(("🎁 Секрет найден: %s! +%s 💰  •  %d / %d"):format(egg.Name, Util.format(egg.Reward), count, #Config.Eggs), player))
		if count == #Config.Eggs then
			if Eggs.onReward then
				Eggs.onReward(player, Config.EGGS_ALL_BONUS)
			end
			task.delay(1.5, function()
				if player.Parent and Eggs.notify then
					Eggs.notify(player, Lang.t(("🏆 Все секреты найдены! Бонус +%s 💰"):format(Util.format(Config.EGGS_ALL_BONUS)), player))
				end
			end)
		end
	end
end

function Eggs.start()
	task.spawn(function()
		while true do
			task.wait(0.4)
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and player:GetAttribute("Eggs") then
					for i, pos in pairs(flakes) do
						if (root.Position - pos).Magnitude < PICK_RADIUS then
							found(player, i)
						end
					end
				end
			end
		end
	end)
end

return Eggs
