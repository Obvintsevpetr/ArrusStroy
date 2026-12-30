-- Солнечный город: дорога с участками по обе стороны, тротуары, пальмы, дома вокруг.
-- Смена дня и ночи: атрибуты workspace Day (номер дня) и Clock (часы 0..24).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Parts = require(Shared.Parts)
local ItemModels = require(Shared.ItemModels)
local City = require(script.Parent.City)
local P = Parts.P

local World = {}

local M = Enum.Material
local ASPHALT = Color3.fromRGB(60, 62, 68)
local SIDEWALK = Color3.fromRGB(205, 200, 190)
local GRASS = Color3.fromRGB(110, 190, 90)
local WHITE = Color3.fromRGB(246, 247, 249)
local LINE = Color3.fromRGB(245, 245, 240)

World.folder = nil :: Folder?
World.onNewDay = nil :: ((number) -> ())?

local function palm(parent: Instance, pos: Vector3, h: number, seed: number)
	local rng = Random.new(seed)
	local m = Instance.new("Model")
	m.Name = "Palm"
	local lean = rng:NextNumber(-0.12, 0.12)
	local seg = math.floor(h / 1.6)
	local top = pos
	for k = 0, seg - 1 do
		local p = pos + Vector3.new(lean * k * 1.6 * 0.3 * k / seg, 0.8 + k * 1.6, 0)
		Parts.cylY(m, 1.7, 1.25 - k * 0.04, CFrame.new(p), k % 2 == 0 and Color3.fromRGB(140, 105, 70) or Color3.fromRGB(122, 92, 60), M.Wood)
		top = p
	end
	top += Vector3.new(0, 1, 0)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + rng:NextNumber(0, 0.3)
		local cf = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-18), 0, 0) * CFrame.new(0, 0, -3.4)
		P(m, Vector3.new(1.7, 0.2, 7), cf, Color3.fromRGB(60, 165, 75), M.Grass, { CanCollide = false })
		P(m, Vector3.new(1.2, 0.18, 4), cf * CFrame.new(0, -0.7, -4.6) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(70, 180, 85), M.Grass, { CanCollide = false })
	end
	for k = 0, 2 do
		Parts.ball(m, 0.9, CFrame.new(top + Vector3.new(math.cos(k * 2) * 0.7, -0.8, math.sin(k * 2) * 0.7)), Color3.fromRGB(110, 80, 40))
	end
	m.Parent = parent
end

