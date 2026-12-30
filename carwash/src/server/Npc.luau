-- Пешеходы: водители машин и работники. Персонаж Roblox R15 со своими цветами одежды.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local Npc = {}

local SKIN = {
	Color3.fromRGB(255, 220, 190), Color3.fromRGB(234, 184, 146), Color3.fromRGB(200, 150, 110),
	Color3.fromRGB(150, 100, 70), Color3.fromRGB(105, 70, 50),
}
local CLOTH = {
	Color3.fromRGB(220, 55, 60), Color3.fromRGB(40, 110, 220), Color3.fromRGB(245, 245, 248), Color3.fromRGB(30, 30, 35),
	Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 170, 90), Color3.fromRGB(255, 130, 40), Color3.fromRGB(120, 60, 190),
	Color3.fromRGB(30, 190, 200), Color3.fromRGB(255, 140, 180), Color3.fromRGB(110, 80, 50),
}
local PANTS = { Color3.fromRGB(40, 60, 110), Color3.fromRGB(30, 30, 35), Color3.fromRGB(120, 100, 80), Color3.fromRGB(80, 85, 95), Color3.fromRGB(60, 90, 60) }

local WALK = "rbxassetid://507777826"
local IDLE = "rbxassetid://507766666"

function Npc.setupGroups()
	pcall(function()
		PhysicsService:RegisterCollisionGroup("Npc")
		PhysicsService:RegisterCollisionGroup("Props")
		PhysicsService:RegisterCollisionGroup("Cars")
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable("Npc", "Npc", false)
		PhysicsService:CollisionGroupSetCollidable("Npc", "Props", false)
		PhysicsService:CollisionGroupSetCollidable("Npc", "Cars", false)
		PhysicsService:CollisionGroupSetCollidable("Cars", "Cars", false)
	end)
end

function Npc.setGroup(m: Instance, group: string)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end

-- uniform — цвета формы работника { shirt, pants }
function Npc.create(name: string, uniform: { Color3 }?): Model?
	local rng = Random.new()
	local desc = Instance.new("HumanoidDescription")
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local shirt = uniform and uniform[1] or CLOTH[rng:NextInteger(1, #CLOTH)]
	local pants = uniform and uniform[2] or PANTS[rng:NextInteger(1, #PANTS)]
	desc.HeadColor = skin
	desc.LeftArmColor = rng:NextNumber() < 0.5 and skin or shirt
	desc.RightArmColor = desc.LeftArmColor
	desc.TorsoColor = shirt
	desc.LeftLegColor = pants
	desc.RightLegColor = pants
	desc.HeightScale = rng:NextNumber(0.92, 1.05)
	desc.WidthScale = rng:NextNumber(0.9, 1.05)
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not m then
		warn("[Npc] could not create:", m)
		return nil
	end
	m.Name = name
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.WalkSpeed = 10
	hum.BreakJointsOnDeath = false
	local animate = m:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local walk = Instance.new("Animation")
	walk.AnimationId = WALK
	local idle = Instance.new("Animation")
	idle.AnimationId = IDLE
	local wt, it
	pcall(function()
		wt = animator:LoadAnimation(walk)
		it = animator:LoadAnimation(idle)
		wt.Looped = true
		it.Looped = true
		it:Play()
	end)
	hum.Running:Connect(function(speed)
		if not wt or not it then
			return
		end
		if speed > 0.5 then
			if not wt.IsPlaying then
				wt:Play(0.15)
				it:Stop(0.15)
			end
			wt:AdjustSpeed(speed / 10)
		else
			if wt.IsPlaying then
				wt:Stop(0.2)
				it:Play(0.2)
			end
		end
	end)
	Npc.setGroup(m, "Npc")
	return m
end

function Npc.place(m: Model, cf: CFrame, parent: Instance)
	m:PivotTo(cf + Vector3.new(0, 3, 0))
	m.Parent = parent
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
end

-- Пройти по точкам. cb() — когда дошёл (или застрял и был перенесён).
function Npc.walk(m: Model, points: { Vector3 }, speed: number?, cb: (() -> ())?)
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		if cb then
			cb()
		end
		return
	end
	local token = (m:GetAttribute("WalkToken") or 0) + 1
	m:SetAttribute("WalkToken", token)
	hum.WalkSpeed = speed or 10
	task.spawn(function()
		for _, p in ipairs(points) do
			if not m.Parent or m:GetAttribute("WalkToken") ~= token then
				return
			end
			hum:MoveTo(p)
			local t0 = os.clock()
			local limit = (p - root.Position).Magnitude / math.max(hum.WalkSpeed, 1) + 3
			while m.Parent and m:GetAttribute("WalkToken") == token do
				local flat = Vector3.new(p.X - root.Position.X, 0, p.Z - root.Position.Z)
				if flat.Magnitude < 1.6 then
					break
				end
				if os.clock() - t0 > limit then
					m:PivotTo(CFrame.new(p + Vector3.new(0, 3, 0)) * root.CFrame.Rotation)
					break
				end
				if os.clock() - t0 > 1 and math.floor((os.clock() - t0) * 2) % 3 == 0 then
					hum:MoveTo(p)
				end
				task.wait(0.1)
			end
		end
		if m.Parent and m:GetAttribute("WalkToken") == token and cb then
			cb()
		end
	end)
end

function Npc.face(m: Model, target: Vector3)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local p = root.Position
		local look = Vector3.new(target.X, p.Y, target.Z)
		if (look - p).Magnitude > 0.1 then
			root.CFrame = CFrame.lookAt(p, look)
		end
	end
end

-- Короткая фраза над головой
function Npc.say(m: Model, text: string, seconds: number?)
	local head = m:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local old = head:FindFirstChild("Say")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Say"
	gui.Size = UDim2.fromOffset(240, 46)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 70
	gui.Adornee = head
	local f = Instance.new("TextLabel")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	f.TextColor3 = Color3.fromRGB(30, 40, 60)
	f.Font = Enum.Font.FredokaOne
	f.TextScaled = true
	f.Text = text
	f.Parent = gui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = f
	gui.Parent = head
	task.delay(seconds or 3, function()
		if gui.Parent then
			gui:Destroy()
		end
	end)
end

return Npc
