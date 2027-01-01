-- Участки мойки: площадка, разметка, офис с кассой, боксы, вывеска хозяина.
-- Игрок сам выбирает свободный участок (табличка «Занять участок»).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Parts = require(Shared.Parts)
local ItemModels = require(Shared.ItemModels)
local Lang = require(Shared.Lang)
local Placement = require(Shared.Placement)
local P = Parts.P

local Plots = {}

local M = Enum.Material
Plots.FLOOR = 0.5 -- верх площадки участка
local FLOOR = Plots.FLOOR

local CONCRETE = Color3.fromRGB(196, 198, 202)
local LANE = Color3.fromRGB(72, 76, 84)
local TEAL = Color3.fromRGB(30, 190, 200)
local WHITE = Color3.fromRGB(245, 247, 250)
local BAYFLOOR = Color3.fromRGB(120, 150, 175)

export type Plot = {
	index: number,
	cf: CFrame,
	owner: Player?,
	folder: Folder,
	base: Model,
	bays: Folder,
	items: Folder,
	boxes: Folder,
	cars: Folder,
	npcs: Folder,
	litter: Folder,
	walls: Folder,
	bayCount: number,
	sign: TextLabel,
	stars: TextLabel,
	register: BasePart,
	payPrompt: ProximityPrompt,
	helpers: { [Player]: boolean },
}

Plots.list = {} :: { Plot }
Plots.byOwner = {} :: { [Player]: Plot }
Plots.onClaim = nil :: ((Player, Plot) -> ())?
Plots.onBuyBay = nil :: ((Player, number) -> ())?

-- ---------------- координаты ----------------
function Plots.toWorld(plot: Plot, x: number, z: number, y: number?): Vector3
	return (plot.cf * CFrame.new(x, y or FLOOR, z)).Position
end

function Plots.cfAt(plot: Plot, x: number, z: number, rot: number?, y: number?): CFrame
	return plot.cf * CFrame.new(x, y or FLOOR, z) * CFrame.Angles(0, (rot or 0) * math.pi / 2, 0)
end

function Plots.toLocal(plot: Plot, pos: Vector3): Vector3
	return plot.cf:PointToObjectSpace(pos)
end

function Plots.at(pos: Vector3): Plot?
	for _, plot in ipairs(Plots.list) do
		local l = Plots.toLocal(plot, pos)
		if l.X > -Config.PLOT_W / 2 and l.X < Config.PLOT_W / 2 and l.Z > -2 and l.Z < Config.PLOT_D then
			return plot
		end
	end
	return nil
end

-- Может ли игрок работать на этом участке (хозяин или помощник с разрешением)
function Plots.canWork(plot: Plot, player: Player): boolean
	return plot.owner == player or plot.helpers[player] == true
end

-- ---------------- постройка участка ----------------
local function rect(parent: Instance, x0: number, z0: number, x1: number, z1: number, y: number, h: number, color: Color3, mat: Enum.Material, extra: any?): Part
	local cf = CFrame.new((x0 + x1) / 2, y + h / 2, (z0 + z1) / 2)
	return P(parent, Vector3.new(x1 - x0, h, z1 - z0), cf, color, mat, extra)
end

local function arrow(parent: Instance, x: number, z: number, yaw: number)
	local cf = CFrame.new(x, FLOOR + 0.02, z) * CFrame.Angles(0, yaw, 0)
	P(parent, Vector3.new(0.7, 0.05, 4), cf, WHITE, M.SmoothPlastic, { CanCollide = false })
	Parts.wedge(parent, Vector3.new(0.05, 2, 2), cf * CFrame.new(0.9, 0, -2.6) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(180), 0, 0), WHITE, M.SmoothPlastic, { CanCollide = false })
	Parts.wedge(parent, Vector3.new(0.05, 2, 2), cf * CFrame.new(-0.9, 0, -2.6) * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.Angles(math.rad(180), 0, 0), WHITE, M.SmoothPlastic, { CanCollide = false })
end

-- ---------------- здание ----------------
local H = 12.6 -- высота стен
local WALL = Color3.fromRGB(232, 226, 214)
local BRICK = Color3.fromRGB(38, 92, 140)
local STEEL = Color3.fromRGB(170, 176, 186)
local INK = Color3.fromRGB(45, 48, 56)
local LAWN = Color3.fromRGB(110, 190, 90)
local SOFT = { CanCollide = false, CanQuery = false, CastShadow = false }
local function soft(extra: any?): any
	local t = table.clone(SOFT)
	for k, v in pairs(extra or {}) do
		t[k] = v
	end
	return t
end

-- кусок стены: прямоугольник в плане, от y0 высотой h; снизу — цветной цоколь снаружи
local function wall(m: Instance, x0: number, z0: number, x1: number, z1: number, y0: number, h: number, color: Color3?, mat: Enum.Material?): Part
	return rect(m, x0, z0, x1, z1, FLOOR + y0, h, color or WALL, mat or M.SmoothPlastic, { Name = "Wall" })
end

-- окно в рамке: плоскость вдоль X (alongX) или вдоль Z
local function window(m: Instance, x: number, z: number, w: number, y: number, h: number, alongX: boolean)
	local function box(a: number, b: number, yy: number, hh: number, th: number, color: Color3, mat: Enum.Material, tr: number?)
		local sx, sz = alongX and b - a or th, alongX and th or b - a
		local cx, cz = alongX and x + (a + b) / 2 or x, alongX and z or z + (a + b) / 2
		P(m, Vector3.new(sx, hh, sz), CFrame.new(cx, FLOOR + yy + hh / 2, cz), color, mat, { Name = "Window", CastShadow = false, CanCollide = mat == M.Glass, Transparency = tr or 0 })
	end
	box(-w / 2, w / 2, y, h, 0.2, Color3.fromRGB(165, 215, 245), M.Glass, 0.5)
	box(-w / 2 - 0.3, w / 2 + 0.3, y - 0.3, 0.35, 0.9, WHITE, M.SmoothPlastic)
	box(-w / 2 - 0.3, w / 2 + 0.3, y + h, 0.3, 0.8, WHITE, M.SmoothPlastic)
	for k = 0, 2 do
		local a = -w / 2 - 0.15 + k * w / 2
		box(a, a + 0.3, y, h, 0.5, WHITE, M.SmoothPlastic)
	end
end

-- подвесная лампа мастерской
local function hangLamp(m: Instance, x: number, z: number, y: number)
	Parts.cylY(m, H - y, 0.12, CFrame.new(x, FLOOR + y + (H - y) / 2, z), INK, M.Metal, soft())
	Parts.cylY(m, 0.5, 0.7, CFrame.new(x, FLOOR + y, z), INK, M.Metal, soft())
	Parts.egg(m, Vector3.new(2.3, 1.5, 2.3), CFrame.new(x, FLOOR + y - 0.45, z), Color3.fromRGB(255, 190, 50), M.SmoothPlastic, soft())
	local bulb = Parts.cylY(m, 0.25, 1.9, CFrame.new(x, FLOOR + y - 0.75, z), Color3.fromRGB(255, 240, 200), M.Neon, soft())
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 232, 195)
	l.Range = 14
	l.Brightness = 0.4
	l.Parent = bulb
