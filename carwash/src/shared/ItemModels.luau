-- Модели предметов мойки: оборудование, декор, стенды, коробки.
-- Опора "Root" — на земле в центре предмета, лицевая сторона смотрит в -Z.
local Parts = require(script.Parent.Parts)
local P, cylY, cylX, cylZ, ball, rbox = Parts.P, Parts.cylY, Parts.cylX, Parts.cylZ, Parts.ball, Parts.rbox

local ItemModels = {}

local C = {
	red = Color3.fromRGB(220, 55, 60),
	yellow = Color3.fromRGB(255, 200, 40),
	blue = Color3.fromRGB(40, 120, 220),
	teal = Color3.fromRGB(30, 190, 200),
	white = Color3.fromRGB(240, 244, 248),
	steel = Color3.fromRGB(165, 172, 182),
	dark = Color3.fromRGB(45, 48, 56),
	black = Color3.fromRGB(25, 26, 30),
	wood = Color3.fromRGB(150, 100, 60),
	green = Color3.fromRGB(70, 170, 80),
	leaf = Color3.fromRGB(50, 150, 70),
	pot = Color3.fromRGB(190, 110, 70),
	card = Color3.fromRGB(196, 150, 100),
}
ItemModels.C = C

local M = Enum.Material

local function new(name: string): (Model, Part)
	local m = Instance.new("Model")
	m.Name = name
	local root = Parts.root(m)
	return m, root
end

local builders: { [string]: (Model) -> () } = {}

-- Аппарат высокого давления: округлый корпус на колёсах, барабан со шлангом, манометр, пистолет
builders.water = function(m)
	rbox(m, Vector3.new(2.2, 0.4, 2.3), CFrame.new(-0.2, 0.6, 0), C.dark, M.SmoothPlastic, 0.18)
	rbox(m, Vector3.new(2.1, 1.9, 2.2), CFrame.new(-0.2, 1.65, 0), C.red, M.SmoothPlastic, 0.5)
	rbox(m, Vector3.new(1.5, 0.35, 1.6), CFrame.new(-0.2, 2.65, 0), C.yellow, M.SmoothPlastic, 0.16)
	-- панель с названием
	local face = Parts.plate(m, Vector3.new(1.4, 0.55, 0.1), CFrame.new(-0.2, 1.35, -1.1), C.dark, M.SmoothPlastic, 0.2)
	Parts.text(face, Enum.NormalId.Front, "PRO 3000", C.yellow)
	-- манометр
	cylZ(m, 0.12, 0.62, CFrame.new(0.2, 2, -1.1), C.steel, M.Metal)
	cylZ(m, 0.14, 0.5, CFrame.new(0.2, 2, -1.12), C.white, M.SmoothPlastic)
	P(m, Vector3.new(0.05, 0.24, 0.04), CFrame.new(0.2, 2.06, -1.2) * CFrame.Angles(0, 0, math.rad(-35)), C.red, M.Neon)
	ball(m, 0.26, CFrame.new(-0.6, 2, -1.08), Color3.fromRGB(80, 255, 120), M.Neon, { Name = "Light" })
	-- барабан со шлангом сбоку
	cylX(m, 0.14, 1.6, CFrame.new(0.95, 1.7, 0), C.yellow, M.SmoothPlastic)
	cylX(m, 0.14, 1.6, CFrame.new(1.45, 1.7, 0), C.yellow, M.SmoothPlastic)
	for k = 0, 2 do
		cylX(m, 0.15, 1.3, CFrame.new(1.06 + k * 0.14, 1.7, 0), k % 2 == 0 and C.black or C.dark, M.Rubber)
	end
	cylX(m, 0.12, 0.4, CFrame.new(1.5, 1.7, 0), C.red, M.SmoothPlastic)
	-- колёса
	for _, x in ipairs({ -1.25, 0.85 }) do
		cylX(m, 0.32, 0.95, CFrame.new(x, 0.48, 0.65), C.black, M.Rubber)
		cylX(m, 0.36, 0.5, CFrame.new(x, 0.48, 0.65), C.steel, M.Metal)
		ball(m, 0.4, CFrame.new(x, 0.2, -0.75), C.black, M.Rubber)
	end
	-- гнутая ручка
	Parts.tube(m, { Vector3.new(-1, 1.6, 1.12), Vector3.new(-1, 3.3, 1.2), Vector3.new(-0.75, 3.55, 1.22), Vector3.new(0.35, 3.55, 1.22), Vector3.new(0.6, 3.3, 1.2), Vector3.new(0.6, 1.6, 1.12) }, 0.16, C.steel, M.Metal)
	cylX(m, 0.8, 0.26, CFrame.new(-0.2, 3.55, 1.22), C.black, M.Rubber)
	-- пистолет с трубкой и шланг к нему
	Parts.rod(m, Vector3.new(-1.36, 1.5, 0.5), Vector3.new(-1.36, 2.3, 0.2), 0.24, C.yellow)
	Parts.rod(m, Vector3.new(-1.36, 2.3, 0.2), Vector3.new(-1.36, 2.65, -1.15), 0.13, C.steel, M.Metal)
	ball(m, 0.24, CFrame.new(-1.36, 2.66, -1.2), C.black, M.Rubber)
end