-- Жилой дом: этажи, окна с рамами и подоконниками, балконы, подъезд, крыша. Фасад смотрит в -Z.
local function building(parent: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3, seed: number)
	local rng = Random.new(seed)
	local m = Instance.new("Model")
	m.Name = "Building"
	local trimC = color:Lerp(Color3.new(1, 1, 1), 0.55)
	local dark = color:Lerp(Color3.fromRGB(60, 55, 70), 0.35)
	local soft = { CanCollide = false, CastShadow = false, CanQuery = false }
	Parts.rbox(m, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), color, M.SmoothPlastic, 1.6, nil, "vert")
	-- карниз в два слоя и парапет
	Parts.rbox(m, Vector3.new(w + 1, 0.7, d + 1), cf * CFrame.new(0, h - 0.4, 0), trimC, M.Concrete, 2, table.clone(soft), "vert")
	Parts.rbox(m, Vector3.new(w + 1.8, 0.9, d + 1.8), cf * CFrame.new(0, h + 0.4, 0), Color3.fromRGB(225, 225, 222), M.Concrete, 2.2, nil, "vert")
	Parts.rbox(m, Vector3.new(w + 0.5, 2.2, d + 0.5), cf * CFrame.new(0, 1.1, 0), Color3.fromRGB(125, 122, 125), M.Slate, 1.8, nil, "vert")
	local floors = math.floor((h - 2) / 7)
	local cols = math.max(2, math.floor((w - 2) / 6.4))
	local step = (w - 3) / cols
	local bc = rng:NextInteger(0, cols - 1)
	for f = 0, floors - 1 do
		if f > 0 then
			P(m, Vector3.new(w - 2.6, 0.3, 0.3), cf * CFrame.new(0, 0.9 + f * 7, -d / 2 - 0.1), trimC, M.Concrete, table.clone(soft))
		end
		for c = 0, cols - 1 do
			local x = -w / 2 + 1.5 + (c + 0.5) * step
			local y = 4.4 + f * 7
			-- у подъезда окна нет
			if f == 0 and math.abs(x) < 4.4 then
				continue
			end
			local at = cf * CFrame.new(x, y, -d / 2)
			-- свет в окнах зажигает клиент (NightLights), когда темнеет
			local lit = rng:NextNumber() < 0.45
			P(m, Vector3.new(3.9, 4.5, 0.24), at * CFrame.new(0, 0, -0.06), WHITE, M.SmoothPlastic, table.clone(soft))
			local win = P(m, Vector3.new(3.3, 3.9, 0.3), at * CFrame.new(0, 0, -0.09), Color3.fromRGB(96, 146, 194), M.Glass, { Name = lit and "NightWindow" or "Window", CanCollide = false, CastShadow = false })
			if lit then
				win:SetAttribute("Night", true)
			end
			P(m, Vector3.new(0.18, 3.9, 0.36), at * CFrame.new(0, 0, -0.1), WHITE, M.SmoothPlastic, table.clone(soft))
			P(m, Vector3.new(4.3, 0.26, 0.8), at * CFrame.new(0, -2.35, -0.35), trimC, M.Concrete, table.clone(soft))
			local extra = rng:NextInteger(1, 6)
			if c == bc and f > 0 then
				-- балкон с перилами и цветами
				local b = at * CFrame.new(0, -2.4, -1.4)
				Parts.rbox(m, Vector3.new(5, 0.35, 2.5), b, Color3.fromRGB(226, 226, 224), M.Concrete, 0.5, { CanCollide = false }, "vert")
				for k = 0, 6 do
					P(m, Vector3.new(0.12, 1.6, 0.12), b * CFrame.new(-2.2 + k * 0.733, 0.95, -1.1), dark, M.Metal, table.clone(soft))
				end
				Parts.rod(m, (b * CFrame.new(-2.3, 1.8, -1.1)).Position, (b * CFrame.new(2.3, 1.8, -1.1)).Position, 0.2, dark, M.Metal, soft)
				if (f + seed) % 2 == 0 then
					for k = 0, 3 do
						Parts.egg(m, Vector3.new(1, 0.8, 0.7), b * CFrame.new(-1.6 + k, 1.7, -1.35), k % 2 == 0 and Color3.fromRGB(255, 110, 150) or Color3.fromRGB(80, 175, 85), M.Grass, table.clone(soft))
					end
				end
			elseif extra == 1 then
				-- кондиционер под окном
				Parts.rbox(m, Vector3.new(1.9, 1.2, 0.9), at * CFrame.new(0.9, -3.2, -0.5), Color3.fromRGB(235, 237, 240), M.SmoothPlastic, 0.2, table.clone(soft), "vert")
				Parts.cylZ(m, 0.1, 0.9, at * CFrame.new(0.7, -3.2, -0.97), Color3.fromRGB(70, 74, 82), M.Metal, table.clone(soft))
			elseif extra == 2 then
				-- ставни
				for sx = -1, 1, 2 do
					P(m, Vector3.new(0.9, 4.3, 0.2), at * CFrame.new(sx * 2.45, 0, -0.12), dark, M.WoodPlanks, table.clone(soft))
				end
			end
		end
		-- окна на торцах
		for side = -1, 1, 2 do
			P(m, Vector3.new(0.24, 3.6, 3.6), cf * CFrame.new(side * (w / 2 + 0.02), 4.4 + f * 7, -d / 5), WHITE, M.SmoothPlastic, table.clone(soft))
			P(m, Vector3.new(0.3, 3, 3), cf * CFrame.new(side * (w / 2 + 0.05), 4.4 + f * 7, -d / 5), Color3.fromRGB(96, 146, 194), M.Glass, table.clone(soft))
		end
	end
	-- водосточные трубы
	for side = -1, 1, 2 do
		Parts.cylY(m, h - 1, 0.4, cf * CFrame.new(side * (w / 2 - 1.3), h / 2, -d / 2 - 0.25), dark, M.Metal, table.clone(soft))
	end
	-- подъезд: ступени, дверь, козырёк, фонарь, кусты
	local e = cf * CFrame.new(0, 0, -d / 2)
	Parts.rbox(m, Vector3.new(7, 0.5, 3.4), e * CFrame.new(0, 0.3, -1.6), Color3.fromRGB(205, 203, 200), M.Concrete, 0.6, nil, "vert")
	P(m, Vector3.new(4.8, 6.4, 0.3), e * CFrame.new(0, 3.6, -0.12), WHITE, M.SmoothPlastic, table.clone(soft))
	P(m, Vector3.new(4, 6, 0.34), e * CFrame.new(0, 3.5, -0.16), Color3.fromRGB(92, 62, 46), M.Wood)
	P(m, Vector3.new(0.1, 6, 0.4), e * CFrame.new(0, 3.5, -0.18), Color3.fromRGB(50, 34, 26), M.Wood, table.clone(soft))
	for side = -1, 1, 2 do
		P(m, Vector3.new(1.2, 2, 0.4), e * CFrame.new(side, 4.8, -0.18), Color3.fromRGB(150, 195, 225), M.Glass, table.clone(soft))
		Parts.ball(m, 0.28, e * CFrame.new(side * 0.35, 3.3, -0.4), Color3.fromRGB(230, 190, 80), M.Metal, table.clone(soft))
		Parts.egg(m, Vector3.new(2.6, 2, 2), e * CFrame.new(side * 5, 0.9, -1.4), Color3.fromRGB(70, 160, 80), M.Grass, { CanCollide = false })
		Parts.rod(m, (e * CFrame.new(side * 3.2, 0.5, -3)).Position, (e * CFrame.new(side * 3.2, 7.3, -3)).Position, 0.26, dark, M.Metal, soft)
	end
	Parts.rbox(m, Vector3.new(7.6, 0.4, 3.8), e * CFrame.new(0, 7.5, -1.7), Color3.fromRGB(255, 120, 90), M.SmoothPlastic, 0.8, nil, "vert")
	Parts.ball(m, 0.7, e * CFrame.new(0, 7, -1), Color3.fromRGB(255, 240, 200), M.Neon, { Name = "NightGlow", CanCollide = false, CastShadow = false })
	-- крыша: бак или кондиционер, выход, антенна, труба
	if seed % 2 == 0 then
		Parts.cylY(m, 5, 5, cf * CFrame.new(w / 4, h + 5, 3), Color3.fromRGB(150, 105, 70), M.WoodPlanks)
		for y = 3.4, 6.6, 1.6 do
			Parts.cylY(m, 0.2, 5.15, cf * CFrame.new(w / 4, h + y, 3), Color3.fromRGB(95, 70, 55), M.Metal, table.clone(soft))
		end
		Parts.egg(m, Vector3.new(5.6, 2.4, 5.6), cf * CFrame.new(w / 4, h + 7.5, 3), Color3.fromRGB(95, 70, 55), M.Metal)
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.78
			Parts.cylY(m, 2, 0.4, cf * CFrame.new(w / 4 + math.cos(a) * 2, h + 1.7, 3 + math.sin(a) * 2), Color3.fromRGB(80, 84, 92), M.Metal, table.clone(soft))
		end
	else
		Parts.rbox(m, Vector3.new(5, 2.6, 4), cf * CFrame.new(w / 4, h + 2.2, 2), Color3.fromRGB(205, 210, 215), M.SmoothPlastic, 0.4)
		Parts.cylY(m, 0.2, 2.6, cf * CFrame.new(w / 4, h + 3.55, 2), Color3.fromRGB(70, 74, 82), M.Metal, table.clone(soft))
	end
	P(m, Vector3.new(5, 4.5, 5), cf * CFrame.new(-w / 4, h + 3.1, 4), trimC, M.SmoothPlastic)
	P(m, Vector3.new(2, 3.4, 0.2), cf * CFrame.new(-w / 4, h + 2.6, 1.45), Color3.fromRGB(90, 96, 108), M.Metal, table.clone(soft))
	Parts.cylY(m, 8, 0.2, cf * CFrame.new(-w / 4, h + 9, 4), Color3.fromRGB(180, 185, 195), M.Metal, table.clone(soft))
	for k = 0, 2 do
		Parts.cylX(m, 2.2 - k * 0.5, 0.12, cf * CFrame.new(-w / 4, h + 10.5 + k, 4), Color3.fromRGB(180, 185, 195), M.Metal, table.clone(soft))
	end
	m.Parent = parent
