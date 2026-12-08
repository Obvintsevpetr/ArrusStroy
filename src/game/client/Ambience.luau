-- Мелкие детали у игрока: следы на снегу за каждым персонажем и искорки на снегу под ногами.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Util = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Util)

local player = Players.LocalPlayer
local Ambience = {}

local SOFT = { [Enum.Material.Snow] = true, [Enum.Material.Sand] = true, [Enum.Material.Glacier] = false }

function Ambience.start()
	local folder = Instance.new("Folder")
	folder.Name = "Footprints"
	folder.Parent = workspace

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local lastStep: { [Model]: { t: number, side: number } } = {}

	local function step(character: Model, root: BasePart)
		params.FilterDescendantsInstances = { character, folder }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params)
		if not hit or not SOFT[hit.Material] then
			return
		end
		local st = lastStep[character]
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if look.Magnitude < 0.01 then
			return
		end
		look = look.Unit
		local right = Vector3.new(-look.Z, 0, look.X)
		local p = hit.Position + right * (st.side * 0.55) + Vector3.new(0, 0.03, 0)
		st.side = -st.side
		local print_ = Util.part({
			Name = "Footprint",
			Size = Vector3.new(0.75, 0.04, 1.15),
			CFrame = CFrame.lookAt(p, p + look),
			Color = hit.Material == Enum.Material.Sand and Color3.fromRGB(140, 138, 132) or Color3.fromRGB(196, 210, 232),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.35,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = folder,
		})
		TweenService:Create(print_, TweenInfo.new(9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		Debris:AddItem(print_, 9.2)
	end

	-- искорки на снегу вокруг игрока
	local glitterPart = Util.part({
		Name = "SnowGlitter",
		Size = Vector3.new(70, 0.1, 70),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = workspace.CurrentCamera,
	})
	local glitter = Util.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(220, 235, 255)),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.18), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0.1),
		Lifetime = NumberRange.new(0.8, 1.6),
		Rate = 30,
		Speed = NumberRange.new(0, 0),
		Parent = glitterPart,
	})

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		local me = player.Character
		local myRoot = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
		if myRoot then
			glitterPart.CFrame = CFrame.new(myRoot.Position - Vector3.new(0, 2.9, 0))
			glitter.Enabled = not player:GetAttribute("Flying") and myRoot.Position.Y < 400
		end
		if acc < 0.1 then
			return
		end
		acc = 0
		local now = os.clock()
		for _, p in ipairs(Players:GetPlayers()) do
			local character = p.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if character and root and hum and not p:GetAttribute("Flying") and (not myRoot or (root.Position - myRoot.Position).Magnitude < 120) then
				local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
				local st = lastStep[character]
				if not st then
					st = { t = 0, side = 1 }
					lastStep[character] = st
				end
				if speed > 4 and hum.FloorMaterial ~= Enum.Material.Air and now - st.t > math.clamp(4.2 / speed, 0.18, 0.45) then
					st.t = now
					step(character, root)
				end
			end
		end
		for c in pairs(lastStep) do
			if not c.Parent then
				lastStep[c] = nil
			end
		end
	end)
end

return Ambience