-- Пеногенератор: бак с куполом, манометр, лейка, шапка пены
builders.foam = function(m)
	cylY(m, 0.3, 2.7, CFrame.new(0, 0.15, 0), C.dark, M.SmoothPlastic)
	cylY(m, 2.1, 2.2, CFrame.new(0, 1.6, 0), C.blue, M.SmoothPlastic)
	ball(m, 2.2, CFrame.new(0, 2.65, 0), C.blue, M.SmoothPlastic)
	ball(m, 2.2, CFrame.new(0, 0.95, 0), C.blue, M.SmoothPlastic, { CanCollide = false })
	cylY(m, 0.2, 2.32, CFrame.new(0, 0.75, 0), C.white)
	cylY(m, 0.2, 2.32, CFrame.new(0, 2.5, 0), C.white)
	cylY(m, 0.35, 0.7, CFrame.new(0, 3.75, 0), C.steel, M.Metal)
	-- смотровое окошко с пеной
	cylZ(m, 0.14, 0.95, CFrame.new(0, 1.65, -1.08), C.steel, M.Metal)
	cylZ(m, 0.16, 0.75, CFrame.new(0, 1.65, -1.1), Color3.fromRGB(190, 235, 255), M.SmoothPlastic)
	ball(m, 0.32, CFrame.new(-0.12, 1.55, -1.1), C.white)
	ball(m, 0.24, CFrame.new(0.15, 1.6, -1.12), C.white)
	-- пена на крышке
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2
		ball(m, 0.55 + (k % 3) * 0.14, CFrame.new(math.cos(a) * 0.48, 3.95 + (k % 2) * 0.12, math.sin(a) * 0.48), C.white)
	end
	ball(m, 0.95, CFrame.new(0, 4.25, 0), C.white)
	-- шланг и пенная пушка
	Parts.tube(m, { Vector3.new(1, 0.8, -0.3), Vector3.new(1.35, 0.95, -0.4), Vector3.new(1.4, 2, -0.45), Vector3.new(1.3, 2.7, -0.5) }, 0.18, C.black, M.Rubber)
	Parts.rod(m, Vector3.new(1.3, 2.7, -0.35), Vector3.new(1.3, 3.05, -1.05), 0.3, C.yellow)
	cylZ(m, 0.3, 0.55, CFrame.new(1.3, 3.12, -1.2) * CFrame.Angles(math.rad(27), 0, 0), C.white)
	local face = Parts.plate(m, Vector3.new(1.3, 0.5, 0.1), CFrame.new(0, 2.85, -1.06), C.white, M.SmoothPlastic, 0.24)
	Parts.text(face, Enum.NormalId.Front, "FOAM", C.blue)
end

