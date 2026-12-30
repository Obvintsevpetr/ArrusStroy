-- Короткие помощники для сборки моделей из деталей.
local Parts = {}

export type Opts = { [string]: any }

-- Деталь: P(parent, size, cframe, color, material?, extra?)
function Parts.P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if extra then
		for k, v in pairs(extra) do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Цилиндр вдоль оси Y (высота h, диаметр d)
function Parts.cylY(parent: Instance, h: number, d: number, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local o: Opts = extra or {}
	o.Shape = Enum.PartType.Cylinder
	return Parts.P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, o)
end

-- Цилиндр вдоль оси X
function Parts.cylX(parent: Instance, h: number, d: number, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local o: Opts = extra or {}
	o.Shape = Enum.PartType.Cylinder
	return Parts.P(parent, Vector3.new(h, d, d), cf, color, material, o)
end

-- Цилиндр вдоль оси Z
function Parts.cylZ(parent: Instance, h: number, d: number, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local o: Opts = extra or {}
	o.Shape = Enum.PartType.Cylinder
	return Parts.P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, math.rad(90), 0), color, material, o)
end

function Parts.ball(parent: Instance, d: number, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local o: Opts = extra or {}
	o.Shape = Enum.PartType.Ball
	return Parts.P(parent, Vector3.new(d, d, d), cf, color, material, o)
end

-- Клин (наклонная деталь)
function Parts.wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): WedgePart
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if extra then
		for k, v in pairs(extra) do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- ---------------- округлые формы ----------------
-- Брус со скруглёнными рёбрами. r — радиус скругления.
-- edges = "vert" — скруглить только вертикальные углы (дешевле, для больших и фоновых деталей).
-- Возвращает главную деталь и список всех частей (например, чтобы покрасить).
function Parts.rbox(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, r: number?, extra: Opts?, edges: string?): (Part, { BasePart })
	local x, y, z = size.X, size.Y, size.Z
	local rad = math.min(r or 0.25, x / 2 - 0.01, z / 2 - 0.01)
	if edges ~= "vert" then
		rad = math.min(rad, y / 2 - 0.01)
	end
	local d = rad * 2
	local all: { BasePart } = {}
	local small: Opts = extra and table.clone(extra) or {}
	small.CanCollide = false
	small.Name = "Edge"
	local function add(p: BasePart)
		table.insert(all, p)
	end
	local main: Part
	if edges == "vert" then
		main = Parts.P(parent, Vector3.new(x, y, z - d), cf, color, material, extra)
		add(main)
		add(Parts.P(parent, Vector3.new(x - d, y, z), cf, color, material, small))
	else
		main = Parts.P(parent, Vector3.new(x - d, y, z - d), cf, color, material, extra)
		add(main)
		local side: Opts = extra and table.clone(extra) or {}
		side.Name = "Side"
		add(Parts.P(parent, Vector3.new(x, y - d, z - d), cf, color, material, side))
		add(Parts.P(parent, Vector3.new(x - d, y - d, z), cf, color, material, side))
	end
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local h = edges == "vert" and y or y - d
			add(Parts.cylY(parent, h, d, cf * CFrame.new(sx * (x / 2 - rad), 0, sz * (z / 2 - rad)), color, material, table.clone(small)))
			if edges ~= "vert" then
				for sy = -1, 1, 2 do
					add(Parts.ball(parent, d, cf * CFrame.new(sx * (x / 2 - rad), sy * (y / 2 - rad), sz * (z / 2 - rad)), color, material, table.clone(small)))
				end
			end
		end
	end
	if edges ~= "vert" then
		for a = -1, 1, 2 do
			for b = -1, 1, 2 do
				add(Parts.cylX(parent, x - d, d, cf * CFrame.new(0, a * (y / 2 - rad), b * (z / 2 - rad)), color, material, table.clone(small)))
				add(Parts.cylZ(parent, z - d, d, cf * CFrame.new(a * (x / 2 - rad), b * (y / 2 - rad), 0), color, material, table.clone(small)))
			end
		end
	end
	return main, all
end

