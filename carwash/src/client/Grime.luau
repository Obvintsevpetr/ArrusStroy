-- Как выглядит грязная машина: слой пыли и брызг, комья на порогах, пена, капли, потёки, лужа.
-- Кузов разбит на клетки (CarModels.cells). У клетки есть число v:
-- 0 — грязная, 1 — облили водой, 2 — в пене, 3 — растёрли щёткой, 4 — смыли, 5 — вытерли, 6 — воск.
-- Сервер хранит целые числа (атрибут Cells), дробную часть рисует тот, кто моет.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CarModels = require(ReplicatedStorage.Shared.CarModels)
local CarBody = require(ReplicatedStorage.Shared.CarBody)

local Grime = {}

local TEX = "rbxasset://textures/particles/"
local PUFF, SMUT, SPECK = TEX .. "smoke_main.dds", TEX .. "explosion01_smoke_main.dds", TEX .. "fire_sparks_main.dds"
local DUST = Color3.fromRGB(128, 100, 68)
local DRY, WET = Color3.new(1.75, 1.2, 0.68), Color3.new(0.75, 0.46, 0.22)
local FOAM = Color3.new(5, 5, 5)
local AQUA = Color3.new(1, 5, 5)
local FAR = 230

export type Cell = {
	def: CarModels.Cell,
	part: Part,
	dirt: Decal,
	smut: Decal?,
	speck: Decal?,
	foam: Decal,
	clumps: { { any } },
	balls: { { any } }?,
	beads: { { any } }?,
	v: number, -- что нарисовано
	to: number, -- к чему идём
	s: number, -- что подтвердил сервер
	slide: number,
}
export type Info = { model: Model, cells: { Cell }, paint: { { any } }, moving: { [number]: boolean }, paintAt: number, puddle: { Part }?, wet: number, wetColor: Color3 }

local infos: { [Model]: Info } = {}
Grime.infos = infos

local function soft(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, egg: boolean?): Part
	local p = Instance.new("Part")
	p.Name = "Grime"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if egg then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end

local function decal(part: Part, tex: string, color: Color3, z: number): Decal
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Front
	d.Texture = tex
	d.Color3 = color
	d.Transparency = 1
	d.ZIndex = z
	d.Parent = part
	return d
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * math.clamp(t, 0, 1)
end

-- кусочки, которые появляются по мере надобности: пузыри пены и капли воды
local function pieces(info: Info, c: Cell, kind: string): { { any } }
	local out = {}
	local n = kind == "foam" and 5 or 3
	for _ = 1, n do
		local r = c.def.d * 0.3
		local off = Vector3.new((math.random() * 2 - 1) * r, (math.random() * 2 - 1) * r, kind == "foam" and -0.04 or -0.03)
		local size = kind == "foam" and Vector3.new(0.35 + math.random() * 0.55, 0.32 + math.random() * 0.45, 0.3 + math.random() * 0.25)
			or Vector3.new(0.07 + math.random() * 0.08, 0.1 + math.random() * 0.12, 0.06)
		local p = soft(info.model, Vector3.one * 0.05, c.part.CFrame * CFrame.new(off), kind == "foam" and Color3.fromRGB(248, 251, 255) or Color3.fromRGB(205, 232, 255), kind == "foam" and Enum.Material.SmoothPlastic or Enum.Material.Glass, true)
		p.Transparency = kind == "foam" and 0.04 or 0.4
		table.insert(out, { p, off, size })
	end
	return out
end

local function sizePieces(c: Cell, list: { { any } }, k: number, slide: number)
	local world = c.part.CFrame
	local down = world:VectorToObjectSpace(Vector3.new(0, -slide, 0))
	for _, b in ipairs(list) do
		local p = b[1] :: Part
		if k <= 0.03 then
			p.LocalTransparencyModifier = 1
		else
			p.LocalTransparencyModifier = 0
			p.Size = (b[3] :: Vector3) * k
			p.CFrame = world * CFrame.new((b[2] :: Vector3) + Vector3.new(down.X, down.Y, 0))
		end
	end
end

