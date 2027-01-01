-- Машины у клиента: плавное движение по маршруту, полоска терпения, значки этапов,
-- подсветка беглецов и пена на пойманных.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Path = require(Shared.Path)
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local C = UI.C

local CarView = {}

local player = Players.LocalPlayer

type Info = { model: Model, pts: { Vector3 }?, t0: number, spd: number, len: number, gui: BillboardGui, bar: Frame, fill: Frame, face: TextLabel, tag: TextLabel, hl: Highlight?, engine: Sfx.Engine, state: string?, v0: number, v1: number, wheels: { { any } }, r: number }
local cars: { [Model]: Info } = {}
CarView.cars = cars

local wheelParts: (Model) -> { { any } }
local shine: (Model) -> ()
local goodbye: (Model) -> ()

local function makeGui(m: Model): (BillboardGui, Frame, Frame, TextLabel, TextLabel)
	local root = m.PrimaryPart :: BasePart
	local g = Instance.new("BillboardGui")
	g.Name = "CarGui"
	g.Size = UDim2.fromOffset(150, 64)
	g.StudsOffset = Vector3.new(0, 7.5, 0)
	g.MaxDistance = 120
	g.Adornee = root
	g.AlwaysOnTop = false
	local tag = UI.text(g, "", UDim2.new(1, 0, 0, 28), nil, C.white)
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5
	st.Color = C.deep
	st.Parent = tag
	local bar = UI.frame(g, UDim2.new(0.8, 0, 0, 14), UDim2.new(0.1, 0, 0, 34), Color3.fromRGB(30, 40, 60), 0.2)
	UI.corner(bar, 7)
	UI.stroke(bar, C.white, 2, 0.1)
	local fill = UI.frame(bar, UDim2.fromScale(1, 1), nil, C.green)
	UI.corner(fill, 7)
	local face = UI.text(g, "🙂", UDim2.fromOffset(26, 26), UDim2.new(0.1, -30, 0, 28), C.white)
	g.Parent = root
	return g, bar, fill, face, tag
end

local function decode(info: Info)
	local raw = info.model:GetAttribute("Path")
	if type(raw) == "string" then
		local t0, spd, v0, v1, rest = string.match(raw, "^([^|]+)|([^|]+)|([^|]+)|([^|]+)|(.*)$")
		info.pts = Path.decode(rest or "")
		info.len = Path.length(info.pts)
		info.t0 = tonumber(t0) or 0
		info.spd = tonumber(spd) or 20
		info.v0 = tonumber(v0) or 0
		info.v1 = tonumber(v1) or 0
	else
		info.pts = nil
	end
end

local function foamBlob(m: Model)
	local root = m.PrimaryPart
	if not root then
		return
	end
	for _ = 1, 9 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * (1.6 + math.random() * 1.6)
		p.Color = Color3.fromRGB(250, 252, 255)
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.CFrame = root.CFrame * CFrame.new(math.random(-25, 25) / 10, 2 + math.random() * 2, math.random(-40, 40) / 10)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		p.Parent = m
	end
end