-- Стойка с тряпками и щётками: круглые трубы, рулоны полотенец, вёдра
builders.rags = function(m)
	for _, x in ipairs({ -1.25, 1.25 }) do
		Parts.tube(m, { Vector3.new(x, 0.2, -0.65), Vector3.new(x, 3.1, -0.65), Vector3.new(x, 3.45, -0.35), Vector3.new(x, 3.45, 0.35), Vector3.new(x, 3.1, 0.65), Vector3.new(x, 0.2, 0.65) }, 0.17, C.steel, M.Metal)
		for _, z in ipairs({ -0.65, 0.65 }) do
			ball(m, 0.34, CFrame.new(x, 0.17, z), C.black, M.Rubber)
		end
	end
	for _, y in ipairs({ 0.65, 1.85 }) do
		rbox(m, Vector3.new(2.6, 0.14, 1.35), CFrame.new(0, y, 0), C.white, M.SmoothPlastic, 0.3, nil, "vert")
	end
	-- скрученные полотенца
	local towel = { Color3.fromRGB(60, 150, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(255, 110, 160), Color3.fromRGB(110, 230, 140) }
	for k = 0, 3 do
		local x = -0.87 + k * 0.58
		cylZ(m, 1.1, 0.54, CFrame.new(x, 1, 0), towel[k + 1], M.Fabric)
		cylZ(m, 1.14, 0.22, CFrame.new(x, 1, 0), C.white, M.Fabric)
		if k < 3 then
			cylZ(m, 1.1, 0.54, CFrame.new(x + 0.29, 1.45, 0), towel[(k + 2) % 4 + 1], M.Fabric)
			cylZ(m, 1.14, 0.22, CFrame.new(x + 0.29, 1.45, 0), C.white, M.Fabric)
		end
	end
	-- вёдра с щётками и губка
	for i, b in ipairs({ { -0.7, C.yellow }, { 0.25, C.teal } }) do
		local x = b[1] :: number
		cylY(m, 0.65, 0.78, CFrame.new(x, 2.25, 0), b[2] :: Color3)
		cylY(m, 0.1, 0.88, CFrame.new(x, 2.56, 0), C.white)
		Parts.rod(m, Vector3.new(x, 2.2, 0), Vector3.new(x + (i == 1 and 0.15 or -0.12), 3.1, 0.1), 0.13, C.wood, M.Wood)
		Parts.egg(m, Vector3.new(0.6, 0.35, 0.35), CFrame.new(x + (i == 1 and 0.16 or -0.13), 3.15, 0.1), i == 1 and C.red or C.blue)
	end
	rbox(m, Vector3.new(0.6, 0.3, 0.75), CFrame.new(0.95, 2.08, 0), C.yellow, M.Sand, 0.12)
	-- перекладина с висящими тряпками
	Parts.rod(m, Vector3.new(-1.25, 3.35, -0.5), Vector3.new(1.25, 3.35, -0.5), 0.13, C.steel, M.Metal)
	for k = 0, 2 do
		rbox(m, Vector3.new(0.62, 0.95, 0.1), CFrame.new(-0.8 + k * 0.8, 2.9, -0.58), towel[k + 1], M.Fabric, 0.045)
	end
end

-- Станция воска: круглая витрина с баночками
builders.wax = function(m)
	rbox(m, Vector3.new(2.7, 1.5, 2.3), CFrame.new(0, 0.85, 0.1), C.white, M.SmoothPlastic, 0.45)
	rbox(m, Vector3.new(2.5, 0.2, 2.1), CFrame.new(0, 1.65, 0.1), C.yellow, M.SmoothPlastic, 0.09)
	rbox(m, Vector3.new(2.5, 1.3, 0.35), CFrame.new(0, 2.35, 0.95), C.white, M.SmoothPlastic, 0.17)
	for _, x in ipairs({ -1.1, 1.1 }) do
		Parts.rod(m, Vector3.new(x, 1.7, -0.7), Vector3.new(x, 2.95, -0.7), 0.13, C.steel, M.Metal)
	end
	rbox(m, Vector3.new(2.7, 0.3, 2.2), CFrame.new(0, 3.05, 0.1), C.yellow, M.SmoothPlastic, 0.14)
	cylX(m, 2.1, 0.12, CFrame.new(0, 2.86, -0.6), Color3.fromRGB(255, 244, 200), M.Neon)
	-- баночки воска
	local jar = { Color3.fromRGB(255, 190, 30), Color3.fromRGB(255, 120, 60), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 130, 180) }
	for k = 0, 3 do
		local x = -0.8 + k * 0.53
		cylY(m, 0.45, 0.42, CFrame.new(x, 1.98, -0.3 + (k % 2) * 0.35), jar[k + 1])
		cylY(m, 0.14, 0.46, CFrame.new(x, 2.26, -0.3 + (k % 2) * 0.35), C.dark)
	end
	-- круглый полировальный диск на подставке
	cylZ(m, 0.2, 0.9, CFrame.new(0.55, 2.35, 0.7), C.yellow, M.Fabric)
	cylZ(m, 0.22, 0.4, CFrame.new(0.55, 2.35, 0.69), C.white, M.Fabric)
	cylZ(m, 0.2, 0.9, CFrame.new(-0.55, 2.35, 0.7), Color3.fromRGB(120, 200, 255), M.Fabric)
	cylZ(m, 0.22, 0.4, CFrame.new(-0.55, 2.35, 0.69), C.white, M.Fabric)
	local face = Parts.plate(m, Vector3.new(1.8, 0.7, 0.1), CFrame.new(0, 0.9, -1.07), C.yellow, M.SmoothPlastic, 0.33)
	Parts.text(face, Enum.NormalId.Front, "WAX ✨", C.dark)
end

builders.bench = function(m)
	for _, x in ipairs({ -2.2, 2.2 }) do
		Parts.tube(m, { Vector3.new(x, 0.1, -0.85), Vector3.new(x, 1.25, -0.75), Vector3.new(x, 1.3, 0.75), Vector3.new(x, 3, 1.15) }, 0.2, C.dark, M.Metal)
		Parts.rod(m, Vector3.new(x, 1.3, 0.7), Vector3.new(x, 0.1, 0.95), 0.2, C.dark, M.Metal)
	end
	for k = 0, 3 do
		cylX(m, 5.4, 0.36, CFrame.new(0, 1.42, -0.72 + k * 0.42), C.wood, M.Wood)
	end
	for k = 0, 2 do
		cylX(m, 5.4, 0.36, CFrame.new(0, 1.95 + k * 0.45, 0.82 + k * 0.11), C.wood, M.Wood)
	end
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.Transparency = 1
	seat.Size = Vector3.new(2, 0.2, 1.6)
	seat.CFrame = CFrame.new(-1.2, 1.6, 0) * CFrame.Angles(0, math.pi, 0)
	seat.Parent = m
end

builders.plant = function(m)
	cylY(m, 0.9, 1.1, CFrame.new(0, 0.5, 0), C.pot)
	ball(m, 1.35, CFrame.new(0, 0.72, 0), C.pot)
	cylY(m, 0.22, 1.45, CFrame.new(0, 1.18, 0), Color3.fromRGB(215, 135, 90))
	cylY(m, 0.24, 1.2, CFrame.new(0, 1.19, 0), Color3.fromRGB(85, 60, 45), M.Ground)
	-- листья веером
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local tilt = k % 2 == 0 and 42 or 22
		local cf = CFrame.new(0, 1.3, 0) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-tilt), 0, 0) * CFrame.new(0, 0.62, 0)
		Parts.egg(m, Vector3.new(0.45, 1.35, 0.16), cf, k % 2 == 0 and C.leaf or Color3.fromRGB(80, 185, 95))
	end
	-- цветы: лепестки вокруг серединки
	for k, f in ipairs({ { 0, 2.75, 0, Color3.fromRGB(255, 90, 140) }, { 0.42, 2.35, -0.3, Color3.fromRGB(255, 200, 60) }, { -0.42, 2.4, -0.15, Color3.fromRGB(190, 120, 255) } }) do
		local c = Vector3.new(f[1] :: number, f[2] :: number, f[3] :: number)
		Parts.rod(m, Vector3.new(0, 1.3, 0), c, 0.08, C.green)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2 + k
			ball(m, 0.27, CFrame.new(c + Vector3.new(math.cos(a) * 0.19, math.sin(a) * 0.19, -0.04)), f[4] :: Color3)
		end
		ball(m, 0.24, CFrame.new(c + Vector3.new(0, 0, -0.14)), k == 2 and C.white or C.yellow)
	end
