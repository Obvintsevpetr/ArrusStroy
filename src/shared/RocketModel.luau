-- Ракета гномов, на которой можно полететь на Луну (до 4 игроков).
-- Опорная точка — на земле под ракетой, ракета стоит вертикально (нос вверх, ось +Y).
-- Деталь "Nozzle" — сопло: у него огонь "Flame" и пар "Steam" (включаются при запуске).
local Util = require(script.Parent.Util)

local RocketModel = {}

local WHITE = Color3.fromRGB(240, 240, 245)
local RED = Color3.fromRGB(210, 40, 50)
local METAL = Color3.fromRGB(150, 155, 165)

RocketModel.HEIGHT = 32
-- места внутри: друзья сидят вокруг оси
RocketModel.SEATS = {
	CFrame.new(-1.3, 9, -1.3),
	CFrame.new(1.3, 9, -1.3),
	CFrame.new(-1.3, 9, 1.3),
	CFrame.new(1.3, 9, 1.3),
}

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

local function cyl(parent: Instance, h: number, d: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	return P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, Enum.PartType.Cylinder)
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

function RocketModel.build(name: string?): Model
	local m = Instance.new("Model")
	m.Name = name or "MoonRocket"
	local base = Util.part({ Name = "Base", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(), Transparency = 1, CanCollide = false, CanQuery = false, Parent = m })
	m.PrimaryPart = base
	-- корпус
	local body = cyl(m, 20, 6, CFrame.new(0, 13, 0), WHITE)
	body.Name = "Body"
	for _, y in ipairs({ 6, 18 }) do
		cyl(m, 1.4, 6.2, CFrame.new(0, y, 0), RED)
	end
	cyl(m, 3, 5, CFrame.new(0, 24.5, 0), WHITE)
	cyl(m, 2.4, 3.6, CFrame.new(0, 27, 0), RED)
	P(m, Vector3.new(2.6, 2.6, 2.6), CFrame.new(0, 28.6, 0), RED, nil, Enum.PartType.Ball)
	P(m, Vector3.new(0.4, 0.4, 3), CFrame.new(0, 30.6, 0) * CFrame.Angles(math.rad(90), 0, 0), METAL, Enum.Material.Metal)
	-- иллюминаторы
	for k = 0, 3 do
		local a = k * math.pi / 2
		local w = P(m, Vector3.new(1.8, 1.8, 0.4), CFrame.Angles(0, a, 0) * CFrame.new(0, 12, -2.95), Color3.fromRGB(150, 220, 255), Enum.Material.Neon)
		w.Name = "Porthole"
	end
	-- крылья-стабилизаторы
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		P(m, Vector3.new(0.5, 6, 3.6), CFrame.Angles(0, a, 0) * CFrame.new(0, 4.2, 4.4), RED)
	end
	-- сопло: огонь и пар
	local nozzle = cyl(m, 2, 4, CFrame.new(0, 2.2, 0), Color3.fromRGB(60, 60, 66), Enum.Material.Metal)
	nozzle.Name = "Nozzle"
	local att = Util.new("Attachment", { Name = "Jet", CFrame = CFrame.new(0, -1.2, 0), Parent = nozzle })
	-- у цилиндра ось — X; поворачиваем вложение, чтобы струя шла вниз по ракете
	att.WorldCFrame = CFrame.new(nozzle.Position - Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(180))
	emitter(att, {
		Name = "Flame",
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 250, 200)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 150, 40)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 40, 20)),
		}),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 0.5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.35, 0.6),
		Rate = 120,
		Speed = NumberRange.new(30, 45),
		SpreadAngle = Vector2.new(8, 8),
		EmissionDirection = Enum.NormalId.Top,
		Enabled = false,
	})
	emitter(att, {
		Name = "Steam",
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(240, 244, 255)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 18) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(2.5, 4),
		Rate = 40,
		Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
		Drag = 1.2,
		RotSpeed = NumberRange.new(-40, 40),
		Enabled = false,
	})
	local light = Util.new("PointLight", { Name = "JetLight", Range = 40, Brightness = 3, Color = Color3.fromRGB(255, 160, 70), Enabled = false, Parent = nozzle })
	light.Shadows = false
	return m
end

-- Включить/выключить огонь и пар
function RocketModel.engines(m: Model, flame: boolean, steam: boolean)
	local nozzle = m:FindFirstChild("Nozzle")
	if not nozzle then
		return
	end
	for _, d in ipairs(nozzle:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = (d.Name == "Flame" and flame) or (d.Name == "Steam" and steam)
		elseif d:IsA("PointLight") then
			d.Enabled = flame
		end
	end
end

local function bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: number): Vector3
	local v = 1 - u
	return a * (v * v * v) + b * (3 * v * v * u) + c * (3 * v * u * u) + d * (u * u * u)
end

-- Лепестки капсулы в логове: петля внизу, k = 0 — закрыта, 1 — раскрыта
RocketModel.TILT = math.rad(9.5)
RocketModel.OPEN = math.rad(118)
function RocketModel.petalCF(hinge: CFrame, k: number): CFrame
	return hinge * CFrame.Angles(RocketModel.TILT - RocketModel.OPEN * k, 0, 0) * CFrame.new(0, 17, 0)
end

local LIFT, DROP = 260, 300

-- Положение ракеты (опорная точка) в полёте из a в b: плавный взлёт с паром,
-- быстрый перелёт по дуге и мягкая посадка носом вверх. Возвращает CFrame и долю пути 0..1.
function RocketModel.path(a: Vector3, b: Vector3, t0: number, now: number, dur: number): (CFrame, number)
	local t = math.clamp(now - t0, 0, dur)
	local up0, up1 = 5, dur - 5
	local pos: Vector3
	local axis = Vector3.yAxis
	local p0, p3 = a + Vector3.new(0, LIFT, 0), b + Vector3.new(0, DROP, 0)
	local span = p3 - p0
	local p1 = p0 + span * 0.3 + Vector3.new(0, 1500, 0)
	local p2 = p3 - span * 0.3 + Vector3.new(0, 1500, 0)
	if t < up0 then
		local k = t / up0
		pos = a + Vector3.new(0, LIFT * k * k, 0)
	elseif t > up1 then
		local k = (t - up1) / (dur - up1)
		pos = b + Vector3.new(0, DROP * (1 - k) * (1 - k), 0)
	else
		local k = (t - up0) / (up1 - up0)
		local e = k * k * (3 - 2 * k)
		pos = bez(p0, p1, p2, p3, e)
		local q = bez(p0, p1, p2, p3, math.min(1, e + 0.002))
		local d = q - pos
		if d.Magnitude > 1e-3 then
			-- плавно наклоняемся по ходу полёта и выпрямляемся перед посадкой
			local blend = math.min(1, (t - up0) / 1.5, (up1 - t) / 1.5)
			axis = Vector3.yAxis:Lerp(d.Unit, math.clamp(blend, 0, 1))
			if axis.Magnitude < 1e-3 then
				axis = Vector3.yAxis
			end
			axis = axis.Unit
		end
	end
	local right = axis:Cross(Vector3.zAxis)
	if right.Magnitude < 1e-3 then
		right = Vector3.xAxis
	end
	right = right.Unit
	return CFrame.fromMatrix(pos, right, axis), t / dur
end

return RocketModel