local function update(info: Info)
	local m = info.model
	local state = m:GetAttribute("State")
	local pat = m:GetAttribute("Pat") or 1
	local waiting = state == "queue" or state == "toBay" or state == "bay" or state == "arriving" or (state == "wash" and (m:GetAttribute("Stage") or 1) == 1)
	info.bar.Visible = waiting
	info.face.Visible = waiting
	info.fill.Size = UDim2.fromScale(math.clamp(pat, 0, 1), 1)
	info.fill.BackgroundColor3 = pat > 0.5 and C.green or pat > 0.25 and C.gold or C.red
	local feel = m:GetAttribute("Feel") -- клиенту жарко или холодно
	info.face.Text = feel == "hot" and "🥵" or feel == "cold" and "🥶" or pat > 0.6 and "🙂" or pat > 0.3 and "😐" or "😠"
	local stage = m:GetAttribute("Stage")
	if state == "runaway" then
		info.tag.Text = ("🚨 $%d"):format(m:GetAttribute("Runaway") or 0)
		info.tag.TextColor3 = C.red
		info.gui.AlwaysOnTop = true
		info.gui.MaxDistance = 400
		if not info.hl then
			local h = Instance.new("Highlight")
			h.FillColor = C.red
			h.FillTransparency = 0.6
			h.OutlineColor = C.gold
			h.Parent = m
			info.hl = h
		end
	elseif state == "caught" then
		info.tag.Text = "🧼"
		info.tag.TextColor3 = C.aqua
		if info.hl then
			info.hl.FillColor = C.white
		end
	elseif m:GetAttribute("NoSupply") then
		info.tag.Text = (({ Water = "💧", Shampoo = "🧴", Wax = "🕯️" }) :: any)[m:GetAttribute("NoSupply")] .. "❗"
		info.tag.TextColor3 = C.gold
	elseif state == "wash" and stage then
		local total = m:GetAttribute("Wax") and 6 or 5
		info.tag.Text = ("🧽 %d/%d"):format(math.min(stage, total), total)
		info.tag.TextColor3 = C.aqua
	elseif state == "done" or state == "paying" then
		info.tag.Text = "✨"
		info.tag.TextColor3 = C.gold
	elseif state == "leaving" then
		info.tag.Text = "😊"
	elseif state == "angry" then
		info.tag.Text = "😠"
	else
		info.tag.Text = m:GetAttribute("Wax") and "✨" or ""
		info.tag.TextColor3 = C.gold
	end
end

-- диски и спицы: деталь, центр колеса, поворот относительно центра
function wheelParts(m: Model): { { any } }
	local out, center = {}, {}
	local base = (m.PrimaryPart :: BasePart).CFrame
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d.Name == "Rim" then
			center[d:GetAttribute("W")] = base:PointToObjectSpace(d.Position)
		end
	end
	for _, d in ipairs(m:GetChildren()) do
		local c = d:IsA("BasePart") and center[d:GetAttribute("W")]
		if c then
			table.insert(out, { d, c, CFrame.new(c):Inverse() * base:ToObjectSpace((d :: BasePart).CFrame) })
		end
	end
	return out
end

-- чистая машина искрится, пока не уедет
function shine(m: Model)
	local body = m:FindFirstChild("Body")
	if not body or body:FindFirstChild("Shine") then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Shine"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.55), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(0.2, 0.8)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.LightEmission = 1
	e.Rate = 14
	e.LockedToPart = true
	e.Parent = body
end

-- водитель доволен: моргает фарами, коротко сигналит, из-под колёс летят капли
function goodbye(m: Model)
	local root = m.PrimaryPart
	if not root then
		return
	end
	local lamps = {}
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d.Name == "Headlight" then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 246, 210)
			l.Range = 14
			l.Brightness = 0
			l.Parent = d
			table.insert(lamps, l)
		end
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(215, 238, 255))
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Size = NumberSequence.new(0.5, 1.6)
	e.Transparency = NumberSequence.new(0.6, 1)
	e.Lifetime = NumberRange.new(0.4, 0.8)
	e.Speed = NumberRange.new(1, 3)
	e.Rate = 26
	e.Parent = root
	for k = 1, 2 do
		for _, l in ipairs(lamps) do
			l.Brightness = 5
		end
		Sfx.at(root, "horn", 0.2, 1.25, 0.22)
		task.wait(0.16)
		for _, l in ipairs(lamps) do
			l.Brightness = 0
		end
		task.wait(k == 1 and 0.14 or 3)
	end
	e.Enabled = false
end

-- звуки при смене состояния: дверь, гудок сердитого, визг шин беглеца, пена
local function stateSound(info: Info)
	local m = info.model
	local state = m:GetAttribute("State")
	if state == info.state then
		return
	end
	local first = info.state == nil
	info.state = state
	local root = m.PrimaryPart
	if first or not root then
		return
	end
	if state == "done" then
		shine(m)
	end
	if state == "wash" or state == "paying" then
		Sfx.at(root, "door", 0.8)
	elseif state == "leaving" then
		Sfx.at(root, "door", 0.8)
		task.spawn(goodbye, m)
	elseif state == "angry" then
		Sfx.at(root, "horn", 0.45)
	elseif state == "runaway" then
		Sfx.at(root, "screech", 0.7, 1, 2.5)
	elseif state == "caught" then
		Sfx.at(root, "splat", 1, 0.8)
	end