end

builders.palm = function(m)
	cylY(m, 1.3, 2.2, CFrame.new(0, 0.65, 0), C.white)
	cylY(m, 0.25, 2.6, CFrame.new(0, 1.35, 0), C.teal)
	cylY(m, 0.27, 2.2, CFrame.new(0, 1.36, 0), Color3.fromRGB(110, 80, 50), M.Ground)
	local trunkC = Color3.fromRGB(150, 112, 74)
	for k = 0, 6 do
		cylY(m, 1.06, 0.62 - k * 0.035, CFrame.new((k / 6) ^ 2 * 0.45, 1.9 + k, 0) * CFrame.Angles(0, 0, math.rad(-k * 1.1)), k % 2 == 0 and trunkC or Color3.fromRGB(128, 94, 62), M.Wood)
	end
	local top = CFrame.new(0.5, 8.4, 0)
	for k = 0, 7 do
		local cf = top * CFrame.Angles(0, k / 8 * math.pi * 2, 0) * CFrame.Angles(math.rad(k % 2 == 0 and 14 or -8), 0, 0)
		Parts.egg(m, Vector3.new(1, 0.22, 2.9), cf * CFrame.new(0, 0, -1.3), k % 2 == 0 and C.leaf or Color3.fromRGB(70, 180, 88), nil, { CanCollide = false })
		Parts.egg(m, Vector3.new(0.75, 0.18, 2.2), cf * CFrame.new(0, 0, -2.5) * CFrame.Angles(math.rad(-38), 0, 0) * CFrame.new(0, 0, -0.75), k % 2 == 0 and Color3.fromRGB(60, 165, 80) or C.leaf, nil, { CanCollide = false })
	end
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		ball(m, 0.55, top * CFrame.new(math.cos(a) * 0.35, -0.35, math.sin(a) * 0.35), Color3.fromRGB(120, 82, 45))
	end
end

builders.bin = function(m)
	cylY(m, 1.7, 1.4, CFrame.new(0, 0.95, 0), C.green)
	cylY(m, 0.2, 1.5, CFrame.new(0, 0.1, 0), C.dark)
	cylY(m, 0.16, 1.54, CFrame.new(0, 1.75, 0), C.white)
	ball(m, 1.4, CFrame.new(0, 1.8, 0), C.green)
	cylZ(m, 0.7, 0.62, CFrame.new(0, 2.05, -0.36), C.black)
	Parts.ring(m, CFrame.new(0, 2.05, -0.7), 0.32, 0.1, C.white, nil, 10)
	local face = Parts.plate(m, Vector3.new(0.7, 0.7, 0.08), CFrame.new(0, 0.95, -0.7), C.white, M.SmoothPlastic, 0.34)
	Parts.text(face, Enum.NormalId.Front, "♻", C.green)
end

builders.lamp = function(m)
	cylY(m, 0.35, 1.3, CFrame.new(0, 0.18, 0), C.dark, M.Metal)
	ball(m, 0.8, CFrame.new(0, 0.4, 0), C.dark, M.Metal)
	cylY(m, 6.2, 0.3, CFrame.new(0, 3.4, 0), C.dark, M.Metal)
	Parts.tube(m, { Vector3.new(0, 6.4, 0), Vector3.new(0, 7.1, -0.2), Vector3.new(0, 7.45, -0.7), Vector3.new(0, 7.4, -1.25), Vector3.new(0, 7.15, -1.4) }, 0.2, C.dark, M.Metal)
	Parts.egg(m, Vector3.new(1.3, 0.7, 1.3), CFrame.new(0, 7.02, -1.4), C.dark, M.Metal)
	local bulb = ball(m, 0.85, CFrame.new(0, 6.78, -1.4), Color3.fromRGB(255, 240, 200), M.Neon, { Name = "Bulb" })
	local light = Instance.new("SpotLight")
	light.Name = "NightLight"
	light.Face = Enum.NormalId.Bottom
	light.Range = 26
	light.Angle = 100
	light.Brightness = 2.2
	light.Color = Color3.fromRGB(255, 225, 170)
	light.Parent = bulb
end

