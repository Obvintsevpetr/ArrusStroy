-- Северное сияние: переливающиеся зелёно-фиолетовые «занавесы» в ночном небе.
-- Только на клиенте: детали всегда на одинаковом расстоянии от камеры, как настоящее небо.
local RunService = game:GetService("RunService")
local Util = require(script.Parent.Util)

local Aurora = {}

local GREEN = Color3.fromRGB(60, 255, 170)
local TEAL = Color3.fromRGB(70, 220, 255)
local VIOLET = Color3.fromRGB(150, 100, 255)

function Aurora.start(direction: number?)
	local model = Instance.new("Model")
	model.Name = "Aurora"
	local base = Util.part({
		Name = "Root",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})
	model.PrimaryPart = base

	local yaw = math.rad(direction or 0) -- 0 = на север (+Z)
	local R, N = 330, 72
	local strips = {}
	for i = 1, N do
		local t = (i - 1) / (N - 1)
		local a = yaw + math.rad(-70 + t * 140)
		local wave = math.sin(t * math.pi * 3) * 40
		local r = R + wave
		local x, z = math.sin(a) * r, math.cos(a) * r
		local lower = Util.part({
			Name = "Curtain",
			Size = Vector3.new(11, 95, 0.4),
			Material = Enum.Material.Neon,
			Color = GREEN:Lerp(TEAL, (math.sin(t * 7) + 1) / 2 * 0.6),
			Transparency = 0.7,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = model,
		})
		local upper = Util.part({
			Name = "CurtainTop",
			Size = Vector3.new(11, 55, 0.4),
			Material = Enum.Material.Neon,
			Color = VIOLET,
			Transparency = 0.82,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = model,
		})
		strips[i] = { lower = lower, upper = upper, x = x, z = z, a = a, ph = t * 9 }
	end
	model.Parent = workspace

	local t0 = os.clock()
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local t = os.clock() - t0
		local c = cam.CFrame.Position
		for _, s in ipairs(strips) do
			local sway = math.sin(t * 0.25 + s.ph) * 10
			local y = 185 + math.sin(t * 0.4 + s.ph * 0.7) * 14
			local face = CFrame.new(c.X + s.x + math.cos(s.a) * sway, c.Y * 0.3 + y, c.Z + s.z - math.sin(s.a) * sway)
				* CFrame.Angles(0, s.a, 0)
			s.lower.CFrame = face
			s.upper.CFrame = face * CFrame.new(0, 72, 0)
			local glow = (math.sin(t * 0.7 + s.ph) + 1) / 2
			s.lower.Transparency = 0.74 - glow * 0.36
			s.upper.Transparency = 0.86 - glow * 0.26
		end
	end)
	return model
end

return Aurora