end

-- поднятые ворота: рулон, пара ламелей, направляющие. z — плоскость ворот, side: -1 фасад, 1 зад
local function rollGate(m: Instance, x: number, w: number, z: number, side: number, y: number)
	Parts.cylX(m, w, 1.5, CFrame.new(x, FLOOR + y + 0.55, z - side * 1.1), Color3.fromRGB(205, 211, 220), M.Metal, soft())
	for k = 0, 2 do
		Parts.cylX(m, w - 0.2, 0.42, CFrame.new(x, FLOOR + y - 0.15 - k * 0.38, z - side * 0.55), k == 2 and Color3.fromRGB(255, 205, 60) or Color3.fromRGB(220, 225, 232), M.Metal, soft())
	end
	for s = -1, 1, 2 do
		rect(m, x + s * w / 2 - 0.16, z - 0.5, x + s * w / 2 + 0.16, z + 0.5, FLOOR, y + 0.4, STEEL, M.Metal, soft())
	end
end

-- плоская крыша с бортиком
local function roof(m: Instance, x0: number, z0: number, x1: number, z1: number)
	rect(m, x0, z0, x1, z1, FLOOR + H, 0.7, Color3.fromRGB(226, 230, 236), M.SmoothPlastic, { Name = "BayRoof" })
end