builders.coffee = function(m)
	local brown, cream = Color3.fromRGB(92, 54, 38), Color3.fromRGB(255, 232, 200)
	rbox(m, Vector3.new(2.7, 4.3, 2), CFrame.new(0, 2.25, 0.1), brown, M.SmoothPlastic, 0.45)
	rbox(m, Vector3.new(2.8, 0.35, 2.1), CFrame.new(0, 0.3, 0.1), cream, M.SmoothPlastic, 0.16)
	-- вывеска
	local face = Parts.plate(m, Vector3.new(2.1, 0.8, 0.14), CFrame.new(0, 3.65, -0.9), cream, M.SmoothPlastic, 0.38)
	Parts.text(face, Enum.NormalId.Front, "COFFEE", brown)
	-- ниша со стаканчиками
	Parts.plate(m, Vector3.new(1.7, 1.35, 0.12), CFrame.new(-0.2, 2.2, -0.9), C.black, M.SmoothPlastic, 0.35)
	rbox(m, Vector3.new(1.7, 0.18, 0.6), CFrame.new(-0.2, 1.5, -1.05), C.steel, M.Metal, 0.08)
	for _, x in ipairs({ -0.55, 0.15 }) do
		cylY(m, 0.3, 0.2, CFrame.new(x, 2.7, -1), C.steel, M.Metal)
		cylY(m, 0.5, 0.42, CFrame.new(x, 1.84, -1.05), C.white)
		cylY(m, 0.06, 0.36, CFrame.new(x, 2.08, -1.05), brown)
	end
	for k = 0, 2 do
		cylZ(m, 0.12, 0.28, CFrame.new(0.95, 2.65 - k * 0.42, -0.92), k == 0 and Color3.fromRGB(90, 230, 120) or C.yellow, M.Neon)
	end
	-- большой стаканчик на крыше
	cylY(m, 1, 0.9, CFrame.new(0, 4.9, 0.1), C.white)
	cylY(m, 0.42, 0.94, CFrame.new(0, 4.85, 0.1), Color3.fromRGB(200, 140, 90))
	cylY(m, 0.16, 1.04, CFrame.new(0, 5.45, 0.1), brown)
	Parts.ring(m, CFrame.new(0.58, 4.95, 0.1), 0.24, 0.12, C.white, nil, 10)
	ball(m, 0.3, CFrame.new(-0.1, 5.75, 0.1), C.white)
	ball(m, 0.22, CFrame.new(0.12, 6.02, 0.1), C.white)
end

builders.vending = function(m)
	rbox(m, Vector3.new(2.8, 5.2, 2.1), CFrame.new(0, 2.7, 0.1), C.red, M.SmoothPlastic, 0.4)
	for _, x in ipairs({ -1, 1 }) do
		cylY(m, 0.3, 0.45, CFrame.new(x, 0.12, 0.1), C.black, M.Rubber)
	end
	-- светлая витрина с банками
	Parts.plate(m, Vector3.new(1.85, 3.2, 0.12), CFrame.new(-0.3, 2.95, -0.94), Color3.fromRGB(225, 242, 255), M.SmoothPlastic, 0.25)
	local drinks = { C.blue, C.yellow, C.green, Color3.fromRGB(255, 120, 40), Color3.fromRGB(190, 110, 255) }
	for r = 0, 3 do
		rbox(m, Vector3.new(1.7, 0.08, 0.3), CFrame.new(-0.3, 1.52 + r * 0.74, -1.08), C.steel, M.Metal, 0.035)
		for k = 0, 3 do
			local x = -0.93 + k * 0.42
			cylY(m, 0.46, 0.3, CFrame.new(x, 1.8 + r * 0.74, -1.08), drinks[(r + k) % 5 + 1])
			cylY(m, 0.05, 0.24, CFrame.new(x, 2.05 + r * 0.74, -1.08), C.steel, M.Metal)
		end
	end
	-- кнопки, монетоприёмник, лоток
	Parts.plate(m, Vector3.new(0.5, 1.7, 0.1), CFrame.new(1, 3.3, -0.94), C.dark, M.SmoothPlastic, 0.2)
	for k = 0, 2 do
		cylZ(m, 0.1, 0.24, CFrame.new(1, 3.85 - k * 0.38, -1), k == 1 and C.yellow or C.teal, M.Neon)
	end
	Parts.plate(m, Vector3.new(0.1, 0.32, 0.06), CFrame.new(1, 2.72, -1), C.steel, M.Metal, 0.04)
	Parts.plate(m, Vector3.new(1.7, 0.5, 0.14), CFrame.new(-0.3, 0.85, -0.92), C.black, M.SmoothPlastic, 0.24)
	local face = Parts.plate(m, Vector3.new(2.1, 0.5, 0.12), CFrame.new(0, 4.86, -0.93), C.white, M.Neon, 0.24)
	Parts.text(face, Enum.NormalId.Front, "DRINKS", C.red)
end

builders.neon = function(m)
	for _, x in ipairs({ -2.3, 2.3 }) do
		cylY(m, 0.25, 0.9, CFrame.new(x, 0.13, 0), C.dark, M.Metal)
		Parts.rod(m, Vector3.new(x, 0.2, 0), Vector3.new(x, 4.6, 0), 0.24, C.steel, M.Metal)
	end
	local board = Parts.plate(m, Vector3.new(5.6, 2.3, 0.35), CFrame.new(0, 5.4, 0), Color3.fromRGB(20, 24, 40), M.SmoothPlastic, 0.8)
	local l = Parts.text(board, Enum.NormalId.Front, "CAR WASH", Color3.fromRGB(80, 255, 240))
	l.Parent.LightInfluence = 0
	local l2 = Parts.text(board, Enum.NormalId.Back, "CAR WASH", Color3.fromRGB(255, 90, 200))
	l2.Parent.LightInfluence = 0
	-- неоновая трубка по контуру
	for side = -1, 1, 2 do
		local col = side < 0 and Color3.fromRGB(80, 255, 240) or Color3.fromRGB(255, 90, 200)
		local pts = {}
		for i = 0, 16 do
			local a = i / 16 * math.pi * 2 + math.pi / 16
			local cx, cy = math.cos(a), math.sin(a)
			table.insert(pts, Vector3.new((cx > 0 and 1 or -1) * 2.05 + cx * 0.72, 5.4 + (cy > 0 and 1 or -1) * 0.4 + cy * 0.72, side * 0.24))
		end
		Parts.tube(m, pts, 0.1, col, M.Neon, { CanCollide = false, CastShadow = false })
	end
	local light = Instance.new("PointLight")
	light.Name = "NightLight"
	light.Range = 14
	light.Brightness = 1.4
	light.Color = Color3.fromRGB(120, 230, 255)
	light.Parent = board
