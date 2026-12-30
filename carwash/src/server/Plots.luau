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

-- Офис с кассой (окно кассы смотрит в -X, к месту оплаты)
local function office(parent: Instance): (BasePart, BasePart)
	local x0, z0, x1, z1 = table.unpack(Config.OFFICE)
	local h = 11
	local m = Instance.new("Model")
	m.Name = "Office"
	m.Parent = parent
	rect(m, x0, z0, x1, z1, FLOOR, 0.3, Color3.fromRGB(230, 232, 236), M.Marble)
	-- стены: задняя, правая, передняя (к дороге) — с окнами, левая (касса) — с окном выдачи
	rect(m, x0, z1 - 0.6, x1, z1, FLOOR, h, WHITE, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x1 - 0.6, z0, x1, z1, FLOOR, h, WHITE, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, z0, x1, z0 + 0.6, FLOOR, 3, TEAL, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, z0, x1, z0 + 0.6, FLOOR + 3, 6, Color3.fromRGB(170, 220, 255), M.Glass, { Transparency = 0.45, Name = "Window" })
	rect(m, x0, z0, x1, z0 + 0.6, FLOOR + 9, 2, WHITE, M.SmoothPlastic, { Name = "Wall" })
	-- левая стена с дверью и окном кассы
	rect(m, x0, z0, x0 + 0.6, 9, FLOOR, h, WHITE, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, 9, x0 + 0.6, 17, FLOOR, 3.4, TEAL, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, 9, x0 + 0.6, 17, FLOOR + 8, 3, WHITE, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, 17, x0 + 0.6, 18, FLOOR, h, WHITE, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, 21.4, x0 + 0.6, z1, FLOOR, h, WHITE, M.SmoothPlastic, { Name = "Wall" })
	rect(m, x0, 18, x0 + 0.6, 21.4, FLOOR + 8, 3, WHITE, M.SmoothPlastic, { Name = "Wall" }) -- над дверью
	-- стойка кассы и козырёк
	rect(m, x0 - 1.6, 9.2, x0 + 2.4, 16.8, FLOOR, 3.4, Color3.fromRGB(40, 110, 200), M.SmoothPlastic, { Name = "Counter" })
	rect(m, x0 - 1.8, 9, x0 + 2.6, 17, FLOOR + 3.4, 0.25, WHITE, M.Marble)
	Parts.wedge(m, Vector3.new(8.4, 1.2, 3.2), CFrame.new(x0 - 1.4, FLOOR + 11.6, 13) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(255, 205, 60), M.SmoothPlastic)
	-- касса
	local reg = Instance.new("Model")
	reg.Name = "Register"
	reg.Parent = m
	local regBase = P(reg, Vector3.new(1.6, 0.9, 1.4), CFrame.new(x0 + 0.2, FLOOR + 4.1, 13), Color3.fromRGB(45, 48, 56), M.SmoothPlastic, { Name = "RegisterBody" })
	P(reg, Vector3.new(0.15, 0.9, 1.2), CFrame.new(x0 - 0.3, FLOOR + 4.9, 13) * CFrame.Angles(0, 0, math.rad(-20)), Color3.fromRGB(60, 220, 255), M.Neon)
	P(reg, Vector3.new(1, 0.15, 1), CFrame.new(x0 + 0.5, FLOOR + 4.6, 13), Color3.fromRGB(200, 200, 205), M.Metal)
	-- крыша и вывеска
	rect(m, x0 - 0.5, z0 - 0.5, x1 + 0.5, z1 + 0.5, FLOOR + h, 0.8, Color3.fromRGB(240, 240, 245), M.Concrete)
	local sign = Parts.plate(m, Vector3.new(8, 1.5, 0.3), CFrame.new((x0 + x1) / 2, FLOOR + h - 0.95, z0 - 0.25), Color3.fromRGB(20, 120, 210), M.SmoothPlastic, 0.7)
	-- круглые колонны на углах прячут острые углы стен и крыши
	for _, cx in ipairs({ x0, x1 }) do
		for _, cz in ipairs({ z0, z1 }) do
			Parts.cylY(m, h + 1.6, 1.7, CFrame.new(cx, FLOOR + (h + 1.6) / 2, cz), WHITE, M.SmoothPlastic, { CanCollide = false })
			Parts.cylY(m, 0.6, 1.95, CFrame.new(cx, FLOOR + h + 1.3, cz), TEAL, M.SmoothPlastic, { CanCollide = false })
			Parts.ball(m, 1.5, CFrame.new(cx, FLOOR + h + 1.7, cz), TEAL, M.SmoothPlastic, { CanCollide = false })
		end
	end
	Parts.text(sign, Enum.NormalId.Front, "💧 CAR WASH", WHITE)
	-- внутри: стол и стеллаж
	rect(m, x1 - 6, z1 - 4, x1 - 1, z1 - 1.2, FLOOR, 2.6, Color3.fromRGB(150, 100, 60), M.WoodPlanks)
	rect(m, x1 - 3, z0 + 1, x1 - 0.8, z0 + 7, FLOOR, 6, Color3.fromRGB(170, 175, 185), M.Metal)
	local light = Instance.new("PointLight")
	light.Range = 20
	light.Brightness = 1.2
	light.Color = Color3.fromRGB(255, 240, 210)
	light.Parent = P(m, Vector3.new(4, 0.2, 4), CFrame.new((x0 + x1) / 2, FLOOR + h - 0.2, (z0 + z1) / 2), Color3.fromRGB(255, 250, 235), M.Neon)
	-- ---- отделка офиса ----
	local soft = { CanCollide = false, CanQuery = false, CastShadow = false }
	local dark = Color3.fromRGB(45, 48, 56)
	-- рама окна и полоса по фасаду
	for i = 0, 4 do
		local wx = x0 + 0.2 + i * (x1 - x0 - 0.4) / 4
		rect(m, wx - 0.2, z0 - 0.15, wx + 0.2, z0 + 0.7, FLOOR + 3, 6, WHITE, M.SmoothPlastic, table.clone(soft))
	end
	rect(m, x0 - 0.3, z0 - 0.35, x1 + 0.3, z0 + 0.7, FLOOR + 2.9, 0.3, WHITE, M.Marble, table.clone(soft))
	rect(m, x0 - 0.1, z0 - 0.1, x1 + 0.1, z0, FLOOR, 0.7, dark, M.Slate, table.clone(soft))
	-- табличка «Открыто»
	local open = P(m, Vector3.new(3.6, 1.2, 0.12), CFrame.new(x1 - 3.4, FLOOR + 7.8, z0 - 0.2), Color3.fromRGB(20, 24, 40), M.SmoothPlastic, table.clone(soft))
	Parts.text(open, Enum.NormalId.Front, "OPEN", Color3.fromRGB(110, 255, 150))
	-- рабочее место: монитор, клавиатура, кресло
	P(m, Vector3.new(2, 1.3, 0.12), CFrame.new(x1 - 3.5, FLOOR + 3.8, z1 - 1.8), dark, M.SmoothPlastic, table.clone(soft))
	P(m, Vector3.new(1.85, 1.1, 0.05), CFrame.new(x1 - 3.5, FLOOR + 3.8, z1 - 1.9), Color3.fromRGB(70, 200, 255), M.Neon, table.clone(soft))
	P(m, Vector3.new(0.25, 0.6, 0.25), CFrame.new(x1 - 3.5, FLOOR + 2.9, z1 - 1.8), dark, M.Metal, table.clone(soft))
	P(m, Vector3.new(1.5, 0.08, 0.5), CFrame.new(x1 - 3.5, FLOOR + 2.65, z1 - 3), WHITE, M.SmoothPlastic, table.clone(soft))
	P(m, Vector3.new(1.7, 0.3, 1.7), CFrame.new(x1 - 3.5, FLOOR + 1.7, z1 - 5.4), TEAL, M.Fabric, table.clone(soft))
	P(m, Vector3.new(1.7, 2, 0.3), CFrame.new(x1 - 3.5, FLOOR + 2.9, z1 - 6.2), TEAL, M.Fabric, table.clone(soft))
	Parts.cylY(m, 1.5, 0.3, CFrame.new(x1 - 3.5, FLOOR + 0.9, z1 - 5.4), dark, M.Metal, table.clone(soft))
	-- бутылки с шампунем на стеллаже
	local bottle = { Color3.fromRGB(255, 90, 140), Color3.fromRGB(60, 170, 255), Color3.fromRGB(255, 205, 60), Color3.fromRGB(110, 220, 130) }
	for r = 0, 1 do
		rect(m, x1 - 4.1, z0 + 1.2, x1 - 3, z0 + 6.8, FLOOR + 2 + r * 2, 0.15, WHITE, M.SmoothPlastic, table.clone(soft))
		for i = 0, 4 do
			Parts.cylY(m, 0.9, 0.5, CFrame.new(x1 - 3.5, FLOOR + 2.6 + r * 2, z0 + 1.8 + i * 1.1), bottle[(i + r) % 4 + 1], M.SmoothPlastic, table.clone(soft))
			Parts.cylY(m, 0.25, 0.22, CFrame.new(x1 - 3.5, FLOOR + 3.15 + r * 2, z0 + 1.8 + i * 1.1), WHITE, M.SmoothPlastic, table.clone(soft))
		end
	end
	-- часы и плакат на задней стене
	Parts.cylZ(m, 0.12, 2, CFrame.new(x0 + 5, FLOOR + 8, z1 - 0.68), WHITE, M.SmoothPlastic, table.clone(soft))
	P(m, Vector3.new(0.12, 0.75, 0.05), CFrame.new(x0 + 5, FLOOR + 8.3, z1 - 0.78), dark, M.SmoothPlastic, table.clone(soft))
	P(m, Vector3.new(0.55, 0.12, 0.05), CFrame.new(x0 + 5.25, FLOOR + 8, z1 - 0.78), dark, M.SmoothPlastic, table.clone(soft))
	local poster = P(m, Vector3.new(4.6, 3.4, 0.1), CFrame.new(x0 + 11, FLOOR + 6.6, z1 - 0.7), Color3.fromRGB(30, 190, 200), M.SmoothPlastic, table.clone(soft))
	Parts.text(poster, Enum.NormalId.Front, "🚗✨", WHITE)
	-- коврик у двери, баночка для чаевых на стойке
	rect(m, x0 - 3, 18, x0, 21.4, FLOOR, 0.12, Color3.fromRGB(70, 60, 55), M.Fabric, table.clone(soft))
	Parts.cylY(m, 0.9, 0.7, CFrame.new(x0 - 0.6, FLOOR + 4.1, 10.4), Color3.fromRGB(190, 230, 255), M.Glass, { Transparency = 0.45, CanCollide = false })
	Parts.cylY(m, 0.4, 0.6, CFrame.new(x0 - 0.6, FLOOR + 3.9, 10.4), Color3.fromRGB(255, 205, 60), M.Metal, table.clone(soft))
	-- крыша: бортик, кондиционер, большая губка в пене
	for _, r in ipairs({ { x0 - 0.5, z0 - 0.5, x1 + 0.5, z0 }, { x0 - 0.5, z1, x1 + 0.5, z1 + 0.5 }, { x0 - 0.5, z0, x0, z1 }, { x1, z0, x1 + 0.5, z1 } }) do
		rect(m, r[1], r[2], r[3], r[4], FLOOR + h + 0.8, 0.7, TEAL, M.SmoothPlastic, { CanCollide = false })
	end
	P(m, Vector3.new(4, 2, 3), CFrame.new(x1 - 4, FLOOR + h + 1.8, z1 - 4), Color3.fromRGB(205, 210, 216), M.Metal)
	Parts.cylY(m, 0.15, 2.2, CFrame.new(x1 - 4, FLOOR + h + 2.85, z1 - 4), dark, M.Metal, table.clone(soft))
	local sp = CFrame.new(x0 + 8, FLOOR + h + 2.5, z1 - 7) * CFrame.Angles(0, math.rad(18), 0)
	P(m, Vector3.new(8, 2.6, 4.6), sp, Color3.fromRGB(255, 215, 70), M.Sand)
	P(m, Vector3.new(8, 0.8, 4.6), sp * CFrame.new(0, 1.7, 0), Color3.fromRGB(70, 180, 100), M.Fabric)
	for i, b in ipairs({ { -3, 2.6, -1, 2.4 }, { -1, 3, 0.6, 3 }, { 1.4, 2.7, -0.8, 2.6 }, { 3.1, 2.4, 0.7, 2 }, { 0.4, 4.2, 0, 1.8 }, { -4, 0, -2, 1.5 }, { 4.2, -0.4, -2, 1.7 } }) do
		Parts.ball(m, b[4], sp * CFrame.new(b[1], b[2], b[3]), i % 3 == 0 and Color3.fromRGB(205, 238, 255) or WHITE, M.SmoothPlastic, { CanCollide = false })
	end
	-- место оплаты
	local pay = P(m, Vector3.new(4, 0.06, 4), CFrame.new(Config.PAY_SPOT.X, FLOOR + 0.03, Config.PAY_SPOT.Z), Color3.fromRGB(60, 200, 110), M.Neon, { Transparency = 0.5, CanCollide = false, Name = "PaySpot" })
	return regBase, pay