end

-- Туннель в холме на краю острова: из него выезжают и в него уезжают машины. cf — въезд, дорога уходит в -Z
local function tunnel(parent: Instance, cf: CFrame, rh: number)
	local m = Instance.new("Model")
	m.Name = "Tunnel"
	local stone = Color3.fromRGB(176, 172, 168)
	local w, h = rh * 2, 17
	for side = -1, 1, 2 do
		P(m, Vector3.new(4, h + 3, 9), cf * CFrame.new(side * (rh + 2), h / 2 + 1.5, -4), stone, M.Slate)
		Parts.cylY(m, h + 4, 3, cf * CFrame.new(side * (rh + 3.6), h / 2 + 2, 0.4), Color3.fromRGB(200, 197, 192), M.Concrete)
		Parts.ball(m, 3.2, cf * CFrame.new(side * (rh + 3.6), h + 4.6, 0.4), Color3.fromRGB(200, 197, 192), M.Concrete)
	end
	P(m, Vector3.new(w + 8, 5, 9), cf * CFrame.new(0, h + 2, -4), stone, M.Slate)
	P(m, Vector3.new(w + 12, 1, 10.5), cf * CFrame.new(0, h + 5, -4), Color3.fromRGB(200, 197, 192), M.Concrete)
	P(m, Vector3.new(w, h, 0.4), cf * CFrame.new(0, h / 2, -7), Color3.fromRGB(12, 13, 17), M.SmoothPlastic, { CastShadow = false })
	for k = -2, 2 do
		Parts.ball(m, 0.9, cf * CFrame.new(k * 6, h - 0.8, 0.4), Color3.fromRGB(255, 225, 150), M.Neon, { Name = "NightGlow", CanCollide = false, CastShadow = false })
	end
	-- холм сверху: несколько зелёных склонов и камни
	local g = { Color3.fromRGB(96, 172, 80), Color3.fromRGB(112, 188, 92), Color3.fromRGB(84, 156, 72) }
	Parts.egg(m, Vector3.new(w + 60, 52, 46), cf * CFrame.new(0, 2, -31), g[1], M.Grass)
	Parts.egg(m, Vector3.new(46, 34, 40), cf * CFrame.new(-rh - 22, 0, -24), g[2], M.Grass)
	Parts.egg(m, Vector3.new(50, 38, 42), cf * CFrame.new(rh + 22, 0, -25), g[3], M.Grass)
	for k = 0, 4 do
		Parts.egg(m, Vector3.new(4 + k % 3, 3, 4), cf * CFrame.new((k - 2) * 17, 0.8, 1 + (k % 2) * 2 - (math.abs(k - 2) < 2 and 40 or 0)), Color3.fromRGB(150, 150, 154), M.Slate)
	end
	m.Parent = parent