end

builders.fountain = function(m)
	local stone = Color3.fromRGB(225, 226, 234)
	local water = Color3.fromRGB(80, 190, 255)
	cylY(m, 0.4, 7.9, CFrame.new(0, 0.2, 0), Color3.fromRGB(190, 192, 202), M.Marble)
	cylY(m, 0.9, 7.2, CFrame.new(0, 0.6, 0), stone, M.Marble)
	Parts.ring(m, CFrame.new(0, 1.1, 0) * CFrame.Angles(math.rad(90), 0, 0), 3.5, 0.55, stone, M.Marble, 24)
	cylY(m, 0.2, 6.6, CFrame.new(0, 1.08, 0), water, M.Glass, { Transparency = 0.15, CanCollide = false })
	-- две чаши на колонне
	cylY(m, 3.2, 0.8, CFrame.new(0, 2.4, 0), stone, M.Marble)
	ball(m, 1.3, CFrame.new(0, 1.4, 0), stone, M.Marble)
	Parts.egg(m, Vector3.new(4, 1.3, 4), CFrame.new(0, 3.2, 0), stone, M.Marble)
	cylY(m, 0.35, 4, CFrame.new(0, 3.4, 0), stone, M.Marble)
	cylY(m, 0.1, 3.5, CFrame.new(0, 3.58, 0), water, M.Glass, { Transparency = 0.15 })
	cylY(m, 1.6, 0.5, CFrame.new(0, 4.3, 0), stone, M.Marble)
	Parts.egg(m, Vector3.new(2, 0.8, 2), CFrame.new(0, 5, 0), stone, M.Marble)
	cylY(m, 0.1, 1.6, CFrame.new(0, 5.32, 0), water, M.Glass, { Transparency = 0.15 })
	-- струи дугами в чашу
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		Parts.tube(m, { dir * 1.8 + Vector3.new(0, 3.55, 0), dir * 2.25 + Vector3.new(0, 3.2, 0), dir * 2.5 + Vector3.new(0, 2.3, 0), dir * 2.6 + Vector3.new(0, 1.15, 0) }, 0.16, Color3.fromRGB(170, 225, 255), M.Glass, { Transparency = 0.3, CanCollide = false, CastShadow = false })
		ball(m, 0.4, CFrame.new(dir * 2.6 + Vector3.new(0, 1.2, 0)), C.white, M.SmoothPlastic, { CanCollide = false, Transparency = 0.2 })
	end
	local top = ball(m, 0.7, CFrame.new(0, 5.6, 0), C.yellow, M.Metal)
	local att = Instance.new("Attachment")
	att.Parent = top
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(180, 230, 255))
	e.Size = NumberSequence.new(0.35, 0.1)
	e.Lifetime = NumberRange.new(0.9, 1.2)
	e.Rate = 60
	e.Speed = NumberRange.new(9, 11)
	e.SpreadAngle = Vector2.new(22, 22)
	e.Acceleration = Vector3.new(0, -24, 0)
	e.LightEmission = 0.6
	e.Parent = att
end

builders.manager_desk = function(m)
	rbox(m, Vector3.new(4, 0.26, 1.7), CFrame.new(0, 2.6, 0.55), C.wood, M.Wood, 0.5, nil, "vert")
	for _, x in ipairs({ -1.6, 1.6 }) do
		rbox(m, Vector3.new(0.4, 2.45, 1.3), CFrame.new(x, 1.25, 0.55), C.white, M.SmoothPlastic, 0.18)
	end
	rbox(m, Vector3.new(3, 1.5, 0.16), CFrame.new(0, 1.65, 1.15), C.white, M.SmoothPlastic, 0.07)
	-- монитор, клавиатура, мышка, кружка
	Parts.plate(m, Vector3.new(1.7, 1.1, 0.12), CFrame.new(0, 3.65, 0.9), C.black, M.SmoothPlastic, 0.18)
	Parts.plate(m, Vector3.new(1.5, 0.9, 0.06), CFrame.new(0, 3.65, 0.83), Color3.fromRGB(70, 200, 255), M.Neon, 0.12)
	Parts.rod(m, Vector3.new(0, 2.75, 0.95), Vector3.new(0, 3.2, 0.95), 0.18, C.steel, M.Metal)
	cylY(m, 0.08, 0.8, CFrame.new(0, 2.77, 0.95), C.steel, M.Metal)
	rbox(m, Vector3.new(1.2, 0.1, 0.42), CFrame.new(-0.1, 2.78, 0.15), C.dark, M.SmoothPlastic, 0.045)
	Parts.egg(m, Vector3.new(0.2, 0.14, 0.32), CFrame.new(0.8, 2.79, 0.15), C.dark)
	cylY(m, 0.4, 0.32, CFrame.new(-1.4, 2.93, 0.3), C.red)
	Parts.ring(m, CFrame.new(-1.6, 2.93, 0.3), 0.11, 0.07, C.red, nil, 8)
	cylY(m, 0.35, 0.4, CFrame.new(1.5, 2.9, 0.6), C.pot)
	ball(m, 0.6, CFrame.new(1.5, 3.3, 0.6), C.leaf)
	-- кресло: круглые подушки на ножке с колёсиками
	Parts.egg(m, Vector3.new(1.35, 0.5, 1.2), CFrame.new(0, 1.65, -0.6), C.blue, M.Fabric)
	Parts.egg(m, Vector3.new(1.3, 1.6, 0.45), CFrame.new(0, 2.6, -1.15) * CFrame.Angles(math.rad(-6), 0, 0), C.blue, M.Fabric)
	cylY(m, 1.1, 0.2, CFrame.new(0, 0.95, -0.6), C.steel, M.Metal)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		Parts.rod(m, Vector3.new(0, 0.4, -0.6), Vector3.new(math.cos(a) * 0.6, 0.2, -0.6 + math.sin(a) * 0.6), 0.14, C.dark, M.Metal)
	end
	local face = Parts.plate(m, Vector3.new(2.4, 0.6, 0.1), CFrame.new(0, 1.75, 1.26), C.teal, M.SmoothPlastic, 0.29)
	Parts.text(face, Enum.NormalId.Back, "MANAGER", C.white)