end

-- Бокс k: пол, слив, навес на столбах, номер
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
	-- пол бокса и разметка полосы машины
	local floorPart = rect(m, x - hw, z0, x + hw, z1, FLOOR - 0.02, 0.1, BAYFLOOR, M.SmoothPlastic, { Name = "BayFloor" })
	floorPart.CFrame = plot.cf * floorPart.CFrame
	for side = -1, 1, 2 do
		rect(m, x + side * Config.CAR_HALF_W - 0.15, z0 + 0.4, x + side * Config.CAR_HALF_W + 0.15, z1 - 0.4, FLOOR, 0.1, Color3.fromRGB(255, 210, 50), M.SmoothPlastic, { CanCollide = false })
		-- зона для оборудования (светлая)
		rect(m, x + side * (Config.CAR_HALF_W + 0.4) - (side > 0 and 0 or 3.8), z0 + 0.6, x + side * (Config.CAR_HALF_W + 0.4) + (side > 0 and 3.8 or 0), z1 - 0.6, FLOOR, 0.09, Color3.fromRGB(150, 205, 225), M.SmoothPlastic, { CanCollide = false, Name = "EquipZone", Transparency = 0.15 })
	end
	rect(m, x - 1.2, z0 + 8, x + 1.2, z1 - 8, FLOOR, 0.1, Color3.fromRGB(60, 64, 72), M.DiamondPlate, { CanCollide = false })
	-- столбы и навес
	for _, sx in ipairs({ -hw + 0.5, hw - 0.5 }) do
		for _, sz in ipairs({ z0 + 0.5, z1 - 0.5 }) do
			Parts.cylY(m, 13, 1.1, CFrame.new(x + sx, FLOOR + 6.5, sz), Color3.fromRGB(214, 220, 228), M.SmoothPlastic, { Name = "Post" })
		end
	end
	local roof = rect(m, x - hw - 0.2, z0 - 0.6, x + hw + 0.2, z1 + 0.6, FLOOR + 13, 0.7, Color3.fromRGB(235, 240, 245), M.SmoothPlastic, { Name = "BayRoof" })
	rect(m, x - hw - 0.2, z0 - 0.7, x + hw + 0.2, z0 - 0.4, FLOOR + 12.4, 1.4, TEAL, M.SmoothPlastic)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Range = 18
	light.Brightness = 0.6
	light.Angle = 120
	light.Color = Color3.fromRGB(235, 245, 255)
	light.Parent = roof
	local num = Parts.plate(m, Vector3.new(3.4, 1.15, 0.24), CFrame.new(x, FLOOR + 11.55, z0 - 0.7), Color3.fromRGB(20, 120, 210), M.SmoothPlastic, 0.55)
	Parts.text(num, Enum.NormalId.Front, Lang.t("БОКС", plot.owner) .. " " .. k, WHITE)
	-- ---- отделка бокса ----
	local soft = { CanCollide = false, CanQuery = false, CastShadow = false }
	local pipe, steel = Color3.fromRGB(40, 120, 220), Color3.fromRGB(170, 176, 186)
	-- плитка: швы пола и решётка слива
	for z = z0 + 4, z1 - 4, 4 do
		rect(m, x - hw + 0.6, z - 0.05, x + hw - 0.6, z + 0.05, FLOOR + 0.06, 0.04, Color3.fromRGB(95, 122, 146), M.SmoothPlastic, table.clone(soft))
	end
	for z = z0 + 8.8, z1 - 8.8, 1.2 do
		rect(m, x - 1, z - 0.12, x + 1, z + 0.12, FLOOR + 0.1, 0.05, Color3.fromRGB(25, 27, 32), M.Metal, table.clone(soft))
	end
	-- столбы: чёрно-жёлтая защита снизу
	for _, sx in ipairs({ -hw + 0.5, hw - 0.5 }) do
		for _, sz in ipairs({ z0 + 0.5, z1 - 0.5 }) do
			for i = 0, 3 do
				Parts.cylY(m, 0.7, 1.35, CFrame.new(x + sx, FLOOR + 0.35 + i * 0.7, sz), i % 2 == 0 and Color3.fromRGB(255, 205, 40) or Color3.fromRGB(35, 36, 42), M.SmoothPlastic, table.clone(soft))
			end
		end
	end
	-- потолок: балки, лампы, трубы воды с форсунками
	for z = z0 + 5, z1 - 5, 7 do
		rect(m, x - hw + 0.6, z - 0.25, x + hw - 0.6, z + 0.25, FLOOR + 12.4, 0.6, steel, M.Metal, table.clone(soft))
	end
	for side = -1, 1, 2 do
		rect(m, x + side * 3.4 - 0.35, z0 + 3, x + side * 3.4 + 0.35, z1 - 3, FLOOR + 12.15, 0.22, Color3.fromRGB(245, 250, 255), M.Neon, table.clone(soft))
		Parts.cylZ(m, z1 - z0 - 2, 0.35, CFrame.new(x + side * 6.6, FLOOR + 11.7, (z0 + z1) / 2), pipe, M.Metal, table.clone(soft))
		for z = z0 + 4, z1 - 4, 8 do
			Parts.cylY(m, 0.5, 0.28, CFrame.new(x + side * 6.6, FLOOR + 11.3, z), steel, M.Metal, table.clone(soft))
		end
		-- стояк трубы у заднего столба
		Parts.cylY(m, 11, 0.3, CFrame.new(x + side * (hw - 1.25), FLOOR + 6, z1 - 0.5), pipe, M.Metal, table.clone(soft))
	end
	-- шланг на поворотной балке под потолком
	Parts.cylX(m, 5, 0.22, CFrame.new(x - 2.5, FLOOR + 11.2, z1 - 6), Color3.fromRGB(255, 200, 40), M.Metal, table.clone(soft))
	Parts.cylY(m, 3, 0.16, CFrame.new(x - 5, FLOOR + 9.8, z1 - 6), Color3.fromRGB(25, 26, 30), M.Rubber, table.clone(soft))
	-- на столбах: огнетушитель, пульт, крючок с полотенцем, камера; водосток
	for _, side in ipairs({ -1, 1 }) do
		local px, fz, bz = x + side * (hw - 0.5), z0 + 0.5, z1 - 0.5
		Parts.cylY(m, 1.5, 0.55, CFrame.new(px, FLOOR + 4.2, fz + 0.85), Color3.fromRGB(215, 40, 45), M.SmoothPlastic, table.clone(soft))
		Parts.ball(m, 0.55, CFrame.new(px, FLOOR + 4.95, fz + 0.85), Color3.fromRGB(215, 40, 45), nil, table.clone(soft))
		Parts.cylY(m, 0.3, 0.2, CFrame.new(px, FLOOR + 5.3, fz + 0.85), Color3.fromRGB(30, 32, 38), nil, table.clone(soft))
		Parts.plate(m, Vector3.new(1, 1.5, 0.3), CFrame.new(px, FLOOR + 5, bz - 0.65), Color3.fromRGB(70, 78, 92), M.SmoothPlastic, 0.2, table.clone(soft))
		for i = 0, 2 do
			Parts.cylZ(m, 0.1, 0.24, CFrame.new(px - 0.25 + i * 0.25, FLOOR + 5.35, bz - 0.83), ({ Color3.fromRGB(80, 230, 120), Color3.fromRGB(255, 205, 60), Color3.fromRGB(235, 70, 70) })[i + 1], M.Neon, table.clone(soft))
		end
		Parts.cylZ(m, 0.9, 0.4, CFrame.new(px - side * 0.7, FLOOR + 11.4, fz + 0.9) * CFrame.Angles(math.rad(20), 0, 0), WHITE, nil, table.clone(soft))
		Parts.cylZ(m, 0.1, 0.3, CFrame.new(px - side * 0.7, FLOOR + 11.55, fz + 0.45) * CFrame.Angles(math.rad(20), 0, 0), Color3.fromRGB(20, 22, 28), nil, table.clone(soft))
		-- хомуты на стояке и болты плиты столба
		for y = 2, 10, 4 do
			Parts.cylY(m, 0.25, 0.46, CFrame.new(x + side * (hw - 1.25), FLOOR + y, z1 - 0.5), steel, M.Metal, table.clone(soft))
		end
		for _, z in ipairs({ fz, bz }) do
			Parts.rbox(m, Vector3.new(1.9, 0.14, 1.9), CFrame.new(px, FLOOR + 0.12, z), steel, M.Metal, 0.3, table.clone(soft), "vert")
		end
	end
	-- мокрые разводы на полу
	for i = 0, 3 do
		Parts.egg(m, Vector3.new(2.6 + i * 0.5, 0.03, 1.6 + (i % 2)), CFrame.new(x + (i % 2 == 0 and -2.4 or 2.2), FLOOR + 0.1, z0 + 5 + i * 4.4), Color3.fromRGB(98, 130, 158), M.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false, Reflectance = 0.2, Transparency = 0.35 })
	end
	-- крыша: бортик, водосток, окантовка сзади
	rect(m, x - hw - 0.2, z1 + 0.4, x + hw + 0.2, z1 + 0.7, FLOOR + 12.4, 1.4, TEAL, M.SmoothPlastic)
	rect(m, x - hw - 0.2, z0 - 0.8, x + hw + 0.2, z0 - 0.7, FLOOR + 12.3, 0.16, Color3.fromRGB(120, 250, 255), M.Neon, { Name = "NightGlow", CanCollide = false, CastShadow = false })
	-- капли на фасаде по бокам от номера
	for side = -1, 1, 2 do
		for i = 0, 2 do
			Parts.ball(m, 0.95 - i * 0.22, CFrame.new(x + side * (2.7 + i * 1.1), FLOOR + 11.2 + (i % 2) * 0.35, z0 - 0.6), Color3.fromRGB(150, 230, 255), M.Glass, { CanCollide = false, CastShadow = false, Transparency = 0.15 })
		end
	end
	-- всё, кроме пола (он уже на месте), переносим в мир участка
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d ~= floorPart then
			d.CFrame = plot.cf * d.CFrame
		end
	end
	m.Parent = plot.bays
