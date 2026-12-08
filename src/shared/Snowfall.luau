-- Падающий снег вокруг камеры (только на клиенте, не нагружает сервер).
local RunService = game:GetService("RunService")

local Snowfall = {}

function Snowfall.start(rate: number?)
	local emitterPart = Instance.new("Part")
	emitterPart.Name = "Snowfall"
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CanTouch = false
	emitterPart.Transparency = 1
	emitterPart.Size = Vector3.new(140, 1, 140)
	emitterPart.Parent = workspace.CurrentCamera

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1))
	emitter.LightEmission = 0.4
	emitter.LightInfluence = 0.6
	emitter.Size = NumberSequence.new(0.25, 0.4)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.1),
		NumberSequenceKeypoint.new(0.9, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Speed = NumberRange.new(5, 9)
	emitter.SpreadAngle = Vector2.new(15, 15)
	emitter.Lifetime = NumberRange.new(7, 10)
	emitter.Rate = rate or 300
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Acceleration = Vector3.new(1.5, 0, 0.8) -- лёгкий ветер
	emitter.Parent = emitterPart

	-- крупные мягкие хлопья ближе к камере — глубина и объём снегопада
	local flakes = Instance.new("ParticleEmitter")
	flakes.Texture = "rbxasset://textures/particles/smoke_main.dds"
	flakes.Color = ColorSequence.new(Color3.fromRGB(250, 252, 255))
	flakes.LightEmission = 0.3
	flakes.LightInfluence = 0.7
	flakes.Size = NumberSequence.new(0.35, 0.6)
	flakes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.35),
		NumberSequenceKeypoint.new(0.85, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	flakes.EmissionDirection = Enum.NormalId.Bottom
	flakes.Speed = NumberRange.new(3, 5)
	flakes.SpreadAngle = Vector2.new(25, 25)
	flakes.Lifetime = NumberRange.new(8, 11)
	flakes.Rate = math.floor((rate or 300) * 0.25)
	flakes.Rotation = NumberRange.new(0, 360)
	flakes.RotSpeed = NumberRange.new(-90, 90)
	flakes.Acceleration = Vector3.new(1.5, 0, 0.8)
	flakes.Parent = emitterPart

	-- порывы ветра
	task.spawn(function()
		while emitterPart.Parent do
			local gust = Vector3.new(1.5 + math.random() * 4, 0, 0.8 + (math.random() - 0.5) * 3)
			emitter.Acceleration = gust
			flakes.Acceleration = gust * 0.8
			task.wait(4 + math.random() * 5)
		end
	end)

	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then
			emitterPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 45, 0))
		end
	end)
end

return Snowfall