end

-- Кондиционеры: округлый блок с вентилятором, дисплеем температуры и потоком воздуха.
-- Дисплей — деталь "Display" (SurfaceGui с текстом), поток — частицы "Air" в детали "Vent".
local function airCon(m: Model, w: number, h: number, body: Color3, accent: Color3)
	for _, x in ipairs({ -w / 2 + 0.4, w / 2 - 0.4 }) do
		cylZ(m, 1.4, 0.32, CFrame.new(x, 0.16, 0), C.dark, M.Rubber)
	end
	rbox(m, Vector3.new(w, h, 1.6), CFrame.new(0, 0.3 + h / 2, 0), body, M.SmoothPlastic, 0.38)
	-- вентилятор спереди: круглая решётка с лопастями
	local fanY = 0.3 + h * 0.4
	local r = math.min(w, h) * 0.31
	cylZ(m, 0.1, r * 2 + 0.3, CFrame.new(0, fanY, -0.8), accent)
	cylZ(m, 0.12, r * 2, CFrame.new(0, fanY, -0.82), C.black)
	for i = 0, 4 do
		local a = CFrame.new(0, fanY, -0.88) * CFrame.Angles(0, 0, i / 5 * math.pi * 2)
		Parts.egg(m, Vector3.new(r * 0.5, r * 0.85, 0.08), a * CFrame.new(0, r * 0.48, 0) * CFrame.Angles(0, 0, math.rad(18)), C.steel)
	end
	Parts.ring(m, CFrame.new(0, fanY, -0.95), r * 0.62, 0.05, C.white, M.Metal, 12)
	Parts.ring(m, CFrame.new(0, fanY, -0.95), r, 0.08, C.white, M.Metal, 16)
	ball(m, 0.4, CFrame.new(0, fanY, -0.88), accent)
	-- жалюзи сверху (отсюда идёт воздух)
	local vent = P(m, Vector3.new(w * 0.7, 0.1, 0.9), CFrame.new(0, 0.3 + h, 0), C.dark, M.Metal, { Name = "Vent" })
	for i = -2, 2 do
		cylX(m, w * 0.72, 0.1, CFrame.new(0, 0.3 + h + 0.06, i * 0.18), C.steel, M.Metal)
	end
	local att = Instance.new("Attachment")
	att.Name = "AirAtt"
	att.Position = Vector3.new(0, 0.2, 0)
	att.Parent = vent
	local e = Instance.new("ParticleEmitter")
	e.Name = "Air"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(170, 220, 255))
	e.Transparency = NumberSequence.new(0.75, 1)
	e.Size = NumberSequence.new(0.6, 2.2)
	e.Lifetime = NumberRange.new(1, 1.6)
	e.Speed = NumberRange.new(3, 5)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 6
	e.LightEmission = 0.3
	e.Parent = att
	-- дисплей
	local disp = Parts.plate(m, Vector3.new(w * 0.42, 0.46, 0.08), CFrame.new(0, 0.3 + h * 0.84, -0.8), C.black, M.SmoothPlastic, 0.2)
	disp.Name = "Display"
	local t = Parts.text(disp, Enum.NormalId.Front, "22°", Color3.fromRGB(120, 240, 255))
	t.Name = "DisplayText"
	ball(m, 0.16, CFrame.new(w * 0.32, 0.3 + h * 0.84, -0.8), Color3.fromRGB(80, 255, 120), M.Neon)
end

builders.ac_small = function(m)
	airCon(m, 2.2, 2.4, C.white, C.teal)
end

builders.ac_big = function(m)
	airCon(m, 3, 3.4, C.white, C.blue)
end

builders.ac_pro = function(m)
	airCon(m, 3.6, 4.2, Color3.fromRGB(50, 55, 66), Color3.fromRGB(255, 190, 60))
end

