-- Северное сияние: мягкий светящийся «пар» зелёных, бирюзовых и фиолетовых оттенков высоко в небе.
-- Стоит на месте в мире (не ездит за камерой), поэтому сквозь него можно пролететь на санях.
-- Только на клиенте.
local Util = require(script.Parent.Util)

local Aurora = {}

local GREEN = Color3.fromRGB(60, 255, 170)
local TEAL = Color3.fromRGB(70, 220, 255)
local VIOLET = Color3.fromRGB(160, 110, 255)
local PINK = Color3.fromRGB(255, 120, 210)

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function mist(part: BasePart, colors: ColorSequence, size: number, rate: number)
	Util.new("ParticleEmitter", {
		Texture = SMOKE,
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Color = colors,
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.6,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * 0.6),
			NumberSequenceKeypoint.new(1, size),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.72),
			NumberSequenceKeypoint.new(0.7, 0.78),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(9, 14),
		Rate = rate,
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-6, 6),
		Drag = 0.3,
		LockedToPart = false,
		ZOffset = -2,
		Parent = part,
	})
end

-- Полоса сияния дугой вокруг center: direction — куда (0 = на север, +Z), radius, height.
function Aurora.start(direction: number?, center: Vector3?, radius: number?, height: number?, span: number?)
	local model = Instance.new("Model")
	model.Name = "Aurora"
	local c = center or Vector3.zero
	local R = radius or 330
	local Y = height or 185
	local spanDeg = span or 120
	local yaw = math.rad(direction or 0)
	local arc = math.rad(spanDeg) * R
	local n = math.max(8, math.floor(arc / 45))
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local a = yaw + math.rad(-spanDeg / 2 + t * spanDeg)
		local r = R + math.sin(t * math.pi * 3) * 50
		local pos = c + Vector3.new(math.sin(a) * r, Y + math.sin(t * math.pi * 5) * 12, math.cos(a) * r)
		local lower = Util.part({
			Name = "Mist",
			Size = Vector3.new(60, 60, 26),
			CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = model,
		})
		local shade = (math.sin(t * 7) + 1) / 2
		mist(lower, ColorSequence.new(GREEN:Lerp(TEAL, shade * 0.6), TEAL), 70, 1.3)
		local upper = Util.part({
			Name = "MistTop",
			Size = Vector3.new(60, 40, 26),
			CFrame = lower.CFrame * CFrame.new(0, 55, 0),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = model,
		})
		mist(upper, ColorSequence.new(VIOLET, shade > 0.7 and PINK or VIOLET), 60, 0.8)
	end
	model.Parent = workspace
	return model
end

return Aurora
