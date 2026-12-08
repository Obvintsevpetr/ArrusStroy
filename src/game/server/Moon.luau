-- Луна и ракета гномов.
-- • Луна далеко на юге: лунная площадка с пылью (60 квадратов), база-купол, совок с контейнером,
--   жёлтый круг для сдачи пыли и ракета «домой».
-- • В логове после прохождения финальной миссии игрок получает снежную пушку и прогоняет гномов
--   (без крови — гномы с хлопком превращаются в снежинки). Потом раскрывается капсула с ракетой.
-- • Ракета везёт до 4 игроков: первый садится — пошёл отсчёт, друзья успевают сесть, затем полёт 30 с.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Lang = require(Shared.Lang)
local Remotes = require(Shared.Remotes)
local Builder = require(Shared.Builder)
local RocketModel = require(Shared.RocketModel)

local Moon = {}

-- задаёт сервер игры
Moon.onSell = nil :: ((Player, number) -> number)?
Moon.onCoins = nil :: ((Player, number) -> ())?
Moon.onGnomesDone = nil :: (() -> ())?
Moon.notify = nil :: ((Player?, string) -> ())?
Moon.onUpgrade = nil :: ((Player) -> ())?

local GRAY = Color3.fromRGB(150, 150, 156)
local DARK = Color3.fromRGB(95, 95, 102)

local folder: Folder
local lairFolder: Instance
local gunEvent = Remotes.event("SnowGun")
local rocketFunc = Remotes.func("Rocket")