-- Автомойка-портал: рама над машиной со щётками-валами и дугой форсунок.
-- Деталь "Frame" двигается вдоль бокса; щётки — "Roller" (крутятся у клиента).
function ItemModels.gantry(): Model
	local m, root = new("Gantry")
	root.Size = Vector3.new(1, 1, 1)
	local base = Instance.new("Model")
	base.Name = "Frame"
	base.Parent = m
	local fr = Parts.root(base, "FrameRoot", Vector3.new(1, 1, 1))
	fr.CFrame = CFrame.new(0, 0, 0)
	local w = 9.6 -- ноги портала проходят между машиной и оборудованием бокса
	for _, x in ipairs({ -w / 2, w / 2 }) do
		rbox(base, Vector3.new(0.7, 10, 2.2), CFrame.new(x, 5, 0), Color3.fromRGB(30, 120, 220), M.SmoothPlastic, 0.34, nil, "vert")
		rbox(base, Vector3.new(0.85, 0.6, 2.6), CFrame.new(x, 0.3, 0), C.dark, M.SmoothPlastic, 0.28)
		P(base, Vector3.new(0.15, 9, 0.3), CFrame.new(x - math.sign(x) * 0.36, 5, -1.15), Color3.fromRGB(120, 240, 255), M.Neon)
	end
	rbox(base, Vector3.new(w + 1, 1.5, 2.5), CFrame.new(0, 10.4, 0), Color3.fromRGB(30, 120, 220), M.SmoothPlastic, 0.6)
	local sign = Parts.plate(base, Vector3.new(6.6, 1, 0.14), CFrame.new(0, 10.4, -1.25), C.white, M.SmoothPlastic, 0.48)
	Parts.text(sign, Enum.NormalId.Front, "AUTO WASH", Color3.fromRGB(30, 120, 220))
	-- верхняя щётка и боковые
	cylX(base, w - 1.4, 1.6, CFrame.new(0, 8.6, 0), Color3.fromRGB(40, 150, 240), M.Fabric, { Name = "Roller" })
	for _, x in ipairs({ -w / 2 + 1.1, w / 2 - 1.1 }) do
		cylY(base, 7.2, 1.2, CFrame.new(x, 4.4, 0.4), Color3.fromRGB(255, 70, 150), M.Fabric, { Name = "Roller" })
	end
	-- дуга форсунок
	for i = 0, 6 do
		local a = math.rad(-90 + i * 30)
		P(base, Vector3.new(0.3, 0.3, 0.3), CFrame.new(math.sin(a) * (w / 2 - 0.8), 5 + math.cos(a) * 4.6, -1), C.steel, M.Metal)
	end
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 9.6, -1)
	att.Parent = fr
	local e = Instance.new("ParticleEmitter")
	e.Name = "Spray"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	e.Transparency = NumberSequence.new(0.4, 1)
	e.Size = NumberSequence.new(1, 3)
	e.Lifetime = NumberRange.new(0.5, 0.8)
	e.Speed = NumberRange.new(10, 14)
	e.SpreadAngle = Vector2.new(60, 10)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = 0
	e.Parent = att
	-- рельсы по бокам
	for _, x in ipairs({ -w / 2, w / 2 }) do
		P(m, Vector3.new(0.5, 0.2, 24), CFrame.new(x, 0.1, 0), C.steel, M.DiamondPlate, { CanCollide = false })
	end
	root.CFrame = CFrame.new()
	m.PrimaryPart = root
	return m
end

-- Коробка доставки: ровно по размеру рук персонажа. BOX_H — высота.
ItemModels.BOX_H = 1.7
function ItemModels.box(title: string, supply: boolean?): Model
	local m, root = new("Box")
	local w, h = 2, ItemModels.BOX_H
	root.Size = Vector3.new(w, h, w)
	root.CFrame = CFrame.new(0, h / 2, 0)
	local mid = CFrame.new(0, h / 2, 0)
	local color = supply and Color3.fromRGB(110, 180, 235) or C.card
	local tape = supply and C.white or Color3.fromRGB(238, 208, 145)
	local dark = Color3.fromRGB(60, 40, 20)
	local soft = { CanCollide = false, CastShadow = false }
	rbox(m, Vector3.new(w, h, w), mid, color, M.SmoothPlastic, 0.16, { Name = "Body" })
	-- лента через верх и по бокам
	rbox(m, Vector3.new(0.42, h + 0.04, w + 0.04), mid, tape, M.SmoothPlastic, 0.16, table.clone(soft))
	-- этикетки спереди и сзади, значок сверху
	for side = -1, 1, 2 do
		local face = Parts.plate(m, Vector3.new(1.5, 0.8, 0.05), mid * CFrame.Angles(0, side > 0 and math.pi or 0, 0) * CFrame.new(0, -0.1, -w / 2 - 0.03), C.white, M.SmoothPlastic, 0.15, table.clone(soft))
		Parts.text(face, Enum.NormalId.Front, title, dark)
	end
	local top = P(m, Vector3.new(1.1, 0.02, 1.1), CFrame.new(0, h + 0.05, 0), C.white, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	Parts.text(top, Enum.NormalId.Top, supply and "💧" or "📦", C.dark)
	m.PrimaryPart = root
	return m
end

function ItemModels.build(id: string): Model
	local m, root = new(id)
	local b = builders[id]
	if b then
		b(m)
	else
		P(m, Vector3.new(2, 2, 2), CFrame.new(0, 1, 0), C.steel)
	end
	-- опора — по центру на земле
	root.CFrame = CFrame.new()
	return m
end

return ItemModels
