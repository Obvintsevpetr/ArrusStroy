-- Дед Мороз на санях с оленями летает по небу над долиной и оставляет след из искр.
-- Только на клиенте; положение считается от времени сервера — у всех одинаково.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local SantaFlight = {}

local RED = Color3.fromRGB(200, 30, 40)
local GOLD = Color3.fromRGB(255, 205, 60)
local WHITE = Color3.fromRGB(245, 245, 250)
local BROWN = Color3.fromRGB(120, 80, 50)

local function P(m: Model, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	return Util.part({
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Shape = shape or Enum.PartType.Block,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Parent = m,
	})
end

local function sparkleTrail(part: BasePart)
	Util.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(GOLD, Color3.fromRGB(180, 230, 255)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(2.5, 4),
		Rate = 40,
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -2, 0),
		Parent = part,
	})
end

local function reindeer(m: Model, z: number, x: number, rudolph: boolean)
	P(m, Vector3.new(2, 2.2, 4.4), CFrame.new(x, 0, z), BROWN)
	P(m, Vector3.new(1.4, 1.6, 1.8), CFrame.new(x, 1.6, z - 2.6), BROWN)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.3, 2, 0.3), CFrame.new(x + s * 0.5, 3.1, z - 2.4) * CFrame.Angles(0, 0, s * math.rad(-25)), Color3.fromRGB(220, 200, 160))
		for _, dz in ipairs({ -1.5, 1.5 }) do
			P(m, Vector3.new(0.4, 1.8, 0.4), CFrame.new(x + s * 0.6, -1.8, z + dz) * CFrame.Angles(math.rad(dz > 0 and 30 or -30), 0, 0), BROWN)
		end
	end
	local nose = P(m, Vector3.new(0.6, 0.6, 0.6), CFrame.new(x, 1.5, z - 3.6), rudolph and Color3.fromRGB(255, 40, 40) or Color3.fromRGB(40, 30, 30), rudolph and Enum.Material.Neon or Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	if rudolph then
		Util.new("PointLight", { Range = 14, Brightness = 1.5, Color = Color3.fromRGB(255, 60, 60), Parent = nose })
	end
end

local function build(): Model
	local m = Instance.new("Model")
	m.Name = "SantaSleigh"
	local root = P(m, Vector3.new(1, 1, 1), CFrame.new(), RED)
	root.Transparency = 1
	m.PrimaryPart = root
	-- сани
	P(m, Vector3.new(6, 2.6, 9), CFrame.new(0, 0, 4), RED)
	P(m, Vector3.new(6.3, 0.4, 9.3), CFrame.new(0, 1.4, 4), GOLD, Enum.Material.Metal)
	P(m, Vector3.new(6, 3.4, 1), CFrame.new(0, 2.6, 8.5), RED)
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.4, 0.4, 11), CFrame.new(s * 2.7, -2, 3.5), GOLD, Enum.Material.Metal)
		P(m, Vector3.new(0.4, 2, 0.4), CFrame.new(s * 2.7, -1.2, 0.5), GOLD, Enum.Material.Metal)
		P(m, Vector3.new(0.4, 2, 0.4), CFrame.new(s * 2.7, -1.2, 7), GOLD, Enum.Material.Metal)
	end
	-- мешок с подарками
	P(m, Vector3.new(3.6, 3.6, 3.4), CFrame.new(0, 2.8, 6.4), Color3.fromRGB(150, 100, 60), Enum.Material.Fabric, Enum.PartType.Ball)
	for k, c in ipairs({ Color3.fromRGB(60, 180, 90), Color3.fromRGB(80, 140, 240), GOLD }) do
		P(m, Vector3.new(1.1, 1.1, 1.1), CFrame.new(-2 + k, 4.6, 6.4) * CFrame.Angles(0, k, 0), c)
	end
	-- Дед Мороз
	P(m, Vector3.new(2.6, 3, 2.2), CFrame.new(0, 2.8, 3.4), RED, Enum.Material.Fabric)
	P(m, Vector3.new(2.7, 0.5, 2.3), CFrame.new(0, 1.6, 3.4), WHITE, Enum.Material.Fabric)
	P(m, Vector3.new(1.8, 1.8, 1.8), CFrame.new(0, 5, 3.4), Color3.fromRGB(240, 200, 170), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	P(m, Vector3.new(1.9, 1.6, 1.2), CFrame.new(0, 4.4, 2.7), WHITE, Enum.Material.Fabric) -- борода
	P(m, Vector3.new(2, 0.5, 2), CFrame.new(0, 5.8, 3.4), WHITE, Enum.Material.Fabric)
	P(m, Vector3.new(1.4, 1.6, 1.4), CFrame.new(0, 6.6, 3.6) * CFrame.Angles(math.rad(-20), 0, 0), RED, Enum.Material.Fabric)
	P(m, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 7.3, 4.1), WHITE, Enum.Material.Fabric, Enum.PartType.Ball)
	-- олени: две пары и Рудольф впереди
	reindeer(m, -7, -1.8, false)
	reindeer(m, -7, 1.8, false)
	reindeer(m, -14, -1.8, false)
	reindeer(m, -14, 1.8, false)
	reindeer(m, -21, 0, true)
	-- вожжи
	P(m, Vector3.new(0.15, 0.15, 21), CFrame.new(0, 0.6, -9.5), GOLD, Enum.Material.Neon)
	local glow = P(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0, 9.5), GOLD, Enum.Material.Neon, Enum.PartType.Ball)
	glow.Transparency = 1
	sparkleTrail(glow)
	Util.new("PointLight", { Range = 24, Brightness = 1.2, Color = Color3.fromRGB(255, 220, 160), Parent = glow })
	m.Parent = workspace
	return m
end

function SantaFlight.start()
	local m = build()
	local c = Config.VALLEY_C
	local R, H, SPEED = 340, 140, 45
	RunService.RenderStepped:Connect(function()
		local t = workspace:GetServerTimeNow()
		-- летит по кругу против часовой и покачивается по высоте
		local a = -t * SPEED / R
		local y = H + math.sin(t * 0.5) * 12
		local pos = c + Vector3.new(math.cos(a) * R, y, math.sin(a) * R)
		local dir = Vector3.new(math.sin(a), math.cos(t * 0.5) * 0.12, -math.cos(a))
		m:PivotTo(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.rad(-12)))
	end)
end

return SantaFlight
