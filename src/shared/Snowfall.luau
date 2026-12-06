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

	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then
			emitterPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 45, 0))
		end
	end)
end

return Snowfall