end

-- пляж: зонтик с лежаком
local function umbrella(parent: Instance, cf: CFrame, color: Color3)
	local m = Instance.new("Model")
	m.Name = "Umbrella"
	Parts.cylY(m, 8, 0.3, cf * CFrame.new(0, 4, 0), Color3.fromRGB(240, 240, 240), M.Metal)
	for k = 0, 7 do
		local a = cf * CFrame.new(0, 7.9, 0) * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.Angles(math.rad(-20), 0, 0)
		P(m, Vector3.new(3.1, 0.12, 4), a * CFrame.new(0, 0, -2), k % 2 == 0 and color or Color3.fromRGB(250, 250, 250), M.Fabric, { CanCollide = false })
	end
	Parts.ball(m, 0.5, cf * CFrame.new(0, 8.1, 0), color)
	for i = 0, 4 do
		Parts.cylX(m, 2.4, 0.42, cf * CFrame.new(3.4, 0.9, -2 + i * 0.8), Color3.fromRGB(235, 200, 140), M.Wood)
	end
	P(m, Vector3.new(2.4, 0.2, 2), cf * CFrame.new(3.4, 1.5, 2.4) * CFrame.Angles(math.rad(-40), 0, 0), color, M.Fabric)
	m.Parent = parent
end

-- Одна улица с участками по обе стороны; строится вокруг z = 0, потом сдвигается на своё место
local function street(parent: Instance, k: number)
	local f = Instance.new("Folder")
	f.Name = "Street" .. k
	local half = Config.MAP_HALF
	local rh, sw = Config.ROAD_HALF, Config.SIDEWALK
	local cx, ch = City.CROSS_X, City.CROSS_HALF
	P(f, Vector3.new(half * 2 + 10, 0.4, rh * 2), CFrame.new(0, 0.05, 0), ASPHALT, M.Asphalt, { Name = "Road" })
	for x = -half + 6, half - 6, 14 do
		if math.abs(math.abs(x) - cx) > ch + 12 then
			for _, z in ipairs({ -0.35, 0.35 }) do
				P(f, Vector3.new(14, 0.42, 0.35), CFrame.new(x, 0.06, z), Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
			end
			for _, z in ipairs({ -rh + 0.6, rh - 0.6 }) do
				P(f, Vector3.new(6, 0.42, 0.3), CFrame.new(x, 0.06, z), LINE, M.SmoothPlastic, { CanCollide = false, CastShadow = false })
			end
		end
	end
	-- тротуары кусками между перекрёстками
	for _, r in ipairs({ { -half, -cx - ch }, { -cx + ch, cx - ch }, { cx + ch, half } }) do
		local len, mid = r[2] - r[1], (r[1] + r[2]) / 2
		for side = -1, 1, 2 do
			P(f, Vector3.new(len, 0.7, sw), CFrame.new(mid, 0.2, side * (rh + sw / 2)), SIDEWALK, M.Concrete, { Name = "Sidewalk" })
			P(f, Vector3.new(len, 0.75, 0.5), CFrame.new(mid, 0.22, side * (rh + 0.25)), Color3.fromRGB(235, 235, 230), M.Concrete)
		end
	end
	for _, x in ipairs({ -14, 14, -300, 300, -350, 350 }) do
		for side = -1, 1, 2 do
			if Config.sidewalkFree(x, side, 2) then
				palm(f, Vector3.new(x, 0.5, side * (rh + sw / 2)), 12 + (math.abs(x) % 3) * 2, math.abs(x) + side)
			end
		end
	end
	for x = -350, 350, 50 do
		for side = -1, 1, 2 do
			if Config.sidewalkFree(x, side, 2) and math.abs(math.abs(x) - cx) > ch + 8 then
				local lamp = ItemModels.build("lamp")
				lamp:PivotTo(CFrame.new(x, 0.55, side * (rh + 1.2)) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0))
				lamp:ScaleTo(1.4)
				lamp.Parent = f
			end
		end
	end
	City.build(f, k)
	for side = -1, 1, 2 do
		tunnel(f, CFrame.new(side * half, 0, 0) * CFrame.Angles(0, -side * math.pi / 2, 0), rh)
	end
	local shift = Vector3.new(0, 0, Config.STREET_Z[k])
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame += shift
		end
	end
	f.Parent = parent