-- Гараж со стойкой: сюда попадает хозяин, здесь платят клиенты
local function lobby(parent: Instance): BasePart
	local x0, z0, x1, z1 = table.unpack(Config.LOBBY)
	local m = Instance.new("Model")
	m.Name = "Lobby"
	m.Parent = parent
	local dx = Config.LOBBY_DOOR
	-- пол: наливной, с шахматной дорожкой у стойки
	rect(m, x0, z0, x1, z1, FLOOR - 0.02, 0.1, Color3.fromRGB(128, 138, 150), M.SmoothPlastic, { Name = "LobbyFloor" })
	for i = 0, 8 do
		for k = 0, 2 do
			if (i + k) % 2 == 0 then
				rect(m, x0 + i * 2, 49.5 + k * 2, x0 + i * 2 + 2, 51.5 + k * 2, FLOOR, 0.1, Color3.fromRGB(198, 204, 212), M.SmoothPlastic, soft())
			end
		end
	end
	-- стены: задняя, левая, фасад с большим окном и воротами (правая стена общая с боксом 1)
	wall(m, x0, z1 - 0.6, x1, z1, 0, H)
	wall(m, x0, z0, x0 + 0.6, 50.5, 0, H)
	wall(m, x0, 50.5, x0 + 0.6, 58.5, 0, 4)
	wall(m, x0, 50.5, x0 + 0.6, 58.5, 9, H - 9)
	wall(m, x0, 58.5, x0 + 0.6, z1, 0, H)
	window(m, x0 + 0.3, 54.5, 7.4, 4.2, 4.6, false)
	wall(m, x0, z0, x0 + 1.4, z0 + 0.6, 0, H)
	wall(m, x0 + 1.4, z0, dx - 4.9, z0 + 0.6, 0, 3.4)
	wall(m, x0 + 1.4, z0, dx - 4.9, z0 + 0.6, 9, H - 9)
	window(m, (x0 + 1.4 + dx - 4.9) / 2, z0 + 0.3, dx - 4.9 - x0 - 2, 3.7, 5, true)
	wall(m, dx - 4.9, z0, dx - 4, z0 + 0.6, 0, H)
	wall(m, dx + 4, z0, x1, z0 + 0.6, 0, H)
	wall(m, dx - 4, z0, dx + 4, z0 + 0.6, 9.4, H - 9.4)
	rollGate(m, dx, 8, z0 + 0.3, -1, 9.2)
	-- цоколь снаружи и панели внутри
	rect(m, x0 - 0.18, z0 - 0.18, dx - 4, z0, FLOOR, 1.5, BRICK, M.Brick, soft())
	rect(m, x0 - 0.18, z0 - 0.18, x0, z1 + 0.18, FLOOR, 1.5, BRICK, M.Brick, soft())
	rect(m, x0 - 0.18, z1, x1, z1 + 0.18, FLOOR, 1.5, BRICK, M.Brick, soft())
	for _, r in ipairs({ { x0 + 0.6, z1 - 0.72, x1 - 0.3, z1 - 0.6 }, { x0 + 0.6, 50, x0 + 0.72, z1 - 0.6 }, { x1 - 0.42, 54.4, x1 - 0.3, z1 - 0.6 }, { x1 - 0.42, z0 + 0.6, x1 - 0.3, 49.6 } }) do
		rect(m, r[1], r[2], r[3], r[4], FLOOR, 3.6, Color3.fromRGB(60, 120, 170), M.SmoothPlastic, soft())
		rect(m, r[1] - 0.03, r[2] - 0.03, r[3] + 0.03, r[4] + 0.03, FLOOR + 3.6, 0.25, Color3.fromRGB(255, 205, 60), M.SmoothPlastic, soft())
	end
	roof(m, x0, z0, x1, z1)
	-- бортик крыши
	rect(m, x0 - 0.35, z0 - 0.35, x1, z0 + 0.25, FLOOR + H - 0.5, 2, BRICK, M.SmoothPlastic, soft())
	rect(m, x0 - 0.35, z1 - 0.25, x1, z1 + 0.35, FLOOR + H - 0.5, 2, BRICK, M.SmoothPlastic, soft())
	rect(m, x0 - 0.35, z0, x0 + 0.25, z1, FLOOR + H - 0.5, 2, BRICK, M.SmoothPlastic, soft())
	rect(m, x0 - 0.4, z0 - 0.45, x1, z0 - 0.35, FLOOR + H - 0.5, 0.16, Color3.fromRGB(120, 250, 255), M.Neon, soft({ Name = "NightGlow" }))
	-- небольшая вывеска над воротами
	local board = Parts.plate(m, Vector3.new(6.6, 1.5, 0.3), CFrame.new(dx, FLOOR + 11.2, z0 - 0.3), Color3.fromRGB(20, 120, 210), M.SmoothPlastic, 0.7)
	Parts.text(board, Enum.NormalId.Front, "💧 CAR WASH", WHITE)
	-- козырёк у входа, фонари по бокам ворот
	rect(m, dx - 4.6, z0 - 4, x1, z0, FLOOR + 9.7, 0.3, Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { Name = "BayRoof", CastShadow = false })
	Parts.cylX(m, x1 - dx + 4.6, 0.4, CFrame.new((dx - 4.6 + x1) / 2, FLOOR + 9.85, z0 - 4), WHITE, nil, soft())
	Parts.rod(m, Vector3.new(dx - 4.4, FLOOR + 9.8, z0 - 3.8), Vector3.new(dx - 4.4, FLOOR + 11.8, z0), 0.14, INK, M.Metal, soft())
	Parts.rod(m, Vector3.new(x1 - 0.4, FLOOR + 9.8, z0 - 3.8), Vector3.new(x1 - 0.4, FLOOR + 11.8, z0), 0.14, INK, M.Metal, soft())
	for _, lx in ipairs({ dx - 4.45, dx + 4.4 }) do
		Parts.egg(m, Vector3.new(0.7, 1.1, 0.7), CFrame.new(lx, FLOOR + 7.4, z0 - 0.5), Color3.fromRGB(255, 240, 200), M.Neon, soft({ Name = "NightGlow" }))
		Parts.cylY(m, 0.2, 0.9, CFrame.new(lx, FLOOR + 8, z0 - 0.5), INK, M.Metal, soft())
	end
	-- ---- стойка ----
	local cz = Config.REGISTER.Z
	local wood = Color3.fromRGB(176, 122, 74)
	Parts.rbox(m, Vector3.new(11.6, 3.2, 2), CFrame.new(-40.2, FLOOR + 1.6, cz), Color3.fromRGB(40, 110, 200), M.SmoothPlastic, 0.7, { Name = "Counter" }, "vert")
	Parts.rbox(m, Vector3.new(12.2, 0.3, 2.7), CFrame.new(-40.2, FLOOR + 3.35, cz), wood, M.Wood, 0.9, { CastShadow = false }, "vert")
	for i = 0, 6 do
		rect(m, -45 + i * 1.5, cz - 1.06, -44.6 + i * 1.5, cz - 0.98, FLOOR + 0.4, 2.4, Color3.fromRGB(90, 165, 240), M.SmoothPlastic, soft())
	end
	rect(m, -45.4, cz - 1.12, -35, cz - 1, FLOOR + 0.25, 0.16, Color3.fromRGB(120, 250, 255), M.Neon, soft())
	-- касса: экран к хозяину, табло к клиенту
	local reg = Instance.new("Model")
	reg.Name = "Register"
	reg.Parent = m
	local at = CFrame.new(Config.REGISTER.X, FLOOR + 3.5, cz)
	local base = Parts.rbox(reg, Vector3.new(1.7, 0.6, 1.4), at * CFrame.new(0, 0.3, 0), INK, M.SmoothPlastic, 0.2, { Name = "RegisterBody" })
	P(reg, Vector3.new(1.5, 1.1, 0.14), at * CFrame.new(0, 1.15, 0.15) * CFrame.Angles(math.rad(16), 0, 0), INK, nil, soft())
	P(reg, Vector3.new(1.3, 0.9, 0.05), at * CFrame.new(0, 1.17, 0.24) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(70, 220, 255), M.Neon, soft())
	P(reg, Vector3.new(0.9, 0.4, 0.1), at * CFrame.new(0, 1, -0.05), Color3.fromRGB(80, 235, 130), M.Neon, soft())
	P(reg, Vector3.new(0.5, 0.2, 0.9), at * CFrame.new(-1.5, 0.14, -0.3), Color3.fromRGB(60, 64, 74), nil, soft())
	-- банка чаевых, колокольчик, цветок
	Parts.cylY(m, 0.9, 0.7, CFrame.new(-43.4, FLOOR + 3.95, cz - 0.3), Color3.fromRGB(190, 230, 255), M.Glass, soft({ Transparency = 0.45 }))
	Parts.cylY(m, 0.4, 0.6, CFrame.new(-43.4, FLOOR + 3.72, cz - 0.3), Color3.fromRGB(255, 205, 60), M.Metal, soft())
	Parts.egg(m, Vector3.new(0.7, 0.55, 0.7), CFrame.new(-37.2, FLOOR + 3.6, cz - 0.5), Color3.fromRGB(255, 205, 60), M.Metal, soft())
	-- ---- задняя стена: стеллаж с бутылками, щит с инструментом, меню ----
	local bottle = { Color3.fromRGB(255, 90, 140), Color3.fromRGB(60, 170, 255), Color3.fromRGB(255, 205, 60), Color3.fromRGB(110, 220, 130) }
	for r = 0, 2 do
		rect(m, -47, z1 - 2, -40.6, z1 - 0.7, FLOOR + 4.4 + r * 1.9, 0.18, wood, M.Wood, soft())
		for i = 0, 5 do
			Parts.cylY(m, 1, 0.62, CFrame.new(-46.4 + i * 1.05, FLOOR + 5.08 + r * 1.9, z1 - 1.35), bottle[(i + r) % 4 + 1], nil, soft())
			Parts.cylY(m, 0.3, 0.26, CFrame.new(-46.4 + i * 1.05, FLOOR + 5.7 + r * 1.9, z1 - 1.35), WHITE, nil, soft())
		end
	end
	local menu = Parts.plate(m, Vector3.new(5.6, 3.2, 0.2), CFrame.new(-36.2, FLOOR + 7.6, z1 - 0.8), Color3.fromRGB(28, 36, 52), nil, 0.3)
	Parts.text(menu, Enum.NormalId.Front, "🚗 💦 🧼 ✨", WHITE)
	for i = 0, 3 do
		Parts.cylZ(m, 0.2, 0.9, CFrame.new(-31.6, FLOOR + 5 + i * 1.3, z1 - 0.8), ({ Color3.fromRGB(230, 70, 70), Color3.fromRGB(70, 150, 240), Color3.fromRGB(255, 190, 50), Color3.fromRGB(90, 200, 120) })[i + 1], M.Metal, soft())
	end
	-- стопка шин, диванчик для ожидания, столик
	for i = 0, 2 do
		Parts.cylY(m, 0.9, 2.5, CFrame.new(-31.9, FLOOR + 0.5 + i * 0.92, 61.9), Color3.fromRGB(30, 31, 35), M.Rubber)
		Parts.cylY(m, 0.94, 1.3, CFrame.new(-31.9, FLOOR + 0.5 + i * 0.92, 61.9), Color3.fromRGB(190, 196, 206), M.Metal, soft())
	end
	Parts.rbox(m, Vector3.new(1.9, 1, 4.6), CFrame.new(x0 + 1.9, FLOOR + 1, 49.6), Color3.fromRGB(235, 95, 85), nil, 0.35)
	Parts.rbox(m, Vector3.new(0.7, 1.7, 4.6), CFrame.new(x0 + 1.05, FLOOR + 2, 49.6), Color3.fromRGB(215, 78, 72), nil, 0.3, { CastShadow = false })
	-- лампы
	for _, lx in ipairs({ -44, -40, -36 }) do
		hangLamp(m, lx, cz, 8.6)
	end
	hangLamp(m, -35, 50.5, 9.6)
	-- место оплаты
	Parts.cylY(m, 0.06, 3.4, CFrame.new(Config.PAY_SPOT.X, FLOOR + 0.12, Config.PAY_SPOT.Z), Color3.fromRGB(60, 200, 110), M.Neon, soft({ Transparency = 0.45, Name = "PaySpot" }))
	-- на крыше: вентиляция и блок кондиционера
	Parts.rbox(m, Vector3.new(4, 2, 3), CFrame.new(-43, FLOOR + H + 1.7, 59), Color3.fromRGB(205, 210, 216), M.Metal, 0.3, soft(), "vert")
	Parts.cylY(m, 0.2, 2.2, CFrame.new(-43, FLOOR + H + 2.75, 59), INK, M.Metal, soft())
	Parts.cylY(m, 1.6, 1.3, CFrame.new(-34, FLOOR + H + 1.4, 60), STEEL, M.Metal, soft())
	return base