-- нарисовать клетку в состоянии v
local function paintCell(info: Info, c: Cell, v: number)
	c.v = v
	local w = c.def.w
	local stage = math.min(5, math.floor(v))
	local f = v - stage
	local base = mix(0.5, 0.02, w) + (c.def.glass and 0.12 or 0)
	-- грязь: сначала темнеет от воды, потом сходит
	local dirt = stage == 0 and mix(base, 0.86, f) or stage == 1 and mix(0.86, 0.94, f) or stage == 2 and mix(0.94, 1, f) or 1
	c.dirt.Transparency = dirt
	c.dirt.Color3 = DRY:Lerp(WET, math.min(1, f * 2.5 + (stage > 0 and 1 or 0)))
	if c.smut then
		c.smut.Transparency = stage == 0 and mix(0.25, 1, f * 1.2) or 1
	end
	if c.speck then
		c.speck.Transparency = stage == 0 and mix(0.05, 1, f * 1.4) or 1
	end
	for _, b in ipairs(c.clumps) do
		local p = b[1] :: Part
		local k = stage == 0 and 1 - f or 0
		p.LocalTransparencyModifier = k <= 0.05 and 1 or 0
		p.Size = (b[2] :: Vector3) * math.max(0.06, k)
	end
	-- пена: белая шапка, под щёткой оседает, вода её смывает; для воска — желтоватый налёт
	local foam = 1
	if stage == 1 then
		foam = mix(1, 0, f * 1.3)
	elseif stage == 2 then
		foam = mix(0, 0.55, f)
	elseif stage == 3 then
		foam = mix(0.55, 1, f)
	elseif stage == 5 then
		foam = f > 0 and f < 1 and mix(0.75, 0.2, 1 - math.abs(f * 2 - 1)) or 1
	end
	c.foam.Transparency = foam
	c.foam.Color3 = stage == 5 and Color3.new(5, 4.2, 2.2) or FOAM
	local balls = stage == 1 and f or stage == 2 and mix(1, 0.4, f) or stage == 3 and mix(0.4, 0, f) or 0
	if balls > 0 or c.balls then
		c.balls = c.balls or pieces(info, c, "foam")
		sizePieces(c, c.balls :: any, balls, c.slide)
	end
	local beads = stage == 0 and f * 0.8 or stage == 1 and mix(0.8, 0, f * 2) or stage == 3 and f or stage == 4 and 1 - f or 0
	if (beads > 0 and (stage >= 3 or f > 0.3)) or c.beads then
		c.beads = c.beads or pieces(info, c, "water")
		sizePieces(c, c.beads :: any, beads, 0)
	end
end