end

local function build(): Folder
	local f = Instance.new("Folder")
	f.Name = "City"
	f.Parent = workspace
	local half = Config.MAP_HALF
	local rh, sw = Config.ROAD_HALF, Config.SIDEWALK
	local cx = City.CROSS_X
	-- остров — квадрат: газон, песчаный пляж со спуском к морю
	local sand = Color3.fromRGB(240, 218, 165)
	P(f, Vector3.new(half * 2, 2, half * 2), CFrame.new(0, -1.05, 0), GRASS, M.Grass, { Name = "Ground" })
	local beach = 46
	P(f, Vector3.new((half + beach) * 2, 10, (half + beach) * 2), CFrame.new(0, -5.5, 0), sand, M.Sand, { Name = "Beach" })
	for k = 0, 3 do
		Parts.wedge(f, Vector3.new((half + beach) * 2, 9, 34), CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, -5, -(half + beach + 17)), sand, M.Sand)
		Parts.egg(f, Vector3.new(66, 9.4, 66), CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(half + beach - 2, -5.3, half + beach - 2), sand, M.Sand)
	end
	street(f, 1)
	street(f, 2)
	-- поперечные улицы до края острова
	for _, x in ipairs({ -cx, cx }) do
		for side = -1, 1, 2 do
			local z0 = 290
			local len = half - z0 + 5
			local mid = side * (z0 + len / 2)
			P(f, Vector3.new(City.CROSS_HALF * 2, 0.4, len), CFrame.new(x, 0.05, mid), ASPHALT, M.Asphalt, { Name = "Road" })
			for _, dx in ipairs({ -0.35, 0.35 }) do
				P(f, Vector3.new(0.35, 0.42, len), CFrame.new(x + dx, 0.06, mid), Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false })
			end
			for _, sx in ipairs({ -1, 1 }) do
				P(f, Vector3.new(sw, 0.7, len), CFrame.new(x + sx * (City.CROSS_HALF + sw / 2), 0.2, mid), SIDEWALK, M.Concrete, { Name = "Sidewalk" })
			end
			tunnel(f, CFrame.new(x, 0, side * half) * CFrame.Angles(0, side > 0 and math.pi or 0, 0), City.CROSS_HALF)
		end
	end
	-- жилые дома: ряды за участками и вдоль поперечных улиц
	local colors = {
		Color3.fromRGB(255, 220, 180), Color3.fromRGB(180, 220, 255), Color3.fromRGB(255, 190, 200),
		Color3.fromRGB(200, 240, 200), Color3.fromRGB(250, 240, 200), Color3.fromRGB(220, 200, 255),
	}
	local n = 0
	local function house(cf: CFrame, w: number, h: number)
		n += 1
		building(f, cf, w, 20, h, colors[n % #colors + 1], n * 31)
	end
	for side = -1, 1, 2 do
		for k = 0, 7 do
			house(CFrame.new(-155 + k * 44.3, 0, side * 316) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0), 30 + (k * 5) % 9, 23 + (k * 14 + side * 7) % 28)
		end
		for _, z in ipairs({ 236, 278, 320 }) do
			for zs = -1, 1, 2 do
				house(CFrame.new(side * (cx + 40), 0, zs * z) * CFrame.Angles(0, side > 0 and -math.pi / 2 or math.pi / 2, 0) * CFrame.Angles(0, math.pi, 0), 32, 23 + (z + zs * 7) % 22)
			end
		end
	end
	-- деревья, кусты и камни на свободных газонах
	local rng = Random.new(5)
	local function free(x: number, z: number): boolean
		local ax, az = math.abs(x), math.abs(z)
		if ax < 182 then
			return az > 334 or az < 4 and ax < 176
		end
		if math.abs(ax - cx) < 30 then
			return false
		end
		if ax > 270 and az > 212 then
			return true
		end
		return ax > 232 and az < 66 and not (x < 0 and z < -20)
	end
	local count = 0
	for _ = 1, 900 do
		local x, z = rng:NextNumber(-half + 14, half - 14), rng:NextNumber(-half + 12, half - 12)
		if count < 74 and free(x, z) and math.abs(z) > 6 then
			count += 1
			if count % 5 == 0 then
				for k = 0, 2 do
					Parts.egg(f, Vector3.new(3.4 - k * 0.6, 2.4, 3), CFrame.new(x + k * 1.6, 0.9, z + (k % 2) * 1.4), k % 2 == 0 and Color3.fromRGB(70, 160, 80) or Color3.fromRGB(92, 186, 96), M.Grass, { CanCollide = false })
				end
			else
				City.tree(f, Vector3.new(x, 0, z), rng:NextNumber(0.9, 1.5))
			end
		end
	end
	-- пляж: пальмы, зонтики, лодки
	for k = 0, 3 do
		local side = CFrame.Angles(0, k * math.pi / 2, 0)
		for i = -5, 5 do
			local x = i * 62 + (k % 2) * 14
			if math.abs(math.abs(x) - cx) > 58 and math.abs(math.abs(x) - 145) > 58 or k % 2 == 0 and math.abs(math.abs(x) - cx) > 58 then
				local at = side * CFrame.new(x, -0.5, -(half + 22 + (i % 2) * 8))
				if i % 2 == 0 then
					palm(f, at.Position, 13 + (i % 3) * 2, i * 7 + k)
				else
					umbrella(f, at, ({ Color3.fromRGB(255, 90, 110), Color3.fromRGB(60, 170, 255), Color3.fromRGB(255, 180, 50) })[(i + 5) % 3 + 1])
				end
			end
		end
	end
	-- точка появления: у автобусной остановки, пока игрок выбирает участок
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 4)
	spawn.CFrame = CFrame.new(-14, 0.5, Config.STREET_Z[1] + rh + sw / 2)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = f
	-- море вокруг (кусками, чтобы сервер не замирал)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		terrain.WaterColor = Color3.fromRGB(40, 150, 200)
		terrain.WaterTransparency = 0.45
		terrain.WaterReflectance = 0.35
		terrain.WaterWaveSize = 0.18
		terrain.WaterWaveSpeed = 9
		task.spawn(function()
			local T, R = 256, 1024
			for x = -R, R - T, T do
				for z = -R, R - T, T do
					terrain:FillBlock(CFrame.new(x + T / 2, -10, z + T / 2), Vector3.new(T, 12, T), M.Water)
				end
				task.wait()
			end
		end)
	end
	return f
