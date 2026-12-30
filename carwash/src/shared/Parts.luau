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