end

-- Общая площадка участка (без боксов)
local function buildBase(plot: Plot)
	local m = Instance.new("Model")
	m.Name = "Base"
	local hw, d = Config.PLOT_W / 2, Config.PLOT_D
	-- площадка, газон по краям, бордюр
	rect(m, -hw, 0, hw, d, 0, FLOOR, CONCRETE, M.Concrete, { Name = "Ground" })
	rect(m, -hw - 4, d, hw + 4, d + 6, 0, FLOOR + 0.3, Color3.fromRGB(110, 190, 90), M.Grass)
	for side = -1, 1, 2 do
		rect(m, side > 0 and hw or -hw - 4, 0, side > 0 and hw + 4 or -hw, d, 0, FLOOR + 0.3, Color3.fromRGB(110, 190, 90), M.Grass)
	end
	-- полосы машин
	local function lane(x0, z0, x1, z1)
		rect(m, x0, z0, x1, z1, FLOOR - 0.02, 0.06, LANE, M.Asphalt, { CanCollide = false })
	end
	lane(Config.ENTRY_X - 5.5, -6, Config.ENTRY_X + 5.5, Config.FRONT_Z + 4)
	lane(Config.ENTRY_X - 5.5, Config.FRONT_Z - 4, Config.LINK_X + 5.5, Config.FRONT_Z + 4)
	lane(Config.LINK_X - 5.5, Config.FRONT_Z - 4, Config.LINK_X + 5.5, Config.BACK_Z + 4)
	lane(Config.bayX(1) - 5, Config.BACK_Z - 4, Config.EXIT_X + 5.5, Config.BACK_Z + 4)
	lane(Config.EXIT_X - 5.5, -6, Config.EXIT_X + 5.5, Config.BACK_Z + 4)
	-- съезды через тротуар
	for _, x in ipairs({ Config.ENTRY_X, Config.EXIT_X }) do
		rect(m, x - 5.5, -Config.SIDEWALK - 0.1, x + 5.5, 0, 0, 0.58, LANE, M.Asphalt)
	end
	-- стрелки
	for z = 4, 30, 13 do
		arrow(m, Config.ENTRY_X, z, math.pi)
	end
	arrow(m, -40, Config.FRONT_Z, -math.pi / 2)
	arrow(m, 30, Config.BACK_Z, -math.pi / 2)
	for z = 60, 8, -16 do
		arrow(m, Config.EXIT_X, z, 0)
	end
	-- маленькая табличка у выезда
	local ex = Config.EXIT_X - 7.2
	Parts.rod(m, Vector3.new(ex, FLOOR, 1.2), Vector3.new(ex, FLOOR + 2.7, 1.2), 0.18, Color3.fromRGB(90, 96, 108), M.Metal)
	local ep = Parts.plate(m, Vector3.new(2.5, 0.75, 0.14), CFrame.new(ex, FLOOR + 2.6, 1.1), Color3.fromRGB(220, 70, 60), nil, 0.34)
	Parts.text(ep, Enum.NormalId.Front, "← ВЫЕЗД", WHITE)
	-- зона ожидания
	local w = Config.WAIT_SPOT
	rect(m, w.X - 9, w.Z - 6, w.X + 9, w.Z + 6, FLOOR, 0.08, Color3.fromRGB(235, 225, 205), M.Slate, { CanCollide = false })
	local ws = Parts.plate(m, Vector3.new(3.4, 0.8, 0.16), CFrame.new(w.X, FLOOR + 2.5, w.Z + 6.2), Color3.fromRGB(20, 120, 210), nil, 0.36)
	Parts.text(ws, Enum.NormalId.Front, Lang.t("Зона ожидания"), WHITE)
	Parts.cylY(m, 2.4, 0.3, CFrame.new(w.X, FLOOR + 1.2, w.Z + 6.2), WHITE)
	-- площадка доставки
	local dv = Config.DELIVERY
	rect(m, dv.X - 6, dv.Z - 6, dv.X + 6, dv.Z + 6, FLOOR, 0.08, Color3.fromRGB(255, 205, 60), M.SmoothPlastic, { CanCollide = false })
	rect(m, dv.X - 5.4, dv.Z - 5.4, dv.X + 5.4, dv.Z + 5.4, FLOOR, 0.1, Color3.fromRGB(60, 62, 68), M.Asphalt, { CanCollide = false })
	local ds = Parts.plate(m, Vector3.new(3.4, 0.9, 0.16), CFrame.new(dv.X, FLOOR + 2.8, dv.Z - 6.3), Color3.fromRGB(255, 160, 40), nil, 0.4)
	Parts.text(ds, Enum.NormalId.Front, Lang.t("📦 Доставка"), WHITE)
	Parts.cylY(m, 2.8, 0.3, CFrame.new(dv.X, FLOOR + 1.4, dv.Z - 6.3), WHITE)
	-- табличка хозяина: небольшая, сбоку от въезда
	local sx = Config.ENTRY_X + 9
	local metal = Color3.fromRGB(90, 96, 108)
	for _, dx in ipairs({ -1.75, 1.75 }) do
		Parts.rod(m, Vector3.new(sx + dx, FLOOR, 1.2), Vector3.new(sx + dx, FLOOR + 3.4, 1.2), 0.2, metal, M.Metal)
		Parts.ball(m, 0.34, CFrame.new(sx + dx, FLOOR + 3.5, 1.2), Color3.fromRGB(255, 205, 60), M.SmoothPlastic)
	end
	Parts.plate(m, Vector3.new(4.5, 1.9, 0.16), CFrame.new(sx, FLOOR + 2.45, 1.2), WHITE, M.SmoothPlastic, 0.4)
	local board = Parts.plate(m, Vector3.new(4.2, 1.6, 0.24), CFrame.new(sx, FLOOR + 2.45, 1.2), Color3.fromRGB(20, 120, 210), M.SmoothPlastic, 0.32)
	board.Name = "OwnerBoard"
	local ip = Parts.plate(m, Vector3.new(2.5, 0.62, 0.14), CFrame.new(sx, FLOOR + 1.05, 1.2), Color3.fromRGB(40, 170, 90), nil, 0.28)
	Parts.text(ip, Enum.NormalId.Front, "ВЪЕЗД →", WHITE)
	-- клумба под табличкой
	Parts.rbox(m, Vector3.new(4.6, 0.5, 1.3), CFrame.new(sx, FLOOR + 0.25, 1.2), Color3.fromRGB(225, 226, 230), M.Concrete, 0.4, { CanCollide = false }, "vert")
	for k = 0, 8 do
		local fx = sx - 2 + k * 0.5
		Parts.egg(m, Vector3.new(0.5, 0.45, 0.5), CFrame.new(fx, FLOOR + 0.6, 1.2 + (k % 2) * 0.3 - 0.15), Color3.fromRGB(70, 170, 85), M.Grass, { CanCollide = false })
		Parts.ball(m, 0.26, CFrame.new(fx, FLOOR + 0.88, 0.95 + (k % 3) * 0.2), k % 3 == 0 and Color3.fromRGB(255, 100, 150) or k % 3 == 1 and Color3.fromRGB(255, 210, 70) or WHITE, nil, { CanCollide = false })
	end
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
	-- офис
	local reg, pay = office(m)
	plot.register = reg
	local payPrompt = Instance.new("ProximityPrompt")
	payPrompt.Name = "Pay"
	payPrompt.ActionText = Lang.t("Принять оплату")
	payPrompt.ObjectText = Lang.t("Касса")
	payPrompt.HoldDuration = 0.35
	payPrompt.MaxActivationDistance = 12
	payPrompt.RequiresLineOfSight = false
	payPrompt.Enabled = false
	payPrompt.Parent = reg
	plot.payPrompt = payPrompt
	local _ = pay
	-- деревья по краю
	for k = 0, 3 do
		local palm = ItemModels.build("palm")
		palm:PivotTo(CFrame.new(-hw + 3, FLOOR, 10 + k * 26))
		palm.Parent = m
		local palm2 = ItemModels.build("palm")
		palm2:PivotTo(CFrame.new(hw - 3, FLOOR, 90 - k * 8))
		palm2.Parent = m
	end
	-- ---- зелень и забор на газонах вокруг площадки ----
	local soft = { CanCollide = false, CanQuery = false, CastShadow = false }
	local hedge = { Color3.fromRGB(62, 150, 74), Color3.fromRGB(74, 166, 84) }
	for side = -1, 1, 2 do
		for k = 0, 6 do
			local z = 8 + k * 15
			local hx = side * (hw + 2)
			rect(m, hx - 0.9, z, hx + 0.9, z + 11, FLOOR + 0.3, 2 + (k % 2) * 0.3, hedge[k % 2 + 1], M.Grass)
			Parts.ball(m, 2.6, CFrame.new(hx, FLOOR + 1.8, z + 13), hedge[(k + 1) % 2 + 1], M.Grass, { CanCollide = false })
			Parts.ball(m, 0.5, CFrame.new(hx - side * 0.9, FLOOR + 2.7, z + 12.6), k % 2 == 0 and Color3.fromRGB(255, 110, 160) or Color3.fromRGB(255, 215, 70), M.SmoothPlastic, table.clone(soft))
			Parts.ball(m, 0.5, CFrame.new(hx - side * 0.8, FLOOR + 2.4, z + 13.7), WHITE, M.SmoothPlastic, table.clone(soft))
		end
	end
	for k = 0, 10 do
		rect(m, -hw + k * 16 - 0.25, d + 2.75, -hw + k * 16 + 0.25, d + 3.25, FLOOR + 0.3, 5, WHITE, M.SmoothPlastic)
		Parts.ball(m, 0.8, CFrame.new(-hw + k * 16, FLOOR + 5.6, d + 3), Color3.fromRGB(255, 240, 190), M.Neon, { Name = "NightGlow", CanCollide = false })
	end
	for _, y in ipairs({ 1.4, 2.9, 4.4 }) do
		rect(m, -hw, d + 2.9, hw, d + 3.1, FLOOR + y, 0.35, TEAL, M.SmoothPlastic)
	end
	-- швы бетонных плит, пятна масла и трещины
	local seam = Color3.fromRGB(168, 170, 175)
	for x = -hw + 16, hw - 16, 16 do
		rect(m, x - 0.06, 0.5, x + 0.06, d - 0.5, FLOOR - 0.03, 0.04, seam, M.Concrete, table.clone(soft))
	end
	for z = 14, d - 6, 14 do
		rect(m, -hw + 0.5, z - 0.06, hw - 0.5, z + 0.06, FLOOR - 0.03, 0.04, seam, M.Concrete, table.clone(soft))
	end
	local rng = Random.new(plot.index * 17)
	for _ = 1, 9 do
		local r = rng:NextNumber(1, 2.6)
		Parts.egg(m, Vector3.new(r, 0.03, r * rng:NextNumber(0.6, 1.3)), CFrame.new(Config.ENTRY_X + rng:NextNumber(-3, 3), FLOOR + 0.045, rng:NextNumber(4, 34)), Color3.fromRGB(38, 40, 46), M.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false, Transparency = 0.35, Reflectance = 0.1 })
	end
	-- вдоль тротуара: кадки с цветами и столбики
	for k = 0, 9 do
		local x = -46 + k * 10.5
		if k % 2 == 0 then
			Parts.rbox(m, Vector3.new(3.6, 0.9, 1), CFrame.new(x, FLOOR + 0.45, 0.35), Color3.fromRGB(226, 228, 232), M.Concrete, 0.3, nil, "vert")
			for i = 0, 5 do
				Parts.egg(m, Vector3.new(0.75, 0.7, 0.75), CFrame.new(x - 1.35 + i * 0.54, FLOOR + 1.1, 0.35), i % 2 == 0 and Color3.fromRGB(70, 165, 80) or Color3.fromRGB(88, 185, 96), M.Grass, table.clone(soft))
				Parts.ball(m, 0.3, CFrame.new(x - 1.35 + i * 0.54, FLOOR + 1.5, 0.1 + (i % 2) * 0.4), ({ Color3.fromRGB(255, 100, 150), Color3.fromRGB(255, 215, 80), Color3.fromRGB(180, 120, 255) })[(i + k) % 3 + 1], nil, table.clone(soft))
			end
		else
			Parts.cylY(m, 1.8, 0.45, CFrame.new(x, FLOOR + 0.9, 0.35), Color3.fromRGB(60, 66, 78), M.Metal)
			Parts.ball(m, 0.46, CFrame.new(x, FLOOR + 1.8, 0.35), Color3.fromRGB(60, 66, 78), M.Metal)
			Parts.cylY(m, 0.18, 0.48, CFrame.new(x, FLOOR + 1.4, 0.35), Color3.fromRGB(255, 205, 60), nil, table.clone(soft))
		end
	end
	-- конусы у площадки доставки
	for _, c in ipairs({ { -5.8, 5.8 }, { 5.8, 5.8 }, { 5.8, -5.8 } }) do
		local cf = CFrame.new(Config.DELIVERY.X + c[1], FLOOR, Config.DELIVERY.Z + c[2])
		Parts.rbox(m, Vector3.new(1, 0.12, 1), cf * CFrame.new(0, 0.06, 0), Color3.fromRGB(235, 100, 30), nil, 0.2, table.clone(soft), "vert")
		for i = 0, 5 do
			Parts.cylY(m, 0.26, 0.74 - i * 0.11, cf * CFrame.new(0, 0.24 + i * 0.25, 0), i % 3 == 2 and WHITE or Color3.fromRGB(245, 115, 35), nil, table.clone(soft))
		end
	end
	-- гирлянда лампочек вдоль заднего забора
	for k = 0, 9 do
		for i = 1, 4 do
			local f = i / 5
			Parts.ball(m, 0.34, CFrame.new(-hw + (k + f) * 16, FLOOR + 5.3 - math.sin(f * math.pi) * 1.1, d + 2.8), ({ Color3.fromRGB(255, 225, 140), Color3.fromRGB(140, 230, 255), Color3.fromRGB(255, 160, 200) })[i % 3 + 1], M.Neon, { Name = "NightGlow", CanCollide = false, CanQuery = false, CastShadow = false })
		end
	end
	-- края полос: светлый бордюр вдоль въезда и выезда, знак скорости
	for _, lx in ipairs({ Config.ENTRY_X, Config.EXIT_X }) do
		for side = -1, 1, 2 do
			rect(m, lx + side * 5.5 - 0.12, 2, lx + side * 5.5 + 0.12, 33, FLOOR, 0.07, Color3.fromRGB(255, 210, 50), M.SmoothPlastic, table.clone(soft))
		end
	end
	Parts.cylY(m, 6, 0.25, CFrame.new(Config.ENTRY_X - 6.6, FLOOR + 3, 0.4), Color3.fromRGB(180, 185, 195), M.Metal, table.clone(soft))
	Parts.cylZ(m, 0.12, 2.6, CFrame.new(Config.ENTRY_X - 6.6, FLOOR + 6.4, 0.2), Color3.fromRGB(220, 50, 50), M.SmoothPlastic, table.clone(soft))
	local plate = P(m, Vector3.new(1.5, 1.5, 0.06), CFrame.new(Config.ENTRY_X - 6.6, FLOOR + 6.4, 0.1), WHITE, M.SmoothPlastic, table.clone(soft))
	Parts.text(plate, Enum.NormalId.Front, "10", Color3.fromRGB(30, 30, 35))
	-- всё — в мировые координаты участка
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
		table.insert(Plots.list, plot)
	end
end

return Plots