end

-- всё содержимое модели — из координат участка в мир
local function toPlot(m: Model, plot: Plot)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = plot.cf * d.CFrame
		end
	end
end

-- Бокс k — часть здания: пол, ворота спереди и сзади, крыша, лампы, трубы
function Plots.buildBay(plot: Plot, k: number)
	local name = "Bay" .. k
	if plot.bays:FindFirstChild(name) then
		return
	end
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Bay", k)
	local x = Config.bayX(k)
	local hw = Config.BAY_W / 2
	local z0, z1 = Config.BAY_Z0, Config.BAY_Z1
	local fz, bz = Config.FRONT_Z, Config.BACK_Z
	local gate = 6.3 -- полширины ворот
	-- земля под боксом: полосы машин и бетон у ворот
	rect(m, x - hw, fz - 4.6, x + hw, fz + 4.6, FLOOR - 0.02, 0.06, LANE, M.Asphalt, { CanCollide = false })
	rect(m, x - hw, bz - 4.6, x + hw, bz + 4.6, FLOOR - 0.02, 0.06, LANE, M.Asphalt, { CanCollide = false })
	rect(m, x - hw, fz + 4.6, x + hw, z0, FLOOR - 0.02, 0.07, CONCRETE, M.Concrete, { CanCollide = false })
	rect(m, x - hw, z1, x + hw, bz - 4.6, FLOOR - 0.02, 0.07, CONCRETE, M.Concrete, { CanCollide = false })
	arrow(m, x, 36.3, math.pi)
	-- пол, разметка, места для оборудования, слив
	rect(m, x - hw, z0, x + hw, z1, FLOOR - 0.02, 0.1, BAYFLOOR, M.SmoothPlastic, { Name = "BayFloor" })
	for side = -1, 1, 2 do
		rect(m, x + side * Config.CAR_HALF_W - 0.15, z0 + 0.6, x + side * Config.CAR_HALF_W + 0.15, z1 - 0.6, FLOOR, 0.1, Color3.fromRGB(255, 210, 50), M.SmoothPlastic, soft())
		rect(m, x + side * (Config.CAR_HALF_W + 0.4) - (side > 0 and 0 or 3.7), z0 + 1.4, x + side * (Config.CAR_HALF_W + 0.4) + (side > 0 and 3.7 or 0), z1 - 1.4, FLOOR, 0.09, Color3.fromRGB(150, 205, 225), M.SmoothPlastic, { CanCollide = false, Name = "EquipZone", Transparency = 0.15 })
	end
	rect(m, x - 1.2, z0 + 8, x + 1.2, z1 - 8, FLOOR, 0.1, Color3.fromRGB(60, 64, 72), M.DiamondPlate, soft())
	for z = z0 + 8.8, z1 - 8.8, 1.2 do
		rect(m, x - 1, z - 0.12, x + 1, z + 0.12, FLOOR + 0.1, 0.05, Color3.fromRGB(25, 27, 32), M.Metal, soft())
	end
	for z = z0 + 4, z1 - 4, 4 do
		rect(m, x - hw + 0.6, z - 0.05, x + hw - 0.6, z + 0.05, FLOOR + 0.06, 0.04, Color3.fromRGB(95, 122, 146), M.SmoothPlastic, soft())
	end
	for i = 0, 3 do
		Parts.egg(m, Vector3.new(2.6 + i * 0.5, 0.03, 1.6 + (i % 2)), CFrame.new(x + (i % 2 == 0 and -2.4 or 2.2), FLOOR + 0.1, z0 + 5 + i * 4.8), Color3.fromRGB(98, 130, 158), M.SmoothPlastic, soft({ Reflectance = 0.2, Transparency = 0.35 }))
	end
	-- фасад и задняя стена: простенки, перемычка над воротами, сами ворота подняты
	for _, f in ipairs({ { z0, -1 }, { z1, 1 } }) do
		local z, side = f[1], f[2]
		local za, zb = math.min(z, z - side * 0.7), math.max(z, z - side * 0.7)
		for s = -1, 1, 2 do
			local a, b = math.min(x + s * gate, x + s * hw), math.max(x + s * gate, x + s * hw)
			wall(m, a, za, b, zb, 0, H)
			rect(m, a, z + side * 0.18 - 0.18, b, z + side * 0.18 + 0.18, FLOOR, 1.5, BRICK, M.Brick, soft())
			-- чёрно-жёлтая защита у ворот
			for i = 0, 3 do
				Parts.cylY(m, 0.7, 0.8, CFrame.new(x + s * gate, FLOOR + 0.35 + i * 0.7, z + side * 0.25), i % 2 == 0 and Color3.fromRGB(255, 205, 40) or Color3.fromRGB(35, 36, 42), nil, soft())
			end
		end
		wall(m, x - gate, za, x + gate, zb, 10.4, H - 10.4)
		rollGate(m, x, gate * 2, (za + zb) / 2, side, 10)
		rect(m, x - hw, z + side * 0.05 - 0.3, x + hw, z + side * 0.05 + 0.3, FLOOR + H - 0.5, 2, BRICK, M.SmoothPlastic, soft())
	end
	rect(m, x - hw, z0 - 0.45, x + hw, z0 - 0.35, FLOOR + H - 0.5, 0.16, Color3.fromRGB(120, 250, 255), M.Neon, soft({ Name = "NightGlow" }))
	-- номер бокса: крупная цифра вместо надписи
	local num = Parts.plate(m, Vector3.new(1.7, 1.5, 0.24), CFrame.new(x, FLOOR + 11.5, z0 - 0.2), Color3.fromRGB(20, 120, 210), M.SmoothPlastic, 0.55)
	Parts.text(num, Enum.NormalId.Front, tostring(k), WHITE)
	roof(m, x - hw, z0, x + hw, z1)
	-- общая стена с гаражом: дверь прямо к машине
	if k == 1 then
		local wx = x - hw
		local d = Config.INNER_DOOR_Z
		wall(m, wx - 0.3, z0, wx + 0.3, d - 2, 0, H)
		wall(m, wx - 0.3, d + 2, wx + 0.3, z1, 0, H)
		wall(m, wx - 0.3, d - 2, wx + 0.3, d + 2, 8, H - 8)
		for s = -1, 1, 2 do
			rect(m, wx - 0.42, d + s * 2 - 0.15, wx + 0.42, d + s * 2 + 0.15, FLOOR, 8.1, Color3.fromRGB(255, 205, 60), nil, soft())
		end
		rect(m, wx - 0.42, d - 2.15, wx + 0.42, d + 2.15, FLOOR + 8, 0.3, Color3.fromRGB(255, 205, 60), nil, soft())
		rect(m, wx - 0.5, z0 - 0.3, wx - 0.3, 46, FLOOR, 1.5, BRICK, M.Brick, soft())
		rect(m, wx - 0.35, z0, wx + 0.25, 46, FLOOR + H - 0.5, 2, BRICK, M.SmoothPlastic, soft())
		rect(m, wx + 0.3, z0 + 0.7, wx + 0.42, d - 2.2, FLOOR, 5, Color3.fromRGB(150, 205, 230), M.SmoothPlastic, soft())
		rect(m, wx + 0.3, d + 2.2, wx + 0.42, z1 - 0.7, FLOOR, 5, Color3.fromRGB(150, 205, 230), M.SmoothPlastic, soft())
	end
	-- потолок: балки, лампы дневного света, трубы с форсунками
	local pipe = Color3.fromRGB(40, 120, 220)
	for z = z0 + 5, z1 - 5, 8 do
		rect(m, x - hw + 0.4, z - 0.25, x + hw - 0.4, z + 0.25, FLOOR + H - 0.6, 0.6, STEEL, M.Metal, soft())
	end
	for side = -1, 1, 2 do
		local tube = rect(m, x + side * 3.4 - 0.35, z0 + 3, x + side * 3.4 + 0.35, z1 - 3, FLOOR + H - 0.85, 0.22, Color3.fromRGB(245, 250, 255), M.Neon, soft())
		local l = Instance.new("SurfaceLight")
		l.Face = Enum.NormalId.Bottom
		l.Range = 22
		l.Angle = 140
		l.Brightness = 0.35
		l.Color = Color3.fromRGB(238, 246, 255)
		l.Parent = tube
		Parts.cylZ(m, z1 - z0 - 3, 0.35, CFrame.new(x + side * 6.6, FLOOR + 11, (z0 + z1) / 2), pipe, M.Metal, soft())
		for z = z0 + 5, z1 - 5, 8 do
			Parts.cylY(m, 0.5, 0.28, CFrame.new(x + side * 6.6, FLOOR + 10.6, z), STEEL, M.Metal, soft())
		end
	end
	Parts.cylX(m, 5, 0.22, CFrame.new(x - 2.5, FLOOR + 10.8, z1 - 6), Color3.fromRGB(255, 200, 40), M.Metal, soft())
	Parts.cylY(m, 3, 0.16, CFrame.new(x - 5, FLOOR + 9.4, z1 - 6), Color3.fromRGB(25, 26, 30), M.Rubber, soft())
	-- на простенках: огнетушитель, пульт; фонарь над воротами
	for side = -1, 1, 2 do
		local px = x + side * (hw - 1.3)
		Parts.cylY(m, 1.5, 0.55, CFrame.new(px, FLOOR + 4.2, z0 + 1), Color3.fromRGB(215, 40, 45), nil, soft())
		Parts.cylY(m, 0.3, 0.2, CFrame.new(px, FLOOR + 5.1, z0 + 1), Color3.fromRGB(30, 32, 38), nil, soft())
		Parts.egg(m, Vector3.new(0.7, 1, 0.7), CFrame.new(px, FLOOR + 8.2, z0 - 0.5), Color3.fromRGB(255, 240, 200), M.Neon, soft({ Name = "NightGlow" }))
	end
	-- окно на крыше
	P(m, Vector3.new(5, 0.5, 9), CFrame.new(x, FLOOR + H + 0.85, (z0 + z1) / 2), WHITE, nil, soft())
	P(m, Vector3.new(4.4, 0.55, 8.4), CFrame.new(x, FLOOR + H + 0.88, (z0 + z1) / 2), Color3.fromRGB(150, 205, 240), M.Glass, soft())
	toPlot(m, plot)
	m.Parent = plot.bays
	-- дикая земля на месте бокса исчезает
	local wild = plot.folder:FindFirstChild("Wild")
	local w = wild and wild:FindFirstChild(tostring(k))
	if w then
		w:Destroy()
	end
	Plots.buildEnd(plot, k)