-- Табличка со скруглёнными углами (плоскость XY). Возвращает прозрачную деталь поверх — на неё вешать надпись.
function Parts.plate(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, r: number?, extra: Opts?): Part
	local x, y, z = size.X, size.Y, size.Z
	local rad = math.min(r or 0.2, x / 2 - 0.01, y / 2 - 0.01)
	local small: Opts = extra and table.clone(extra) or {}
	small.CanCollide = false
	Parts.P(parent, Vector3.new(x, y - rad * 2, z), cf, color, material, extra)
	Parts.P(parent, Vector3.new(x - rad * 2, y, z), cf, color, material, small)
	for a = -1, 1, 2 do
		for b = -1, 1, 2 do
			Parts.cylZ(parent, z, rad * 2, cf * CFrame.new(a * (x / 2 - rad), b * (y / 2 - rad), 0), color, material, table.clone(small))
		end
	end
	return Parts.P(parent, Vector3.new(x, y, z + 0.03), cf, color, Enum.Material.SmoothPlastic, { Name = "Face", Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
end

-- Стержень с круглыми концами между двумя точками (ручки, трубки, шланги)
function Parts.rod(parent: Instance, a: Vector3, b: Vector3, d: number, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local v = b - a
	local up = math.abs(v.Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, up)
	Parts.ball(parent, d, CFrame.new(a), color, material, extra and table.clone(extra) or nil)
	Parts.ball(parent, d, CFrame.new(b), color, material, extra and table.clone(extra) or nil)
	return Parts.cylZ(parent, v.Magnitude, d, cf, color, material, extra and table.clone(extra) or nil)
end

-- Гнутая трубка по точкам
function Parts.tube(parent: Instance, pts: { Vector3 }, d: number, color: Color3, material: Enum.Material?, extra: Opts?)
	for i = 1, #pts - 1 do
		Parts.rod(parent, pts[i], pts[i + 1], d, color, material, extra)
	end
end

-- Кольцо в плоскости XY (ободки, витки шланга)
function Parts.ring(parent: Instance, cf: CFrame, radius: number, d: number, color: Color3, material: Enum.Material?, n: number?, extra: Opts?)
	local k = n or 12
	local seg = 2 * radius * math.tan(math.pi / k) + d * 0.35
	for i = 0, k - 1 do
		local a = i / k * math.pi * 2
		Parts.cylX(parent, seg, d, cf * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0), color, material, extra and table.clone(extra) or nil)
	end
end

-- Эллипсоид: листья, подушки, капли, полотенца
function Parts.egg(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: Opts?): Part
	local p = Parts.P(parent, size, cf, color, material, extra)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Невидимая опорная деталь модели
function Parts.root(m: Model, name: string?, size: Vector3?): Part
	local r = Parts.P(m, size or Vector3.new(1, 1, 1), CFrame.new(), Color3.new(1, 1, 1), nil, {
		Name = name or "Root",
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	m.PrimaryPart = r
	return r
end

-- Надпись на грани детали
function Parts.text(part: BasePart, face: Enum.NormalId, text: string, color: Color3?, bg: Color3?, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	gui.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = bg and 0 or 1
	l.BackgroundColor3 = bg or Color3.new(0, 0, 0)
	l.TextScaled = true
	l.Font = font or Enum.Font.FredokaOne
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = l
	return l
end

-- Табличка над моделью
function Parts.billboard(adornee: BasePart, text: string, studs: Vector2, offset: Vector3, color: Color3?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(studs.X, studs.Y)
	gui.StudsOffsetWorldSpace = offset
	gui.LightInfluence = 0
	gui.MaxDistance = 120
	gui.Adornee = adornee
	gui.Parent = adornee
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.35
	l.Text = text
	l.Parent = gui
	return l
end

-- Свести все детали модели к опоре (для перемещения целиком)
function Parts.weldAll(m: Model)
	local root = m.PrimaryPart
	if not root then
		return
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
		end
	end
end

-- Сдвинуть модель так, чтобы опора оказалась в cf
function Parts.place(m: Model, cf: CFrame)
	m:PivotTo(cf)
end

return Parts