-- пыль на краске: чем грязнее, тем тусклее цвет
local function paintBody(info: Info)
	local sum, wet = 0, 0
	for _, c in ipairs(info.cells) do
		sum += math.max(0, 1 - c.v)
		wet += (c.v > 0.5 and c.v < 5) and 1 or 0
	end
	local n = math.max(1, #info.cells)
	local k = sum / n
	for _, p in ipairs(info.paint) do
		local part = p[1] :: BasePart
		part.Color = (p[2] :: Color3):Lerp(DUST, 0.5 * k)
		local st = info.model:GetAttribute("State")
		if st ~= "done" and st ~= "paying" and st ~= "leaving" and st ~= "runaway" then
			part.Reflectance = mix(0, 0.06, wet / n)
		end
	end
end

local function readCells(info: Info, instant: boolean?)
	local raw = info.model:GetAttribute("Cells")
	for i, c in ipairs(info.cells) do
		local s = type(raw) == "string" and tonumber(string.sub(raw, i, i)) or 0
		c.s = s :: number
		if c.to < c.s or instant then
			c.to = c.s
			info.moving[i] = true
			if instant then
				paintCell(info, c, c.s)
			end
		end
	end
end

function Grime.attach(m: Model): Info?
	if infos[m] or not m:GetAttribute("Dirty") or not m.PrimaryPart then
		return infos[m]
	end
	local root = (m.PrimaryPart :: BasePart).CFrame
	local info: Info = { model = m, cells = {}, paint = {}, moving = {}, paintAt = 0, puddle = nil, wet = 0, wetColor = DUST }
	infos[m] = info
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d:GetAttribute("Paint") then
			table.insert(info.paint, { d, d.Color })
		end
	end
	for _, def in ipairs(CarModels.cells(m:GetAttribute("Class") or "sedan")) do
		local cf = root * def.cf
		local part = soft(m, Vector3.new(def.d, def.d, 0.05), cf, DUST)
		part.Transparency = 1
		local c: Cell = {
			def = def,
			part = part,
			dirt = decal(part, PUFF, DRY, 1),
			smut = def.w > 0.55 and decal(part, SMUT, Color3.new(1.3, 0.85, 0.45), 2) or nil,
			speck = (def.w > 0.5 or math.random() < 0.4) and decal(part, SPECK, Color3.new(0.5, 0.35, 0.2), 3) or nil,
			foam = decal(part, PUFF, FOAM, 4),
			clumps = {},
			balls = nil,
			beads = nil,
			v = 0,
			to = 0,
			s = 0,
			slide = 0,
		}
		-- комья грязи на низу и у колёс
		if def.w > 0.78 and not def.glass and def.d < 3 then
			for _ = 1, 2 do
				local size = Vector3.new(0.18 + math.random() * 0.42, 0.14 + math.random() * 0.3, 0.12)
				local p = soft(m, size, cf * CFrame.new(math.random() * 1.6 - 0.8, math.random() * 1.2 - 0.6, 0) * CFrame.Angles(0, 0, math.random() * 3), DUST:Lerp(Color3.fromRGB(70, 50, 32), math.random()), Enum.Material.Ground, true)
				table.insert(c.clumps, { p, size })
			end
		end
		table.insert(info.cells, c)
	end
	readCells(info, true)
	paintBody(info)
	m:GetAttributeChangedSignal("Cells"):Connect(function()
		readCells(info)
	end)
	return info
end

function Grime.get(m: Model): Info?
	return infos[m]
end

-- клетку моют: p — сколько сделано на этом этапе (0..1)
function Grime.work(info: Info, i: number, stage: number, p: number)
	local c = info.cells[i]
	local to = stage - 1 + math.clamp(p, 0, 1)
	if to > c.to then
		c.to = to
		info.moving[i] = true
	end
end

-- подсветить клетки, которые ещё остались (когда их мало)
function Grime.hint(info: Info, stage: number, on: boolean, t: number)
	for _, c in ipairs(info.cells) do
		if c.to < stage then
			if on then
				c.foam.Color3 = AQUA
				c.foam.Transparency = 0.62 + 0.25 * math.sin(t * 5)
			elseif c.foam.Color3 == AQUA then
				paintCell(info, c, c.v)
			end
		end
	end
end

-- ---------------- потёки и капли ----------------
type Run = { part: Part, vel: number, floor: number, edge: number, x: number, t: number, live: boolean, out: Vector3 }
local runs: { Run } = {}
local fx = Instance.new("Folder")
fx.Name = "WashFx"
fx.Parent = workspace
for i = 1, 44 do
	local p = soft(fx, Vector3.new(0.1, 0.5, 0.1), CFrame.new(0, -60, 0), DUST, Enum.Material.SmoothPlastic, true)
	p.Reflectance = 0.15
	runs[i] = { part = p, vel = 0, floor = 0, edge = 0, x = 0, t = 0, live = false, out = Vector3.zero }
end
local nextRun = 1

-- вода потекла по кузову от точки hit
function Grime.run(info: Info, hit: Vector3, normal: Vector3, color: Color3)
	local base = info.model.PrimaryPart
	if not base then
		return
	end
	local hw = base.Size.X / 2
	local rel = base.CFrame:PointToObjectSpace(hit + Vector3.new(math.random() - 0.5, math.random() * 0.6 - 0.3, math.random() - 0.5) * 1.6)
	local n = base.CFrame:VectorToObjectSpace(normal)
	-- с крыши и капота вода стекает через край борта
	local side = rel.X >= 0 and 1 or -1
	if math.abs(n.X) < 0.6 and math.abs(n.Z) < 0.6 then
		n = Vector3.new(side, 0, 0)
	end
	if math.abs(n.X) >= math.abs(n.Z) then
		-- потёк лежит на изогнутом борту, а не висит рядом
		local spec = CarBody.SPECS[info.model:GetAttribute("Class") or "sedan"] or CarBody.SPECS.sedan
		local sx = n.X > 0 and 1 or -1
		local on = CarBody.side(rel.Y > spec.belt and spec.cabin or spec.body, sx, rel.Y, rel.Z)
		rel = Vector3.new(on and on.X + sx * 0.05 or sx * (hw - 0.3), rel.Y, rel.Z)
	end
	local r = runs[nextRun]
	nextRun = nextRun % #runs + 1
	r.live = true
	r.t = 0
	r.vel = 1.5 + math.random() * 2
	r.floor = base.Position.Y + 0.1
	r.edge = base.Position.Y + 1.1
	r.part.Color = color
	r.part.Transparency = 0.12
	r.part.Size = Vector3.new(0.1 + math.random() * 0.09, 0.35 + math.random() * 0.7, 0.1)
	r.part.CFrame = base.CFrame * CFrame.new(rel)
	-- лужа под машиной растёт и берёт цвет стекающей воды
	info.wet = math.min(1, info.wet + 0.006)
	info.wetColor = info.wetColor:Lerp(color, 0.05)
end

local function puddle(info: Info, dt: number)
	local base = info.model.PrimaryPart
	if info.wet <= 0.02 or not base then
		return
	end
	if not info.puddle then
		local list = {}
		for i = 1, 5 do
			local p = soft(fx, Vector3.one, CFrame.new(base.Position), DUST, Enum.Material.SmoothPlastic, true)
			p.Reflectance = 0.22
			p.Transparency = 0.6
			p:SetAttribute("X", i == 1 and 0 or (i % 2 == 0 and -1 or 1) * (2.2 + math.random() * 1.6))
			p:SetAttribute("Z", i == 1 and 0 or (i <= 3 and -1 or 1) * (2 + math.random() * 3))
			p:SetAttribute("S", i == 1 and 8.5 or 4 + math.random() * 3)
			p.CFrame = base.CFrame * CFrame.new(p:GetAttribute("X"), 0.12 + i * 0.004, p:GetAttribute("Z"))
			table.insert(list, p)
		end
		info.puddle = list
	end
	for _, p in ipairs(info.puddle :: { Part }) do
		local s = (p:GetAttribute("S") :: number) * math.sqrt(info.wet)
		p.Size = Vector3.new(s, 0.05, s * 1.25)
		p.Color = p.Color:Lerp(info.wetColor, math.min(1, dt * 2))
	end
end

local function dryPuddle(info: Info)
	info.wet = 0
	if info.puddle then
		for _, p in ipairs(info.puddle) do
			game:GetService("TweenService"):Create(p, TweenInfo.new(7), { Transparency = 1, Size = p.Size * Vector3.new(0.7, 1, 0.7) }):Play()
			game:GetService("Debris"):AddItem(p, 7.2)
		end
		info.puddle = nil
	end
end

local lookAt = 0
function Grime.start()
	RunService.Heartbeat:Connect(function(dt)
		for m, info in pairs(infos) do
			if not m.Parent then
				dryPuddle(info)
				infos[m] = nil
				continue
			end
			local changed = false
			for i in pairs(info.moving) do
				local c = info.cells[i]
				local v = c.v < c.to and math.min(c.to, c.v + dt * 4.5) or c.to
				paintCell(info, c, v)
				changed = true
				-- пена медленно сползает вниз
				if v >= 1.6 and v < 3.4 and c.balls and c.slide < 0.5 then
					c.slide += dt * 0.05
				elseif v >= c.to then
					info.moving[i] = nil
				end
			end
			if changed and os.clock() - info.paintAt > 0.1 then
				info.paintAt = os.clock()
				paintBody(info)
			end
			puddle(info, dt)
			-- машина уехала с места — лужа остаётся в боксе и высыхает
			if info.puddle and m:GetAttribute("Path") then
				dryPuddle(info)
			end
		end
		for _, r in ipairs(runs) do
			if r.live then
				r.t += dt
				local y = r.part.Position.Y
				r.vel += (y < r.edge and 45 or 5) * dt
				local pos = r.part.Position - Vector3.new(0, r.vel * dt, 0)
				if pos.Y <= r.floor or r.t > 3 then
					r.live = false
					r.part.CFrame = CFrame.new(0, -60, 0)
				else
					r.part.CFrame = CFrame.new(pos) * r.part.CFrame.Rotation
				end
			end
		end
		-- новые машины рядом пачкаем постепенно
		if os.clock() > lookAt then
			lookAt = os.clock() + 0.4
			local plots = workspace:FindFirstChild("Plots")
			local cam = workspace.CurrentCamera.CFrame.Position
			if plots then
				for _, plot in ipairs(plots:GetChildren()) do
					local folder = plot:FindFirstChild("Cars")
					if folder then
						for _, m in ipairs(folder:GetChildren()) do
							if m:IsA("Model") and not infos[m] and m:GetAttribute("Dirty") and m.PrimaryPart and (m.PrimaryPart.Position - cam).Magnitude < FAR then
								Grime.attach(m)
								return
							end
						end
					end
				end
			end
		end
	end)
end

return Grime