end

-- Правая стена здания и граница твоей земли: переезжает, когда построен новый бокс
function Plots.buildEnd(plot: Plot, n: number)
	local old = plot.bays:FindFirstChild("End")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "End"
	local x = Config.rightX(n)
	local z0, z1 = Config.BAY_Z0, Config.BAY_Z1
	wall(m, x - 0.6, z0, x, z1, 0, 4.4)
	wall(m, x - 0.6, z0, x, z1, 9.2, H - 9.2)
	for _, r in ipairs({ { z0, z0 + 3 }, { z0 + 11.5, z0 + 14.5 }, { z1 - 3, z1 } }) do
		wall(m, x - 0.6, r[1], x, r[2], 4.4, 4.8)
	end
	window(m, x - 0.3, z0 + 7.25, 8.2, 4.7, 4.3, false)
	window(m, x - 0.3, z1 - 7.25, 8.2, 4.7, 4.3, false)
	rect(m, x, z0 - 0.2, x + 0.18, z1 + 0.2, FLOOR, 1.5, BRICK, M.Brick, soft())
	rect(m, x - 0.25, z0 - 0.35, x + 0.35, z1 + 0.35, FLOOR + H - 0.5, 2, BRICK, M.SmoothPlastic, soft())
	rect(m, x - 0.72, z0 + 0.7, x - 0.6, z1 - 0.7, FLOOR, 4.2, Color3.fromRGB(150, 205, 230), M.SmoothPlastic, soft())
	-- низкая живая изгородь по границе
	local hedge = { Color3.fromRGB(62, 150, 74), Color3.fromRGB(74, 166, 84) }
	if x < Config.PLOT_W / 2 - 3 then
		for i, r in ipairs({ { 1, 8 }, { 9, 16 }, { 17, 24 }, { 79, 83 } }) do
			Parts.rbox(m, Vector3.new(1.4, 1.9, r[2] - r[1]), CFrame.new(x + 0.9, FLOOR + 0.95, (r[1] + r[2]) / 2), hedge[i % 2 + 1], M.Grass, 0.5, nil)
		end
	end
	-- продаётся соседняя земля: знак с ценой и плюсом
	if n < Config.BAYS then
		local sx = x + 5
		for s = -1, 1, 2 do
			Parts.rod(m, Vector3.new(sx + s * 1.5, FLOOR, 21), Vector3.new(sx + s * 1.5, FLOOR + 4.4, 21), 0.24, Color3.fromRGB(176, 122, 74), M.Wood)
		end
		Parts.plate(m, Vector3.new(4.5, 2.7, 0.2), CFrame.new(sx, FLOOR + 3.9, 21), WHITE, nil, 0.45)
		local face = Parts.plate(m, Vector3.new(4.2, 2.4, 0.3), CFrame.new(sx, FLOOR + 3.9, 21), Color3.fromRGB(50, 190, 105), nil, 0.38)
		face.Name = "BuyBay"
		Parts.text(face, Enum.NormalId.Front, ("🏗️ +1\n$%d"):format(Config.BAY_PRICES[n + 1]), WHITE)
		Parts.text(face, Enum.NormalId.Back, ("🏗️ +1\n$%d"):format(Config.BAY_PRICES[n + 1]), WHITE)
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "BuyBay"
		pr.ActionText = ("🏗️ +1 🚗  $%d"):format(Config.BAY_PRICES[n + 1])
		pr.ObjectText = ""
		pr.HoldDuration = 0.8
		pr.MaxActivationDistance = 10
		pr.RequiresLineOfSight = false
		pr.Enabled = plot.owner ~= nil
		pr.Parent = face
		pr.Triggered:Connect(function(player)
			if Plots.onBuyBay and player == plot.owner then
				Plots.onBuyBay(player, n + 1)
			end
		end)
	end
	toPlot(m, plot)
	m.Parent = plot.bays