end

local function setupLighting()
	Lighting.ClockTime = Config.DAY_START_HOUR
	Lighting.Brightness = 2.2
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.8
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
	Lighting.Ambient = Color3.fromRGB(70, 70, 80)
	Lighting.GeographicLatitude = 30
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.25
	atmo.Haze = 0.6
	atmo.Color = Color3.fromRGB(200, 225, 255)
	atmo.Decay = Color3.fromRGB(110, 150, 200)
	atmo.Glare = 0.2
	atmo.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 9
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 26
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Color"
	cc.Saturation = 0.12
	cc.Contrast = 0.06
	cc.Brightness = 0.02
	cc.Parent = Lighting
	-- облака
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = Instance.new("Clouds")
		clouds.Cover = 0.55
		clouds.Density = 0.5
		clouds.Color = Color3.fromRGB(255, 255, 255)
		clouds.Parent = terrain
	end
	local sun = Instance.new("SunRaysEffect")
	sun.Intensity = 0.04
	sun.Spread = 0.6
	sun.Parent = Lighting
end

-- Ночь: 21..6 часов
function World.isNight(clock: number?): boolean
	local c = clock or Lighting.ClockTime
	return c >= 20.5 or c < 6
end

local function dayCycle()
	local day = 1
	workspace:SetAttribute("Day", day)
	local hoursPerSec = 24 / Config.DAY_LENGTH
	local clock = Config.DAY_START_HOUR
	local wasNight = nil
	while true do
		local dt = task.wait(0.25)
		clock += dt * hoursPerSec
		if clock >= 24 then
			clock -= 24
		end
		-- новый рабочий день начинается в 8 утра
		local prev = workspace:GetAttribute("Clock") or clock
		if prev < Config.DAY_START_HOUR and clock >= Config.DAY_START_HOUR then
			day += 1
			workspace:SetAttribute("Day", day)
			if World.onNewDay then
				task.spawn(World.onNewDay, day)
			end
		end
		workspace:SetAttribute("Clock", clock)
		Lighting.ClockTime = clock
		local night = World.isNight(clock)
		if night ~= wasNight then
			wasNight = night
			-- яркость, окна, вывески и фонари плавно меняет клиент (NightLights)
			workspace:SetAttribute("Night", night)
		end
	end
end

function World.start()
	setupLighting()
	World.folder = build()
	City.start()
	task.spawn(dayCycle)
end

return World