end

local function track(m: Instance)
	if not m:IsA("Model") or cars[m] then
		return
	end
	if not m.PrimaryPart then
		m:GetPropertyChangedSignal("PrimaryPart"):Wait()
	end
	local g, bar, fill, face, tag = makeGui(m)
	local info: Info = { model = m, pts = nil, t0 = 0, spd = 1, len = 0, gui = g, bar = bar, fill = fill, face = face, tag = tag, hl = nil, engine = Sfx.engine(m.PrimaryPart :: BasePart, m:GetAttribute("Class")), state = nil, v0 = 0, v1 = 0, wheels = wheelParts(m), r = m:GetAttribute("WheelR") or 1.15 }
	cars[m] = info
	decode(info)
	m:GetAttributeChangedSignal("Path"):Connect(function()
		decode(info)
	end)
	m.AttributeChanged:Connect(function(name)
		if name == "Caught" then
			foamBlob(m)
		end
		stateSound(info)
		update(info)
	end)
	stateSound(info)
	update(info)
	m.AncestryChanged:Connect(function()
		if not m.Parent then
			cars[m] = nil
		end
	end)
end

-- Где машина сейчас на этом клиенте
function CarView.cframe(m: Model): CFrame
	return m:GetPivot()
end

function CarView.start()
	local plots = workspace:WaitForChild("Plots")
	local function hookPlot(plot: Instance)
		local folder = plot:WaitForChild("Cars", 10)
		if folder then
			for _, c in ipairs(folder:GetChildren()) do
				task.spawn(track, c)
			end
			folder.ChildAdded:Connect(function(c)
				task.spawn(track, c)
			end)
		end
	end
	for _, p in ipairs(plots:GetChildren()) do
		task.spawn(hookPlot, p)
	end
	plots.ChildAdded:Connect(hookPlot)
	-- едущая машина мягко отодвигает игрока вперёд или назад, а не поднимает его на крышу
	local function pushAside(car: Model)
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local base = car.PrimaryPart
		if not character or not hrp or not base or hrp.Anchored then
			return
		end
		local cf = base.CFrame
		local rel = cf:PointToObjectSpace(hrp.Position)
		local hw, hl = base.Size.X / 2 + 0.9, base.Size.Z / 2 + 1.1
		if math.abs(rel.X) > hw or math.abs(rel.Z) > hl or rel.Y > 11 or rel.Y < -2 then
			return
		end
		local z = rel.Z <= 0 and -(hl + 0.3) or hl + 0.3
		local target = cf:PointToWorldSpace(Vector3.new(rel.X, 3.2, z))
		character:PivotTo(CFrame.new(target) * hrp.CFrame.Rotation)
	end
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		for m, info in pairs(cars) do
			local moving = false
			if info.pts and m.Parent then
				local dist = Path.dist(now - info.t0, info.len, info.spd, info.v0, info.v1)
				m:PivotTo(Path.frame(info.pts, dist, 2.5))
				moving = dist < info.len
				if moving then
					pushAside(m)
					-- колёса вращаются
					local base = (m.PrimaryPart :: BasePart).CFrame
					for _, w in ipairs(info.wheels) do
						(w[1] :: BasePart).CFrame = base * CFrame.new(w[2]) * CFrame.Angles(-dist / info.r, 0, 0) * (w[3] :: CFrame)
					end
				end
			end
			-- в боксе и пока клиент платит мотор заглушен
			local st = info.state
			if moving then
				Sfx.setEngine(info.engine, st == "runaway" and "fast" or "drive")
			elseif st == "bay" or st == "wash" or st == "done" or st == "paying" or st == "caught" then
				Sfx.setEngine(info.engine, "off")
			else
				Sfx.setEngine(info.engine, "idle")
			end
		end
	end)
	local _ = player
end

return CarView