end

-- Ещё не купленная земля справа: трава, кусты, деревца, камни
local function buildWild(plot: Plot)
	local f = plot.folder:FindFirstChild("Wild") :: Folder?
	if f then
		f:ClearAllChildren()
	else
		f = Instance.new("Folder")
		f.Name = "Wild"
		f.Parent = plot.folder
	end
	local rng = Random.new(plot.index * 31)
	local greens = { Color3.fromRGB(70, 160, 80), Color3.fromRGB(92, 186, 96), Color3.fromRGB(58, 142, 70) }
	for k = 2, Config.BAYS do
		local m = Instance.new("Model")
		m.Name = tostring(k)
		local x = Config.bayX(k)
		for i = 0, 6 do
			local px, pz = x + rng:NextNumber(-6.5, 6.5), 28 + i * 7.6 + rng:NextNumber(-2, 2)
			local kind = (i + k) % 4
			if kind == 0 then
				-- деревце
				local h = rng:NextNumber(4, 6)
				Parts.cylY(m, h, 0.8, CFrame.new(px, FLOOR + h / 2, pz), Color3.fromRGB(118, 84, 56), M.Wood)
				for j = 0, 2 do
					Parts.egg(m, Vector3.new(5 - j, 3.6 - j * 0.5, 5 - j), CFrame.new(px + (j - 1) * 0.8, FLOOR + h + j * 1.5, pz + (j % 2) * 0.8), greens[j + 1], M.Grass, { CanCollide = false })
				end
			elseif kind == 3 then
				Parts.egg(m, Vector3.new(3, 1.8, 2.4), CFrame.new(px, FLOOR + 0.4, pz), Color3.fromRGB(160, 162, 166), M.Slate)
			else
				for j = 0, 1 do
					Parts.egg(m, Vector3.new(3.2 - j, 2.2, 2.8), CFrame.new(px + j * 1.8, FLOOR + 0.7, pz + j), greens[(i + j) % 3 + 1], M.Grass, { CanCollide = false })
				end
				Parts.ball(m, 0.5, CFrame.new(px, FLOOR + 1.9, pz - 0.6), i % 2 == 0 and Color3.fromRGB(255, 110, 160) or Color3.fromRGB(255, 215, 70), nil, soft())
			end
		end
		toPlot(m, plot)
		m.Parent = f
	end
end

