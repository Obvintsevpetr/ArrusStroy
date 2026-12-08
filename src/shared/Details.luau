-- Детали для красоты: сосульки по краю крыш, дым из труб, тёплый свет из окон, сугробы.
-- Проходит по уже построенной карте и дополняет её (работает и в игре, и в лобби).
local Util = require(script.Parent.Util)

local Details = {}

local SNOW = Color3.fromRGB(240, 245, 255)
local ICE = Color3.fromRGB(190, 225, 255)

-- Сосульки под нижним краем наклонной крыши
local function icicles(roof: BasePart, parent: Instance, rng: Random)
	local cf, size = roof.CFrame, roof.Size
	-- нижний край — та сторона по Z, что ниже
	local zEdge = (cf * CFrame.new(0, 0, size.Z / 2)).Position.Y < (cf * CFrame.new(0, 0, -size.Z / 2)).Position.Y and size.Z / 2 or -size.Z / 2
	local n = math.floor(size.X / 1.3)
	for k = 0, n do
		if rng:NextNumber() < 0.75 then
			local x = -size.X / 2 + 0.4 + (size.X - 0.8) * k / math.max(1, n)
			local p = (cf * CFrame.new(x, -size.Y / 2, zEdge)).Position
			local len = rng:NextNumber(0.6, 2.4)
			Util.part({
				Name = "Icicle",
				Size = Vector3.new(0.28, len, 0.28),
				CFrame = CFrame.new(p - Vector3.new(0, len / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.15,
				Reflectance = 0.1,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = parent,
			})
			Util.part({
				Name = "Icicle",
				Size = Vector3.new(0.14, len * 0.45, 0.14),
				CFrame = CFrame.new(p - Vector3.new(0, len + len * 0.2, 0)),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.2,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = parent,
			})
		end
	end
end

-- Дым из трубы
local function smoke(chimney: BasePart)
	local top = chimney.Size.Y / 2
	if chimney.Shape == Enum.PartType.Cylinder then
		top = chimney.Size.X / 2
	end
	local att = Util.new("Attachment", { Name = "Smoke", Parent = chimney })
	att.WorldCFrame = CFrame.new(chimney.Position + Vector3.new(0, top + 0.3, 0))
	Util.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(200, 205, 215), Color3.fromRGB(150, 155, 170)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 7) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(4, 6),
		Rate = 6,
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(1.2, 0.6, 0.5),
		RotSpeed = NumberRange.new(-20, 20),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = 0.6,
		Parent = att,
	})
end

-- Тёплый свет из окна наружу, на снег
local function windowGlow(win: BasePart)
	if win:FindFirstChildOfClass("SurfaceLight") or win:FindFirstChildOfClass("PointLight") then
		return
	end
	Util.new("PointLight", { Range = 14, Brightness = 0.6, Color = Color3.fromRGB(255, 190, 120), Shadows = false, Parent = win })
end

-- Сугробы: приплюснутые снежные шары, частично в земле
function Details.drifts(parent: Instance, center: Vector3, minR: number, maxR: number, count: number, seed: number?, isFree: ((Vector3) -> boolean)?)
	local rng = Random.new(seed or 7)
	local folder = Instance.new("Folder")
	folder.Name = "Drifts"
	folder.Parent = parent
	for _ = 1, count do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(minR, maxR)
		local p = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if not isFree or isFree(p) then
			local w = rng:NextNumber(6, 16)
			local h = rng:NextNumber(1.5, 3.5)
			Util.part({
				Name = "Drift",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(w, h * 2, w * rng:NextNumber(0.5, 0.9)),
				CFrame = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Color = SNOW,
				Material = Enum.Material.Snow,
				CanCollide = false,
				CastShadow = false,
				Parent = folder,
			})
		end
	end
	return folder
end

-- Пройти по постройкам карты
function Details.decorate(root: Instance)
	local rng = Random.new(11)
	local folder = Instance.new("Folder")
	folder.Name = "Details"
	folder.Parent = root
	local windows = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Name == "Roof" and d.Size.X > 4 and d.Size.Z > 3 then
				local up = d.CFrame.UpVector
				if math.abs(up.Y) < 0.98 then -- только наклонные крыши
					icicles(d, folder, rng)
				end
			elseif d.Name == "Chimney" then
				smoke(d)
			elseif (d.Name == "Window" or d.Name == "CabWindow") and d.Material == Enum.Material.Neon and windows < 60 then
				windows += 1
				windowGlow(d)
			end
		end
	end
	return folder
end

return Details