local function P(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local props: { [string]: any } = { Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic, Parent = parent }
	if extra then
		for k, v in pairs(extra) do
			props[k] = v
		end
	end
	return Util.part(props)
end

local function notify(player: Player?, text: string)
	if Moon.notify then
		Moon.notify(player, text)
	end
end

local function prompt(parent: Instance, name: string, action: string, object: string, hold: number?): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.Name = name
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = hold or 0.3
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr.Parent = parent
	return pr
end

-- ---------------- Луна ----------------
local function buildMoon()
	local m = Instance.new("Folder")
	m.Name = "Moon"
	m.Parent = folder
	local c = Config.MOON_C
	local top = c.Y + Config.FLOOR - 0.05

	-- лунный шар и ровная площадка на нём
	P(m, Vector3.new(Config.MOON_BALL, Config.MOON_BALL, Config.MOON_BALL), CFrame.new(c.X, top - Config.MOON_BALL / 2 - 2, c.Z), GRAY, Enum.Material.Slate, { Shape = Enum.PartType.Ball, Name = "MoonBall" })
	P(m, Vector3.new(8, Config.MOON_R * 2 + 30, Config.MOON_R * 2 + 30), CFrame.new(c.X, top - 4, c.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(135, 135, 142), Enum.Material.Slate, { Shape = Enum.PartType.Cylinder, Name = "MoonGround" })
	-- метка для «луны в небе» у игроков
	P(m, Vector3.new(1, 1, 1), CFrame.new(c), GRAY, nil, { Name = "MoonMarker", Transparency = 1, CanCollide = false, CanQuery = false })

	-- невидимая стена по краю (низкая гравитация — прыжки высокие)
	local n = 48
	local R = Config.MOON_R + 8
	local seg = 2 * math.pi * R / n + 2
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * R, 60, math.sin(a) * R)
		P(m, Vector3.new(seg, 120, 2), CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)), GRAY, nil, { Name = "MoonWall", Transparency = 1, CanQuery = false, CastShadow = false })
	end

	-- кратеры и камни за краем пыльного поля
	local rng = Random.new(77)
	for _, cr in ipairs({ { -145, 40, 26 }, { 140, -70, 30 }, { 128, 92, 20 }, { -132, -84, 24 }, { 40, 120, 16 }, { -60, -150, 18 } }) do
		local cp = c + Vector3.new(cr[1], 0, cr[2])
		local r = cr[3]
		Builder.disc(m, cp, r * 2, 1, top + 0.02, Color3.fromRGB(105, 105, 112), Enum.Material.Slate)
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			local s = rng:NextNumber(3, 6)
			P(m, Vector3.new(s, s * 0.6, s), CFrame.new(cp + Vector3.new(math.cos(a) * r, 0.6, math.sin(a) * r)) * CFrame.Angles(0, a, 0), GRAY, Enum.Material.Slate, { Shape = Enum.PartType.Ball })
		end
	end
	for _ = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(125, Config.MOON_R - 6)
		local s = rng:NextNumber(2, 7)
		P(m, Vector3.new(s, s * 0.7, s * 1.2), CFrame.new(c + Vector3.new(math.cos(a) * r, s * 0.25, math.sin(a) * r)) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), 0), DARK, Enum.Material.Slate, { Shape = Enum.PartType.Ball })
	end

	-- флаг курорта
	local flagPos = c + Vector3.new(70, 0, 22)
	P(m, Vector3.new(0.5, 14, 0.5), CFrame.new(flagPos + Vector3.new(0, 7, 0)), Color3.fromRGB(220, 220, 225), Enum.Material.Metal)
	Builder.sign(m, CFrame.new(flagPos + Vector3.new(3.4, 12, 0)), Vector2.new(6.4, 3.6), "❄ Курорт", nil, Color3.fromRGB(200, 30, 40))

	-- база-купол
	local dome = Config.MOON_DOME_POS
	Builder.disc(m, dome, 46, 1, top + 0.3, Color3.fromRGB(200, 205, 215), Enum.Material.Metal)
	P(m, Vector3.new(44, 44, 44), CFrame.new(dome + Vector3.new(0, 0.5, 0)), Color3.fromRGB(170, 220, 255), Enum.Material.Glass, { Shape = Enum.PartType.Ball, Transparency = 0.65, CanCollide = false, CanQuery = false })
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local lamp = P(m, Vector3.new(1, 1, 1), CFrame.new(dome + Vector3.new(math.cos(a) * 16, 1.2, math.sin(a) * 16)), Color3.fromRGB(255, 220, 140), Enum.Material.Neon, { Shape = Enum.PartType.Ball })
		Util.new("PointLight", { Range = 18, Brightness = 1.2, Color = Color3.fromRGB(255, 220, 160), Parent = lamp })
	end
	local hub = P(m, Vector3.new(1, 1, 1), CFrame.new(dome + Vector3.new(0, 12, 0)), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	Builder.billboard(hub, "🌙 ЛУННАЯ БАЗА", UDim2.fromOffset(300, 50), Vector3.new(0, 0, 0), Color3.fromRGB(255, 230, 150))

	-- совок и контейнер — бесплатно
	local tp = Config.MOON_TOOL_POS
	P(m, Vector3.new(7, 3, 3.4), CFrame.new(tp + Vector3.new(0, 1.5, 0)), Color3.fromRGB(210, 215, 225), Enum.Material.Metal)
	P(m, Vector3.new(0.3, 0.3, 3.4), CFrame.new(tp + Vector3.new(-1.4, 3.3, 0)) * CFrame.Angles(0, math.rad(30), 0), Color3.fromRGB(200, 200, 210), Enum.Material.Metal)
	P(m, Vector3.new(1.2, 0.15, 1.1), CFrame.new(tp + Vector3.new(-0.5, 3.2, -1.4)) * CFrame.Angles(0, math.rad(30), 0), Color3.fromRGB(120, 200, 255), Enum.Material.Neon)
	P(m, Vector3.new(1.8, 1.6, 1.8), CFrame.new(tp + Vector3.new(1.8, 3.8, 0)), Color3.fromRGB(240, 200, 80), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	local stand = P(m, Vector3.new(1, 1, 1), CFrame.new(tp + Vector3.new(0, 3.6, 0)), Color3.new(1, 1, 1), nil, { Name = "MoonToolStand", Transparency = 1, CanCollide = false })
	Builder.billboard(stand, "🧹 Лунный совок и контейнер", UDim2.fromOffset(300, 40), Vector3.new(0, 4.6, 0), Color3.fromRGB(200, 235, 255))
	local toolPrompt = prompt(stand, "MoonToolPrompt", "Взять совок", "Совок и контейнер — бесплатно")

	-- лавка улучшений: щётки и контейнеры получше
	local up = Config.MOON_C + Vector3.new(52, 0, 44)
	P(m, Vector3.new(9, 3.2, 4), CFrame.new(up + Vector3.new(0, 1.6, 0)), Color3.fromRGB(90, 70, 140), Enum.Material.Metal)
	P(m, Vector3.new(9.4, 0.4, 4.4), CFrame.new(up + Vector3.new(0, 3.4, 0)), Color3.fromRGB(255, 210, 90), Enum.Material.Neon)
	for k = -1, 1, 2 do
		P(m, Vector3.new(0.4, 6, 0.4), CFrame.new(up + Vector3.new(k * 4.3, 6.4, 1.8)), Color3.fromRGB(200, 200, 215), Enum.Material.Metal)
	end
	P(m, Vector3.new(9.6, 0.5, 5), CFrame.new(up + Vector3.new(0, 9.5, 0.6)) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(120, 90, 200), Enum.Material.SmoothPlastic)
	local upScoop = P(m, Vector3.new(1, 1, 1), CFrame.new(up + Vector3.new(-2.3, 4, 0)), Color3.new(1, 1, 1), nil, { Name = "MoonUpScoop", Transparency = 1, CanCollide = false })
	local upBag = P(m, Vector3.new(1, 1, 1), CFrame.new(up + Vector3.new(2.3, 4, 0)), Color3.new(1, 1, 1), nil, { Name = "MoonUpBag", Transparency = 1, CanCollide = false })
	P(m, Vector3.new(0.3, 0.3, 3), CFrame.new(up + Vector3.new(-2.3, 4.2, 0)) * CFrame.Angles(0, math.rad(25), 0), Color3.fromRGB(220, 220, 235), Enum.Material.Metal)
	P(m, Vector3.new(1.6, 0.2, 1.2), CFrame.new(up + Vector3.new(-1.7, 4.1, -1.3)) * CFrame.Angles(0, math.rad(25), 0), Color3.fromRGB(255, 120, 220), Enum.Material.Neon)
	P(m, Vector3.new(2.4, 2.2, 2.4), CFrame.new(up + Vector3.new(2.3, 4.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 230, 255), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder })
	Builder.billboard(upScoop, "⭐ Улучшения для Луны", UDim2.fromOffset(300, 40), Vector3.new(2.3, 7.5, 0), Color3.fromRGB(255, 220, 140))
	local scoopPrompt = prompt(upScoop, "MoonUpScoopPrompt", "Улучшить щётку", "Лунная щётка", 0.5)
	local bagPrompt = prompt(upBag, "MoonUpBagPrompt", "Улучшить контейнер", "Лунный контейнер", 0.5)
	scoopPrompt.MaxActivationDistance = 8
	bagPrompt.MaxActivationDistance = 8

	-- жёлтый круг: сдать пыль
	local sp = Config.MOON_SELL_POS
	local pad = Builder.disc(m, sp, 14, 0.4, top + 0.2, Color3.fromRGB(255, 210, 70), Enum.Material.Neon)
	pad.Name = "MoonSellPad"
	Builder.billboard(pad, "🌙 Сдай лунную пыль", UDim2.fromOffset(280, 40), Vector3.new(0, 6, 0), Color3.fromRGB(255, 230, 150))

	return m, toolPrompt, scoopPrompt, bagPrompt
end

-- Подсказка на Земле: телескоп на базе смотрит на Луну
local function buildTelescope()
	local pos = Vector3.new(30, 0, -36)
	local look = (Config.MOON_C - pos)
	local m = Builder.model("Telescope", folder)
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		P(m, Vector3.new(0.4, 5, 0.4), CFrame.new(pos + Vector3.new(math.cos(a) * 1.1, 2.3, math.sin(a) * 1.1)) * CFrame.Angles(math.cos(a) * 0.25, 0, -math.sin(a) * 0.25), Color3.fromRGB(80, 60, 45), Enum.Material.Wood)
	end
	local head = CFrame.lookAt(pos + Vector3.new(0, 5, 0), pos + Vector3.new(0, 5, 0) + look.Unit)
	P(m, Vector3.new(1.3, 1.3, 6), head * CFrame.new(0, 0, -0.8), Color3.fromRGB(40, 70, 140), Enum.Material.Metal)
	P(m, Vector3.new(1.7, 1.7, 0.6), head * CFrame.new(0, 0, -3.9), Color3.fromRGB(240, 200, 80), Enum.Material.Metal)
	Builder.sign(m, CFrame.lookAt(pos + Vector3.new(0, 3.4, 3), pos + Vector3.new(0, 3.4, 10)), Vector2.new(13, 3.2), "🔭 Видишь Луну на юге? Долети на своих санях (~3 мин) или на ракете гномов из логова!", nil, Color3.fromRGB(30, 40, 90))
end

-- ---------------- Капсула с ракетой в логове ----------------
local capsule: { petals: { BasePart }, cap: BasePart?, rocket: Model?, prompt: ProximityPrompt? } = { petals = {} }
local petalCF = RocketModel.petalCF

local function buildCapsule()
	local base = CFrame.new(Config.ROCKET_LAIR)
	local m = Builder.model("RocketCapsule", lairFolder)
	Builder.disc(m, Config.ROCKET_LAIR, 24, 1, Config.ROCKET_LAIR.Y + 1, Color3.fromRGB(70, 60, 90), Enum.Material.Metal)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local hinge = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 1, -8.6)
		local petal = P(m, Vector3.new(9.9, 34, 0.8), petalCF(hinge, 0), k % 2 == 0 and Color3.fromRGB(90, 40, 120) or Color3.fromRGB(60, 30, 90), Enum.Material.Metal)
		petal.Name = "Petal"
		petal:SetAttribute("Hinge", hinge)
		local stripe = P(m, Vector3.new(0.6, 30, 0.2), petalCF(hinge, 0) * CFrame.new(0, 0, -0.5), Color3.fromRGB(255, 200, 70), Enum.Material.Neon, { CanCollide = false })
		stripe.Name = "Stripe"
		stripe:SetAttribute("Hinge", hinge)
		table.insert(capsule.petals, petal)
		table.insert(capsule.petals, stripe)
	end
	local cap = P(m, Vector3.new(7, 7, 7), base * CFrame.new(0, 35, 0), Color3.fromRGB(255, 200, 70), Enum.Material.Neon, { Shape = Enum.PartType.Ball })
	cap.Name = "CapsuleCap"
	capsule.cap = cap
	Builder.sign(m, base * CFrame.new(0, 4, -13) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(12, 2), "🔒 Секретный ангар гномов", nil, Color3.fromRGB(60, 20, 70))

	local rocket = RocketModel.build("LairRocket")
	rocket:PivotTo(base * CFrame.new(0, 1, 0))
	rocket.Parent = lairFolder
	capsule.rocket = rocket
	local pr = prompt(rocket:FindFirstChild("Body") :: BasePart, "RocketPrompt", "Сесть в ракету", "🚀 На Луну")
	pr:SetAttribute("Pad", "lair")
	pr.Enabled = false
	capsule.prompt = pr
end

local function openCapsule(instant: boolean)
	workspace:SetAttribute("CapsuleOpenT", instant and 1 or workspace:GetServerTimeNow())
	local function final()
		for _, p in ipairs(capsule.petals) do
			local hinge = p:GetAttribute("Hinge")
			if typeof(hinge) == "CFrame" then
				local cf = petalCF(hinge, 1)
				p.CFrame = p.Name == "Stripe" and cf * CFrame.new(0, 0, -0.5) or cf
			end
			p.CanCollide = false
		end
		if capsule.cap then
			capsule.cap.Transparency = 1
			capsule.cap.CanCollide = false
		end
		if capsule.prompt then
			capsule.prompt.Enabled = true
		end
	end
	if instant then
		final()
	else
		for _, p in ipairs(capsule.petals) do
			p.CanCollide = false
		end
		task.delay(4.5, final)
	end
end

-- ---------------- Охота на гномов ----------------
local function gnomes(): { Model }
	local out = {}
	for _, m in ipairs(lairFolder:GetChildren()) do
		if m:IsA("Model") and m.Name == "Gnome" then
			table.insert(out, m)
		end
	end
	return out
end

local function removeGuns(player: Player)
	for _, container in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		if container then
			for _, t in ipairs(container:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("SnowGun") then
					t:Destroy()
				end
			end
		end
	end
end

local function hasTool(player: Player, attr: string): Tool?
	for _, container in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		if container then
			for _, t in ipairs(container:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute(attr) then
					return t
				end
			end
		end
	end
	return nil
end

local function makeGun(player: Player): Tool
	local tool = Instance.new("Tool")
	tool.Name = Lang.t("Снежная пушка", player)
	tool.ToolTip = Lang.t("Прогони гномов из логова — без крови, только снег!", player)
	tool.CanBeDropped = false
	tool.Grip = CFrame.new(0, -0.2, 0.6)
	tool:SetAttribute("SnowGun", true)
	local handle = Util.part({ Name = "Handle", Anchored = false, CanCollide = false, Massless = true, Size = Vector3.new(0.6, 1.2, 1.4), Color = Color3.fromRGB(60, 120, 200), Material = Enum.Material.SmoothPlastic })
	handle.Parent = tool
	local function add(size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?)
		local p = Util.part({ Anchored = false, CanCollide = false, Massless = true, Size = size, Color = color, Material = mat or Enum.Material.SmoothPlastic, Shape = shape or Enum.PartType.Block })
		p.CFrame = handle.CFrame * offset
		p.Parent = tool
		Util.new("WeldConstraint", { Part0 = handle, Part1 = p, Parent = p })
		return p
	end
	add(Vector3.new(0.9, 0.9, 3.2), CFrame.new(0, 0.7, -1.2), Color3.fromRGB(235, 240, 250))
	local muzzle = add(Vector3.new(0.6, 1, 1), CFrame.new(0, 0.7, -2.9) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(120, 210, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
	muzzle.Name = "Muzzle"
	add(Vector3.new(1, 1, 1), CFrame.new(0, 1.5, -0.4), Color3.fromRGB(240, 248, 255), Enum.Material.Snow, Enum.PartType.Ball)
	return tool
end

local gunCooldown: { [Player]: number } = {}

function Moon.gnomesDone(instant: boolean)
	if workspace:GetAttribute("GnomesDone") then
		return
	end
	workspace:SetAttribute("GnomesDone", true)
	for _, g in ipairs(gnomes()) do
		g:Destroy()
	end
	for _, p in ipairs(Players:GetPlayers()) do
		removeGuns(p)
	end
	openCapsule(instant)
	if not instant then
		gunEvent:FireAllClients("capsule", Config.ROCKET_LAIR)
		notify(nil, "🚀 Все гномы прогнаны! Ангар раскрылся — садись в ракету и лети на Луну!")
		if Moon.onGnomesDone then
			Moon.onGnomesDone()
		end
	end
end

local function onGun(player: Player, gnome: any, hitPos: any)
	if typeof(hitPos) ~= "Vector3" or typeof(gnome) ~= "Instance" or not gnome:IsA("Model") or gnome.Name ~= "Gnome" or gnome.Parent ~= lairFolder then
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool or not tool:GetAttribute("SnowGun") then
		return
	end
	local now = os.clock()
	if now - (gunCooldown[player] or 0) < 0.22 then
		return
	end
	gunCooldown[player] = now
	local root = Util.getRoot(player)
	local pivot = gnome:GetPivot().Position
	if not root or (root.Position - pivot).Magnitude > 180 then
		return
	end
	local hp = (gnome:GetAttribute("HP") or 3) - 1
	gnome:SetAttribute("HP", hp)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			gunEvent:FireClient(other, "shot", root.Position, hitPos)
		end
	end
	if hp > 0 then
		gunEvent:FireAllClients("hit", pivot + Vector3.new(0, 3, 0))
		return
	end
	gunEvent:FireAllClients("poof", pivot + Vector3.new(0, 3, 0))
	gnome:Destroy()
	if Moon.onCoins then
		Moon.onCoins(player, 50)
	end
	local left = #gnomes()
	workspace:SetAttribute("GnomesLeft", left)
	if left == 0 then
		Moon.gnomesDone(false)
	else
		notify(player, ("❄ Пуф! Гном прогнан (+50 монет). Осталось: %d"):format(left))
	end
end

-- ---------------- Полёт ракеты ----------------
type Pad = { key: string, pos: Vector3, dest: string, seats: { [number]: Player }, launchAt: number? }
local pads: { [string]: Pad } = {}
local flying = false

local function leaveSeat(player: Player)
	for _, pad in pairs(pads) do
		for i, p in pairs(pad.seats) do
			if p == player then
				pad.seats[i] = nil
			end
		end
	end
end

local function launch(pad: Pad)
	pad.launchAt = nil
	workspace:SetAttribute("RocketLaunch_" .. pad.key, nil)
	local riders = {}
	for _, p in pairs(pad.seats) do
		if p.Parent and p:GetAttribute("Flying") == "rocketwait" then
			table.insert(riders, p)
		end
	end
	if #riders == 0 or flying then
		table.clear(pad.seats)
		return
	end
	flying = true
	local t0 = workspace:GetServerTimeNow()
	workspace:SetAttribute("RocketFrom", pad.key)
	workspace:SetAttribute("RocketT", t0)
	for _, p in ipairs(riders) do
		p:SetAttribute("FlyT", t0)
		p:SetAttribute("Flying", "rocket")
	end
	task.delay(Config.ROCKET_T, function()
		local dest = pads[pad.dest]
		for _, p in ipairs(riders) do
			if p.Parent and p:GetAttribute("Flying") == "rocket" then
				p:SetAttribute("Flying", nil)
				local character = p.Character
				if character then
					local i = table.find(riders, p) or 1
					character:PivotTo(CFrame.new(dest.pos + Vector3.new(12, 4, (i - 2.5) * 3)))
				end
			end
		end
		table.clear(pad.seats)
		workspace:SetAttribute("RocketT", nil)
		workspace:SetAttribute("RocketFrom", nil)
		flying = false
	end)
end

local function onRocket(player: Player, action: any, key: any): (boolean, string)
	if action ~= "board" or type(key) ~= "string" or not pads[key] then
		return false, ""
	end
	local pad = pads[key]
	if workspace:GetAttribute("StoryLock") or workspace:GetAttribute("Victory") then
		return false, ""
	end
	if key == "lair" and not workspace:GetAttribute("GnomesDone") then
		return false, Lang.t("🔒 Сначала прогони гномов из логова", player)
	end
	if player:GetAttribute("Flying") then
		return false, Lang.t("Ты уже в полёте", player)
	end
	if flying then
		return false, Lang.t("🚀 Ракета сейчас в полёте — подожди немного", player)
	end
	local root = Util.getRoot(player)
	if not root or (root.Position - pad.pos).Magnitude > 24 then
		return false, Lang.t("Подойди к ракете", player)
	end
	local idx
	for i = 1, #RocketModel.SEATS do
		local p = pad.seats[i]
		if not p or not p.Parent then
			idx = i
			break
		end
	end
	if not idx then
		return false, Lang.t("В ракете все места заняты", player)
	end
	pad.seats[idx] = player
	player:SetAttribute("Seat", idx)
	player:SetAttribute("RocketPad", key)
	player:SetAttribute("Flying", "rocketwait")
	if not pad.launchAt then
		pad.launchAt = workspace:GetServerTimeNow() + Config.ROCKET_WAIT
		workspace:SetAttribute("RocketLaunch_" .. key, pad.launchAt)
		task.delay(Config.ROCKET_WAIT, function()
			launch(pad)
		end)
	end
	return true, key == "lair" and Lang.t("🚀 Ты в ракете! Скоро старт — зови друзей!", player) or Lang.t("🚀 Ты в ракете! Скоро летим домой", player)
end

-- ---------------- Старт ----------------
-- Небесная Луна встаёт ровно туда, где летит наша Луна: подбираем время ночи и широту
local function alignSkyMoon()
	local Lighting = game:GetService("Lighting")
	local want = Config.MOON_C.Unit
	local bestT, bestL, bestD = Lighting.ClockTime, Lighting.GeographicLatitude, -2
	for lat = -89, 89, 1 do
		Lighting.GeographicLatitude = lat
		for step = 0, 96 do
			Lighting.ClockTime = (20 + step * 0.1) % 24
			if Lighting:GetSunDirection().Y < -0.25 then
				local d = Lighting:GetMoonDirection():Dot(want)
				if d > bestD then
					bestT, bestL, bestD = Lighting.ClockTime, lat, d
				end
			end
		end
	end
	Lighting.GeographicLatitude = bestL
	Lighting.ClockTime = bestT
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.CelestialBodiesShown = true
		sky.MoonAngularSize = 10
	end
end

function Moon.start(mapFolder: Instance, lair: Instance)
	folder = Instance.new("Folder")
	folder.Name = "MoonWorld"
	folder.Parent = mapFolder
	task.spawn(alignSkyMoon)
	lairFolder = lair
	local moonFolder, toolPrompt, scoopPrompt, bagPrompt = buildMoon()
	buildTelescope()
	buildCapsule()

	-- ракета на Луне: домой, в логово
	local moonRocket = RocketModel.build("MoonPadRocket")
	Builder.disc(moonFolder, Config.MOON_PAD, 22, 1, Config.MOON_PAD.Y + Config.FLOOR + 0.8, Color3.fromRGB(90, 92, 100), Enum.Material.Concrete)
	moonRocket:PivotTo(CFrame.new(Config.MOON_PAD + Vector3.new(0, Config.FLOOR + 0.8, 0)))
	moonRocket.Parent = moonFolder
	local body = moonRocket:FindFirstChild("Body") :: BasePart
	local pr = prompt(body, "RocketPrompt", "Сесть в ракету", "🚀 Домой, в логово")
	pr:SetAttribute("Pad", "moon")
	Builder.billboard(body, "🚀 РАКЕТА ДОМОЙ", UDim2.fromOffset(260, 44), Vector3.new(0, 20, 0), Color3.fromRGB(255, 220, 120))

	pads.lair = { key = "lair", pos = Config.ROCKET_LAIR + Vector3.new(0, 1, 0), dest = "moon", seats = {} }
	pads.moon = { key = "moon", pos = Config.MOON_PAD + Vector3.new(0, Config.FLOOR + 0.8, 0), dest = "lair", seats = {} }
	rocketFunc.OnServerInvoke = onRocket
	gunEvent.OnServerEvent:Connect(onGun)
	workspace:SetAttribute("GnomesLeft", #gnomes())

	-- совок и контейнер
	-- лунный инструмент: размер щётки и цвет зависят от уровня
	local TIER_COLORS = {
		Color3.fromRGB(120, 200, 255),
		Color3.fromRGB(140, 255, 170),
		Color3.fromRGB(255, 220, 90),
		Color3.fromRGB(255, 120, 220),
		Color3.fromRGB(190, 130, 255),
	}
	local function makeScoop(player: Player): Tool
		local lv = math.clamp(player:GetAttribute("MoonScoopLv") or 1, 1, #Config.MoonScoops)
		local sc, bag = Config.moonScoop(player), Config.moonBag(player)
		local tool = Instance.new("Tool")
		tool.Name = Lang.t(sc.Name, player)
		tool.ToolTip = Lang.t("Чистит лунную пыль", player) .. (" · 🧺 %d"):format(bag.Cap)
		tool.CanBeDropped = false
		tool.Grip = CFrame.new(0, 0, -1) * CFrame.Angles(math.rad(-20), 0, 0)
		tool:SetAttribute("MoonScoop", lv)
		local handle = Util.part({ Name = "Handle", Anchored = false, CanCollide = false, Massless = true, Size = Vector3.new(0.25, 0.25, 3.2), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Metal })
		handle.Parent = tool
		local w = math.min(1.2 + lv * 0.35, 3)
		local blade = Util.part({ Anchored = false, CanCollide = false, Massless = true, Size = Vector3.new(w, 0.12, 1.2), Color = TIER_COLORS[lv] or TIER_COLORS[1], Material = Enum.Material.Neon })
		blade.CFrame = handle.CFrame * CFrame.new(0, -0.1, 2.1)
		blade.Parent = tool
		Util.new("WeldConstraint", { Part0 = handle, Part1 = blade, Parent = blade })
		if lv >= 3 then
			Util.new("Sparkles", { SparkleColor = TIER_COLORS[lv], Parent = blade })
		end
		return tool
	end
	local function giveScoop(player: Player)
		local old = hasTool(player, "MoonScoop")
		local equipped = old ~= nil and old.Parent == player.Character
		if old then
			old:Destroy()
		end
		local tool = makeScoop(player)
		tool.Parent = player:FindFirstChildOfClass("Backpack")
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and (equipped or not old) then
			humanoid:EquipTool(tool)
		end
	end

	toolPrompt.Triggered:Connect(function(player)
		if hasTool(player, "MoonScoop") then
			return
		end
		giveScoop(player)
		notify(player, "🧹 Держи лунный совок! Чисти пыль и сдавай её в жёлтый круг")
	end)

	-- покупка улучшений
	local function buy(player: Player, list: { any }, key: string, isScoop: boolean)
		local lv = player:GetAttribute(key) or 1
		local nxt = list[lv + 1]
		if not nxt then
			notify(player, "⭐ У тебя уже самое лучшее!")
			return
		end
		local coins = player:GetAttribute("Coins") or 0
		if coins < nxt.Price then
			notify(player, Lang.t("Не хватает монет", player) .. (": %d / %d 🪙"):format(math.floor(coins), nxt.Price))
			return
		end
		if Moon.onCoins then
			Moon.onCoins(player, -nxt.Price)
		else
			player:SetAttribute("Coins", coins - nxt.Price)
		end
		player:SetAttribute(key, lv + 1)
		if hasTool(player, "MoonScoop") then
			giveScoop(player) -- новый инструмент сразу в руках
		end
		local what = isScoop and ("%s · %.1f"):format(Lang.t(nxt.Name, player), nxt.Width) or ("%s · %d"):format(Lang.t(nxt.Name, player), nxt.Cap)
		notify(player, "✨ " .. what)
		if Moon.onUpgrade then
			Moon.onUpgrade(player)
		end
	end
	scoopPrompt.Triggered:Connect(function(player)
		buy(player, Config.MoonScoops, "MoonScoopLv", true)
	end)
	bagPrompt.Triggered:Connect(function(player)
		buy(player, Config.MoonBags, "MoonBagLv", false)
	end)

	local function setup(player: Player)
		player:SetAttribute("MoonDust", 0)
		player:GetAttributeChangedSignal("Flying"):Connect(function()
			local f = player:GetAttribute("Flying")
			if f ~= "rocketwait" and f ~= "rocket" then
				leaveSeat(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, p in ipairs(Players:GetPlayers()) do
		setup(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		leaveSeat(p)
		gunCooldown[p] = nil
	end)

	-- пушка в логове, продажа пыли на Луне
	task.spawn(function()
		while true do
			task.wait(0.5)
			local story = workspace:GetAttribute("StoryDone") and not workspace:GetAttribute("GnomesDone")
			for _, p in ipairs(Players:GetPlayers()) do
				local root = Util.getRoot(p)
				if root then
					local pos = root.Position
					-- пушка — в логове после прохождения финальной миссии
					local inLair = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(Config.LAIR_C.X, 0, Config.LAIR_C.Z)).Magnitude < Config.LAIR_WALL
					if story and inLair and not p:GetAttribute("Flying") and not hasTool(p, "SnowGun") then
						local backpack = p:FindFirstChildOfClass("Backpack")
						if backpack then
							makeGun(p).Parent = backpack
							notify(p, "🔫 Тебе выдана снежная пушка! Прогони хитрых гномов из логова")
						end
					end
					-- сдать пыль
					local dust = p:GetAttribute("MoonDust") or 0
					if dust >= 1 and (pos - Config.MOON_SELL_POS).Magnitude < 9 and Moon.onSell then
						p:SetAttribute("MoonDust", 0)
						Moon.onSell(p, math.floor(dust))
					end
				end
			end
		end
	end)
end

return Moon