-- Общая часть участка: земля, въезд и выезд, дворик, гараж со стойкой, доставка
local function buildBase(plot: Plot)
	local m = Instance.new("Model")
	m.Name = "Base"
	local hw, d = Config.PLOT_W / 2, Config.PLOT_D
	local L = Config.LOBBY
	rect(m, -hw - 4, 0, hw + 4, d + 4, 0, FLOOR, LAWN, M.Grass, { Name = "Ground" })
	local function lane(x0, z0, x1, z1)
		rect(m, x0, z0, x1, z1, FLOOR - 0.02, 0.06, LANE, M.Asphalt, { CanCollide = false })
	end
	local en, ex, fz, bz = Config.ENTRY_X, Config.EXIT_X, Config.FRONT_Z, Config.BACK_Z
	lane(en - 5.5, -0.2, en + 5.5, bz + 4.6)
	lane(ex - 5.5, -0.2, ex + 5.5, bz + 4.6)
	lane(ex + 5.5, bz - 4.6, en - 5.5, bz + 4.6)
	lane(en + 5.5, bz - 4.6, L[3], bz + 4.6)
	lane(en + 5.5, fz - 4.6, L[3], fz + 4.6)
	for _, x in ipairs({ en, ex }) do
		rect(m, x - 5.5, -Config.SIDEWALK - 0.1, x + 5.5, 0, 0, 0.58, LANE, M.Asphalt)
		for side = -1, 1, 2 do
			rect(m, x + side * 5.5 - 0.12, 2, x + side * 5.5 + 0.12, 25, FLOOR, 0.1, Color3.fromRGB(255, 210, 50), nil, soft())
		end
	end
	-- клумба между въездом и выездом
	Parts.rbox(m, Vector3.new(2.6, 0.7, 56), CFrame.new((en + ex) / 2, FLOOR + 0.35, 38), CONCRETE, M.Concrete, 1, nil, "vert")
	for k = 0, 13 do
		Parts.egg(m, Vector3.new(2, 1.5, 3), CFrame.new((en + ex) / 2, FLOOR + 1, 12.5 + k * 3.9), k % 2 == 0 and Color3.fromRGB(62, 150, 74) or Color3.fromRGB(80, 172, 90), M.Grass, soft())
		Parts.ball(m, 0.5, CFrame.new((en + ex) / 2 + (k % 2) * 0.8 - 0.4, FLOOR + 1.75, 13.5 + k * 3.9), ({ Color3.fromRGB(255, 110, 160), Color3.fromRGB(255, 215, 70), WHITE })[k % 3 + 1], nil, soft())
	end
	for _, z in ipairs({ 6, 50 }) do
		arrow(m, en, z, math.pi)
	end
	arrow(m, -42, fz, -math.pi / 2)
	arrow(m, -42, bz, math.pi / 2)
	for _, z in ipairs({ 60, 30, 8 }) do
		arrow(m, ex, z, 0)
	end
	-- знаки: зелёная стрелка — въезд, красный «кирпич» — выезд
	local sx = en + 9
	for _, s in ipairs({ { sx + 3.4, Color3.fromRGB(40, 180, 95), "⬅" }, { ex + 6.4, Color3.fromRGB(215, 55, 50), "⛔" } }) do
		local px = s[1] :: number
		Parts.rod(m, Vector3.new(px, FLOOR, 1.2), Vector3.new(px, FLOOR + 3, 1.2), 0.18, Color3.fromRGB(90, 96, 108), M.Metal)
		Parts.cylZ(m, 0.14, 1.7, CFrame.new(px, FLOOR + 3.6, 1.1), WHITE, nil, soft())
		local face = Parts.cylZ(m, 0.2, 1.5, CFrame.new(px, FLOOR + 3.6, 1.1), s[2] :: Color3, nil, soft())
		local t = P(m, Vector3.new(1.3, 1.3, 0.22), face.CFrame * CFrame.Angles(0, math.rad(-90), 0), WHITE, nil, soft({ Transparency = 1 }))
		Parts.text(t, Enum.NormalId.Front, s[3] :: string, WHITE)
	end
	-- дворик: дорожка от тротуара ко входу, «зебра» через полосу, крыльцо
	local dx = Config.LOBBY_DOOR
	rect(m, dx - 3.4, 0, dx + 3.4, fz - 4.6, FLOOR - 0.02, 0.08, Color3.fromRGB(222, 214, 198), M.Slate, { CanCollide = false })
	for i = 0, 4 do
		rect(m, dx - 3 + i * 1.35, fz - 4.2, dx - 2.3 + i * 1.35, fz + 4.2, FLOOR, 0.06, WHITE, nil, soft())
	end
	rect(m, en + 5.5, fz + 4.6, L[3], L[2], FLOOR - 0.02, 0.08, Color3.fromRGB(214, 210, 202), M.Concrete, { CanCollide = false })
	rect(m, en + 5.5, L[2], L[1], bz - 4.6, FLOOR - 0.02, 0.03, LAWN, M.Grass, { CanCollide = false })
	rect(m, L[1], L[4], L[3], bz - 4.6, FLOOR - 0.02, 0.07, CONCRETE, M.Concrete, { CanCollide = false })
	-- площадка доставки у входа: жёлтая рамка, большая картинка коробки
	local dv = Config.DELIVERY
	rect(m, dv.X - 4.4, dv.Z - 4.4, dv.X + 4.4, dv.Z + 4.4, FLOOR, 0.09, Color3.fromRGB(255, 205, 60), nil, { CanCollide = false })
	rect(m, dv.X - 4, dv.Z - 4, dv.X + 4, dv.Z + 4, FLOOR, 0.11, Color3.fromRGB(70, 73, 80), M.Asphalt, { CanCollide = false })
	local pic = P(m, Vector3.new(5, 0.05, 5), CFrame.new(dv.X, FLOOR + 0.12, dv.Z), WHITE, nil, soft({ Transparency = 1 }))
	Parts.text(pic, Enum.NormalId.Top, "📦", WHITE)
	for _, c in ipairs({ { -4.9, -4.9 }, { 4.9, -4.9 } }) do
		local cf = CFrame.new(dv.X + c[1], FLOOR, dv.Z + c[2])
		Parts.rbox(m, Vector3.new(1, 0.12, 1), cf * CFrame.new(0, 0.06, 0), Color3.fromRGB(235, 100, 30), nil, 0.2, soft(), "vert")
		for i = 0, 5 do
			Parts.cylY(m, 0.26, 0.74 - i * 0.11, cf * CFrame.new(0, 0.24 + i * 0.25, 0), i % 3 == 2 and WHITE or Color3.fromRGB(245, 115, 35), nil, soft())
		end
	end
	-- табличка хозяина: небольшая, сбоку от въезда
	local metal = Color3.fromRGB(90, 96, 108)
	for _, o in ipairs({ -1.75, 1.75 }) do
		Parts.rod(m, Vector3.new(sx + o, FLOOR, 1.2), Vector3.new(sx + o, FLOOR + 3.4, 1.2), 0.2, metal, M.Metal)
		Parts.ball(m, 0.34, CFrame.new(sx + o, FLOOR + 3.5, 1.2), Color3.fromRGB(255, 205, 60), M.SmoothPlastic)
	end
	Parts.plate(m, Vector3.new(4.5, 1.9, 0.16), CFrame.new(sx, FLOOR + 2.45, 1.2), WHITE, M.SmoothPlastic, 0.4)
	local board = Parts.plate(m, Vector3.new(4.2, 1.6, 0.24), CFrame.new(sx, FLOOR + 2.45, 1.2), Color3.fromRGB(20, 120, 210), M.SmoothPlastic, 0.32)
	board.Name = "OwnerBoard"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 70
	gui.Parent = board
	local back = gui:Clone()
	back.Face = Enum.NormalId.Back
	local function labels(g: SurfaceGui): (TextLabel, TextLabel)
		local a = Instance.new("TextLabel")
		a.BackgroundTransparency = 1
		a.Size = UDim2.fromScale(1, 0.62)
		a.TextScaled = true
		a.Font = Enum.Font.FredokaOne
		a.TextColor3 = WHITE
		a.Text = Lang.t("Свободный участок")
		a.Parent = g
		local b = a:Clone()
		b.Position = UDim2.fromScale(0, 0.6)
		b.Size = UDim2.fromScale(1, 0.38)
		b.TextColor3 = Color3.fromRGB(255, 215, 80)
		b.Text = ""
		b.Parent = g
		return a, b
	end
	local s1, st1 = labels(gui)
	back.Parent = board
	local s2, st2 = labels(back)
	plot.sign, plot.stars = s1, st1
	plot.sign:GetPropertyChangedSignal("Text"):Connect(function()
		s2.Text = s1.Text
	end)
	plot.stars:GetPropertyChangedSignal("Text"):Connect(function()
		st2.Text = st1.Text
	end)
	-- гараж и касса
	plot.register = lobby(m)
	local payPrompt = Instance.new("ProximityPrompt")
	payPrompt.Name = "Pay"
	payPrompt.ActionText = Lang.t("Принять оплату")
	payPrompt.ObjectText = Lang.t("Касса")
	payPrompt.HoldDuration = 0.35
	payPrompt.MaxActivationDistance = 12
	payPrompt.RequiresLineOfSight = false
	payPrompt.Enabled = false
	payPrompt.Parent = plot.register
	plot.payPrompt = payPrompt
	-- ---- зелень и забор вокруг ----
	local hedge = { Color3.fromRGB(62, 150, 74), Color3.fromRGB(74, 166, 84) }
	for side = -1, 1, 2 do
		for k = 0, 4 do
			local z = 6 + k * 16
			Parts.rbox(m, Vector3.new(1.8, 2.2, 12), CFrame.new(side * (hw + 2), FLOOR + 1.1, z + 6), hedge[k % 2 + 1], M.Grass, 0.6)
			Parts.ball(m, 2.6, CFrame.new(side * (hw + 2), FLOOR + 1.4, z + 14), hedge[(k + 1) % 2 + 1], M.Grass, { CanCollide = false })
		end
	end
	for k = 0, 10 do
		rect(m, -hw + k * 16 - 0.25, d + 1.75, -hw + k * 16 + 0.25, d + 2.25, FLOOR, 4, WHITE, M.SmoothPlastic)
		Parts.ball(m, 0.7, CFrame.new(-hw + k * 16, FLOOR + 4.3, d + 2), Color3.fromRGB(255, 240, 190), M.Neon, { Name = "NightGlow", CanCollide = false })
	end
	for _, y in ipairs({ 1.2, 2.7 }) do
		rect(m, -hw, d + 1.9, hw, d + 2.1, FLOOR + y, 0.35, TEAL, M.SmoothPlastic)
	end
	local palm = ItemModels.build("palm")
	palm:PivotTo(CFrame.new(-50, FLOOR, 60))
	palm.Parent = m
	-- вдоль тротуара: кадки с цветами
	for k = 0, 2 do
		local x = -27 + k * 5.4
		Parts.rbox(m, Vector3.new(3.6, 0.9, 1), CFrame.new(x, FLOOR + 0.45, 0.6), Color3.fromRGB(226, 228, 232), M.Concrete, 0.3, nil, "vert")
		for i = 0, 4 do
			Parts.egg(m, Vector3.new(0.85, 0.7, 0.75), CFrame.new(x - 1.3 + i * 0.65, FLOOR + 1.1, 0.6), i % 2 == 0 and Color3.fromRGB(70, 165, 80) or Color3.fromRGB(88, 185, 96), M.Grass, soft())
			Parts.ball(m, 0.32, CFrame.new(x - 1.3 + i * 0.65, FLOOR + 1.5, 0.4 + (i % 2) * 0.4), ({ Color3.fromRGB(255, 100, 150), Color3.fromRGB(255, 215, 70), WHITE })[(i + k) % 3 + 1], nil, soft())
		end
	end
	-- цветы на газоне перед входом
	local rng = Random.new(plot.index * 17)
	for _ = 1, 16 do
		local fx, fzz = rng:NextNumber(-50, -14), rng:NextNumber(3, 23)
		if math.abs(fx - dx) > 4.5 then
			Parts.ball(m, 0.4, CFrame.new(fx, FLOOR + 0.3, fzz), ({ Color3.fromRGB(255, 120, 165), Color3.fromRGB(255, 220, 90), WHITE })[rng:NextInteger(1, 3)], nil, soft())
			Parts.egg(m, Vector3.new(0.9, 0.3, 0.9), CFrame.new(fx, FLOOR + 0.1, fzz), hedge[2], M.Grass, soft())
		end
	end
	m.WorldPivot = CFrame.new()
	m:PivotTo(plot.cf)
	m.Parent = plot.folder
	plot.base = m
end

function Plots.setSign(plot: Plot, name: string?, stars: number?)
	if name then
		plot.sign.Text = name
	else
		plot.sign.Text = Lang.t("Свободный участок")
	end
	if stars then
		local full = math.floor(stars + 0.25)
		plot.stars.Text = string.rep("★", full) .. string.rep("☆", 5 - full) .. string.format("  %.1f", stars)
	else
		plot.stars.Text = ""
	end
end

-- ---------------- расстановка предметов ----------------
-- правила общие с клиентом (режим строительства) — модуль Placement
Plots.footprint = Placement.footprint

-- В каком боксе стоит точка (0 — не в боксе)
function Plots.bayAt(plot: Plot, x: number, z: number): number
	return Placement.bayAt(plot.bayCount, x, z)
end

-- Можно ли поставить предмет. Возвращает ok и причину.
function Plots.canPlace(plot: Plot, id: string, x: number, z: number, rot: number, ignore: Model?): (boolean, string?)
	return Placement.canPlace(plot.bayCount, plot.items, id, x, z, rot, ignore)
end

-- Ближайшее свободное место: оборудование сначала ищет место в боксе рядом, потом где угодно рядом.
function Plots.nearestPlace(plot: Plot, id: string, x: number, z: number, rot: number): (number?, number?, string?)
	return Placement.nearest(plot.bayCount, plot.items, id, x, z, rot, nil)
end

-- Поставить модель предмета на участок
function Plots.spawnItem(plot: Plot, id: string, x: number, z: number, rot: number): Model
	local m = ItemModels.build(id)
	m:SetAttribute("Id", id)
	m:SetAttribute("X", x)
	m:SetAttribute("Z", z)
	m:SetAttribute("R", rot)
	m:SetAttribute("Bay", Plots.bayAt(plot, x, z))
	m:PivotTo(Plots.cfAt(plot, x, z, rot))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Props"
		end
	end
	m.Parent = plot.items
	return m
end

-- Набор оборудования бокса: { water = true, foam = true, ... }
function Plots.bayEquip(plot: Plot, k: number): { [string]: boolean }
	local set = {}
	for _, it in ipairs(plot.items:GetChildren()) do
		if it:GetAttribute("Bay") == k then
			set[it:GetAttribute("Id")] = true
		end
	end
	return set
end

function Plots.bayReady(plot: Plot, k: number): boolean
	if k > plot.bayCount then
		return false
	end
	if plot.folder:GetAttribute("Auto" .. k) then
		return true
	end
	local e = Plots.bayEquip(plot, k)
	return e.water == true and e.foam == true and e.rags == true
end

-- ---------------- хозяин ----------------
function Plots.clear(plot: Plot)
	for _, f in ipairs({ plot.bays, plot.items, plot.boxes, plot.cars, plot.npcs, plot.litter, plot.walls }) do
		f:ClearAllChildren()
	end
	plot.bayCount = 0
	plot.owner = nil
	table.clear(plot.helpers)
	plot.payPrompt.Enabled = false
	plot.folder:SetAttribute("Owner", nil)
	for name in pairs(plot.folder:GetAttributes()) do
		if string.sub(name, 1, 1) == "H" or string.sub(name, 1, 4) == "Auto" then
			plot.folder:SetAttribute(name, nil)
		end
	end
	Plots.setSign(plot, nil, nil)
	buildWild(plot)
	Plots.buildBay(plot, 1) -- свободный участок: маленькое здание с одним боксом
end

function Plots.release(player: Player)
	local plot = Plots.byOwner[player]
	if plot then
		Plots.byOwner[player] = nil
		Plots.clear(plot)
	end
	for _, p in ipairs(Plots.list) do
		p.helpers[player] = nil
	end
	player:SetAttribute("Plot", nil)
end

function Plots.claimFor(player: Player, plot: Plot): boolean
	if plot.owner or Plots.byOwner[player] then
		return false
	end
	plot.owner = player
	Plots.byOwner[player] = plot
	plot.folder:SetAttribute("Owner", player.UserId)
	player:SetAttribute("Plot", plot.index)
	Plots.setSign(plot, (Lang.t("Мойка %s", player)):format(player.DisplayName), 3)
	Plots.buildEnd(plot, 1)
	if Plots.onClaim then
		Plots.onClaim(player, plot)
	end
	return true
end

function Plots.home(player: Player)
	local plot = Plots.byOwner[player]
	local character = player.Character
	if plot and character then
		character:PivotTo(Plots.cfAt(plot, Config.SPAWN.X, Config.SPAWN.Z, 2, FLOOR + 3))
	end
end

function Plots.start()
	local root = Instance.new("Folder")
	root.Name = "Plots"
	root.Parent = workspace
	for i = 1, Config.PLOTS do
		local folder = Instance.new("Folder")
		folder.Name = "Plot" .. i
		folder:SetAttribute("Index", i)
		folder.Parent = root
		local function sub(n: string): Folder
			local f = Instance.new("Folder")
			f.Name = n
			f.Parent = folder
			return f
		end
		local plot: Plot = {
			index = i,
			cf = Config.plotCF(i),
			owner = nil,
			folder = folder,
			base = nil :: any,
			bays = sub("Bays"),
			items = sub("Items"),
			boxes = sub("Boxes"),
			cars = sub("Cars"),
			npcs = sub("Npcs"),
			litter = sub("Litter"),
			walls = sub("Walls"),
			bayCount = 0,
			sign = nil :: any,
			stars = nil :: any,
			register = nil :: any,
			payPrompt = nil :: any,
			helpers = {},
		}
		buildBase(plot)
		buildWild(plot)
		Plots.buildBay(plot, 1)
		table.insert(Plots.list, plot)
	end
end

return Plots
