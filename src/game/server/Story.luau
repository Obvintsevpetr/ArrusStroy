-- Финальная миссия после уборки снега.
-- Иди к дому → сани Деда Мороза подрываются и падают у шале → выбор: остаться (грустный конец)
-- или лететь в логово → найти 3 детали → полёт к горе-логову → записка, 3 зелья, котёл →
-- полёт назад → вылечить Деда Мороза → он взлетает, огни, салют, конец игры.
-- Фаза хранится в атрибуте workspace "Story", время её начала — в "StoryT".
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Lang = require(Shared.Lang)
local Remotes = require(Shared.Remotes)
local SleighModel = require(Shared.SleighModel)
local StoryPath = require(Shared.StoryPath)
local Lair = require(script.Parent.Lair)

local Story = {}

-- задаёт сервер игры
Story.notify = nil :: ((Player?, string) -> ())?
Story.stopRides = nil :: (() -> ())? -- высадить всех из машин и саней
Story.onTragic = nil :: (() -> ())?
Story.onWin = nil :: (() -> ())?

local choiceEvent = Remotes.event("StoryChoice")
local storyFunc = Remotes.func("Story")

local mapFolder: Instance
local folder: Folder
local phase: string? = nil
local lair: Lair.LairInfo? = nil
local prompts: { { prompt: ProximityPrompt, phases: { [string]: boolean } } } = {}
local partSpots: { Vector3 } = {}

local function notify(player: Player?, text: string)
	if Story.notify then
		Story.notify(player, text)
	end
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function refreshPrompts()
	for _, p in ipairs(prompts) do
		if p.prompt.Parent then
			p.prompt.Enabled = phase ~= nil and p.phases[phase] == true
		end
	end
end

local function setPhase(p: string)
	phase = p
	workspace:SetAttribute("StoryT", now())
	workspace:SetAttribute("Story", p)
	-- в сценах и полётах машины и свои сани недоступны
	workspace:SetAttribute("StoryLock", p ~= "gohome" and p ~= "wreck" and p ~= "parts" and p ~= "ready" and p ~= "lair" and p ~= "mixed" and p ~= "heal" and p ~= "done")
	refreshPrompts()
end

local function prompt(parent: Instance, action: string, object: string, phases: { string }, onTrigger: (Player) -> (), hold: number?): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = hold or 0.4
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Default
	pr.Parent = parent
	local set = {}
	for _, ph in ipairs(phases) do
		set[ph] = true
	end
	table.insert(prompts, { prompt = pr, phases = set })
	pr.Enabled = phase ~= nil and set[phase] == true
	pr.Triggered:Connect(onTrigger)
	return pr
end

local function anchorAll(m: Instance)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
end

local function sortedPlayers(): { Player }
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		return a.UserId < b.UserId
	end)
	return list
end

-- Поставить всех игроков рядом с точкой
local function placePlayers(center: Vector3, facing: Vector3)
	for i, p in ipairs(sortedPlayers()) do
		local character = p.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and humanoid then
			humanoid.PlatformStand = false
			local a = (i - 1) * 1.1
			local pos = center + Vector3.new(math.cos(a) * 6, 4, math.sin(a) * 6)
			character:PivotTo(CFrame.lookAt(pos, Vector3.new(facing.X, pos.Y, facing.Z)))
		end
	end
end

local function clearNamed(name: string)
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- ---------------- Разбитые сани и Дед Мороз ----------------
local function buildSantaBody(): Model
	local m = Instance.new("Model")
	m.Name = "SantaBody"
	local base = CFrame.new(Config.SANTA_BODY + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.rad(-20), 0)
	local function P(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
		return Util.part({ Size = size, CFrame = base * cf, Color = color, Material = mat or Enum.Material.Fabric, Shape = shape or Enum.PartType.Block, CanCollide = false, Parent = m })
	end
	local red, white = Color3.fromRGB(200, 30, 40), Color3.fromRGB(245, 245, 250)
	-- лежит на спине: тело вдоль Z
	local body = P(Vector3.new(3, 2.2, 4), CFrame.new(0, 0, 0), red)
	body.Name = "Body"
	P(Vector3.new(3.1, 2.3, 0.5), CFrame.new(0, 0, 0.6), Color3.fromRGB(40, 30, 30), Enum.Material.Leather)
	P(Vector3.new(2, 2, 2), CFrame.new(0, 0.2, -3), Color3.fromRGB(240, 200, 170), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	P(Vector3.new(2, 1.2, 1.8), CFrame.new(0, 1, -2.7), white) -- борода вверх
	P(Vector3.new(1.6, 1.4, 1.6), CFrame.new(1.6, -0.4, -4.4) * CFrame.Angles(0, 0, math.rad(70)), red) -- слетевшая шапка
	P(Vector3.new(0.7, 0.7, 0.7), CFrame.new(2.4, -0.6, -5), white, nil, Enum.PartType.Ball)
	for _, x in ipairs({ -0.8, 0.8 }) do
		P(Vector3.new(1, 1, 3), CFrame.new(x, -0.3, 3.4), red)
		P(Vector3.new(1.1, 1.1, 1), CFrame.new(x, -0.3, 5.2), Color3.fromRGB(30, 30, 30), Enum.Material.Leather)
	end
	for _, x in ipairs({ -2, 2 }) do
		P(Vector3.new(0.9, 0.9, 3), CFrame.new(x, -0.3, -0.6) * CFrame.Angles(0, x > 0 and 0.4 or -0.4, 0), red)
	end
	-- звёздочки над головой
	local stars = Util.part({ Size = Vector3.new(1, 1, 1), CFrame = base * CFrame.new(0, 3, -3), Transparency = 1, CanCollide = false, Parent = m })
	Util.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 230, 120)),
		LightEmission = 1,
		Size = NumberSequence.new(0.6),
		Lifetime = NumberRange.new(1, 1.5),
		Rate = 4,
		Speed = NumberRange.new(0.5, 1),
		Parent = stars,
	})
	m.PrimaryPart = body
	m.Parent = folder
	prompt(body, "Вылечить Деда Мороза", "Волшебное зелье 🧪", { "heal" }, function(player)
		if phase == "heal" then
			Story.finale(player)
		end
	end, 1)
	return m
end

local function buildWreck()
	clearNamed("Wreck")
	local m = SleighModel.build({ santa = false, deer = false, name = "Wreck" })
	m:PivotTo(StoryPath.wreckCFrame())
	-- погнутые детали
	local rng = Random.new(7)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d ~= m.PrimaryPart and rng:NextNumber() < 0.35 then
			d.CFrame = d.CFrame * CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.25, 0.25))
			d.Color = d.Color:Lerp(Color3.fromRGB(40, 30, 30), 0.35)
		end
	end
	anchorAll(m)
	local root = m.PrimaryPart :: BasePart
	-- дым и огонь
	local fx = Util.part({ Name = "WreckFx", Size = Vector3.new(4, 1, 6), CFrame = root.CFrame * CFrame.new(0, 1, 4), Transparency = 1, CanCollide = false, Parent = m })
	Util.new("Fire", { Size = 7, Heat = 9, Color = Color3.fromRGB(255, 120, 40), SecondaryColor = Color3.fromRGB(255, 220, 90), Parent = fx })
	Util.new("Smoke", { Color = Color3.fromRGB(70, 70, 75), Opacity = 0.35, RiseVelocity = 8, Size = 6, Parent = fx })
	Util.new("PointLight", { Range = 30, Brightness = 2, Color = Color3.fromRGB(255, 140, 60), Parent = fx })
	-- разбросанные подарки
	for k = 1, 5 do
		local a = k * 1.3
		local pos = Config.CRASH_POS + Vector3.new(math.cos(a) * (8 + k), 0.7, math.sin(a) * (8 + k))
		Util.part({ Name = "Gift", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(pos) * CFrame.Angles(k, k * 2, 0), Color = Config.Potions[(k % 3) + 1].Color, CanCollide = false, Parent = m })
	end
	m.Parent = folder
	prompt(root, "Сделать выбор", "Разбитые сани", { "wreck" }, function(player)
		if phase == "wreck" then
			choiceEvent:FireClient(player)
		end
	end, 0.3)
	prompt(root, "Взлететь", "Сани Деда Мороза", { "ready" }, function()
		if phase == "ready" then
			Story.flight("out")
		end
	end, 0.6)
end

-- Починенные сани стоят и ждут (в логове — с кнопкой полёта назад)
local function parkSleigh(name: string, cf: CFrame, withPrompt: boolean)
	clearNamed(name)
	local m = SleighModel.build({ santa = false, name = name })
	m:PivotTo(cf)
	anchorAll(m)
	m.Parent = folder
	if withPrompt then
		prompt(m.PrimaryPart :: BasePart, "Лететь к Деду Морозу", "Сани", { "mixed" }, function()
			if phase == "mixed" then
				Story.flight("back")
			end
		end, 0.6)
	end
end

-- ---------------- Детали для саней ----------------
local function groundY(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local list: { Instance } = { workspace.Terrain }
	local ground = mapFolder:FindFirstChild("Ground")
	if ground then
		table.insert(list, ground)
	end
	params.FilterDescendantsInstances = list
	local hit = workspace:Raycast(Vector3.new(x, 800, z), Vector3.new(0, -900, 0), params)
	return hit and hit.Position.Y or 0
end

local function findPartSpots()
	local c = Config.VALLEY_C
	-- 1) на севере за горами, у железной дороги
	local north
	for k = 0, 40 do
		local a = math.rad(90 + (k % 2 == 0 and 1 or -1) * math.ceil(k / 2) * 2)
		local d = Config.BORDER_R - 22
		local x, z = c.X + math.cos(a) * d, c.Z + math.sin(a) * d
		if not Config.inMountain(x, z, 6) then
			north = Vector3.new(x, 0, z)
			break
		end
	end
	-- 2) у золотой ёлки (секрет на дальнем краю долины, на востоке по компасу)
	local east = Vector3.new(-404, 0, 104)
	-- 3) на юге, у подножия гор
	local south
	for d = Config.MOUNTAIN_D, 400, -5 do
		local x, z = c.X, c.Z - d
		if not Config.inMountain(x, z, 5) then
			south = Vector3.new(x, 0, z)
			break
		end
	end
	partSpots = { north or Vector3.new(0, 0, 880), east, south or Vector3.new(0, 0, -400) }
	for i, p in ipairs(partSpots) do
		partSpots[i] = Vector3.new(p.X, groundY(p.X, p.Z), p.Z)
	end
end

local PART_COLORS = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(140, 220, 255), Color3.fromRGB(255, 225, 120) }

local function buildPart(i: number)
	local info = Config.StoryParts[i]
	local pos = partSpots[i]
	local m = Instance.new("Model")
	m.Name = "StoryPart" .. i
	local color = PART_COLORS[i]
	local base = CFrame.new(pos + Vector3.new(0, 1.6, 0))
	local main
	if i == 1 then
		-- золотой полоз-завиток
		main = Util.part({ Size = Vector3.new(0.6, 0.6, 7), CFrame = base * CFrame.Angles(0, 0.6, 0.2), Color = color, Material = Enum.Material.Metal, Parent = m })
		Util.part({ Size = Vector3.new(0.6, 2.2, 0.6), CFrame = main.CFrame * CFrame.new(0, 1, -3.4) * CFrame.Angles(math.rad(-30), 0, 0), Color = color, Material = Enum.Material.Metal, Parent = m })
	elseif i == 2 then
		-- звёздный кристалл: большой, со светящимся столбом — видно издалека
		main = Util.part({ Size = Vector3.new(3, 6.5, 3), CFrame = base * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.rad(45), 0), Color = color, Material = Enum.Material.Glass, Transparency = 0.1, Parent = m })
		for k = 0, 2 do
			local a = k * math.pi * 2 / 3
			Util.part({ Size = Vector3.new(1.6, 3.6, 1.6), CFrame = base * CFrame.new(math.cos(a) * 2.2, 1.2, math.sin(a) * 2.2) * CFrame.Angles(0, a, math.rad(-28)), Color = color, Material = Enum.Material.Neon, Parent = m })
		end
		local pillar = Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(120, 1.6, 1.6), CFrame = base * CFrame.new(0, 64, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Neon, Transparency = 0.45, CastShadow = false, Parent = m })
		pillar.Name = "LightPillar"
	else
		-- колокольчик
		main = Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = base, Color = color, Material = Enum.Material.Metal, Parent = m })
		Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 3, 3), CFrame = base * CFrame.new(0, -0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Metal, Parent = m })
		Util.part({ Size = Vector3.new(0.4, 1.2, 0.4), CFrame = base * CFrame.new(0, 1.7, 0), Color = Color3.fromRGB(200, 30, 40), Parent = m })
	end
	main.Name = "Main"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end
	Util.new("PointLight", { Range = 16, Brightness = 2, Color = color, Parent = main })
	Util.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color, Color3.new(1, 1, 1)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(1.2, 2),
		Rate = 14,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Parent = main,
	})
	m.PrimaryPart = main
	m.Parent = folder
	prompt(main, "Подобрать", info.Icon .. " " .. info.Name, { "parts" }, function(player)
		if phase ~= "parts" or not m.Parent then
			return
		end
		m:Destroy()
		local mask = workspace:GetAttribute("PartsMask") or "000"
		mask = string.sub(mask, 1, i - 1) .. "1" .. string.sub(mask, i + 1)
		workspace:SetAttribute("PartsMask", mask)
		local _, count = string.gsub(mask, "1", "")
		for _, p in ipairs(Players:GetPlayers()) do
			notify(p, Lang.t(("🔧 %s нашёл: %s (%d/3)"):format(player.DisplayName, Lang.t(info.Name, p), count), p))
		end
		if count >= 3 then
			setPhase("ready")
			notify(nil, "🛷 Все детали на месте! Беги к саням и взлетай!")
		end
	end, 0.3)
end

-- ---------------- Фазы ----------------
function Story.lairInfo(): Lair.LairInfo?
	return lair
end

function Story.isActive(): boolean
	return phase ~= nil
end

function Story.phase(): string?
	return phase
end

-- Миссия уже пройдена в этой ячейке (загрузка сохранения)
function Story.setDone()
	if phase == "done" then
		return
	end
	workspace:SetAttribute("StoryDone", true)
	setPhase("done")
end

function Story.start()
	if phase or workspace:GetAttribute("StoryDone") then
		return
	end
	if Story.stopRides then
		Story.stopRides()
	end
	workspace:SetAttribute("PartsMask", "000")
	workspace:SetAttribute("Potions", 0)
	setPhase("gohome")
	notify(nil, "🏠 Весь снег убран! Иди к дому — шале на базе")
	-- ждём, пока кто-нибудь подойдёт к дому
	task.spawn(function()
		while phase == "gohome" do
			for _, p in ipairs(Players:GetPlayers()) do
				local root = Util.getRoot(p)
				if root and (Vector3.new(root.Position.X, 0, root.Position.Z) - Config.HOUSE_POS).Magnitude < Config.HOUSE_R then
					Story.crash()
					break
				end
			end
			task.wait(0.25)
		end
	end)
end

function Story.crash()
	if phase ~= "gohome" then
		return
	end
	setPhase("crash")
	task.delay(Config.CRASH_SHAKE + Config.CRASH_FALL, function()
		buildWreck()
		buildSantaBody()
		setPhase("wreck")
	end)
end

local function choose(player: Player, choice: any): boolean
	if phase ~= "wreck" then
		return false
	end
	local root = Util.getRoot(player)
	if not root or (root.Position - Config.CRASH_POS).Magnitude > 40 then
		return false
	end
	if choice == "stay" then
		setPhase("tragic")
		task.delay(Config.TRAGIC_T, function()
			if Story.onTragic then
				Story.onTragic()
			end
		end)
		return true
	elseif choice == "go" then
		workspace:SetAttribute("StoryHero", player.UserId)
		setPhase("broken")
		if Story.stopRides then
			Story.stopRides()
		end
		task.delay(Config.BROKEN_T, function()
			if phase ~= "broken" then
				return
			end
			placePlayers(Config.CRASH_POS + Vector3.new(-8, 0, -8), Config.CRASH_POS)
			for i = 1, #Config.StoryParts do
				buildPart(i)
			end
			setPhase("parts")
			notify(nil, "🔧 Сани не взлетают! Найди 3 детали — подсказки вверху экрана")
		end)
		return true
	end
	return false
end

-- Полёт: kind = "out" (в логово) или "back" (к Деду Морозу)
function Story.flight(kind: string)
	if Story.stopRides then
		Story.stopRides()
	end
	if kind == "out" then
		clearNamed("Wreck")
		setPhase("flyout")
	else
		clearNamed("LairSleigh")
		setPhase("flyback")
	end
	local t0 = workspace:GetAttribute("StoryT")
	task.delay(Config.FLIGHT_T, function()
		if workspace:GetAttribute("StoryT") ~= t0 then
			return
		end
		if kind == "out" then
			parkSleigh("LairSleigh", CFrame.new(Config.LAIR_LAND + Vector3.new(0, Config.SLEIGH_LIFT, 0)) * CFrame.Angles(0, math.pi, 0), true)
			placePlayers(Config.LAIR_LAND + Vector3.new(0, 0, -14), Config.LAIR_C + Vector3.new(-42, Config.LAIR_H, 4))
			setPhase("lair")
			notify(nil, "🏔 Это логово Деда Мороза! Загляни в лабораторию — на столе записка")
		else
			parkSleigh("ParkedSleigh", CFrame.new(Config.PARK_POS + Vector3.new(0, Config.SLEIGH_LIFT, 0)) * CFrame.Angles(0, math.pi, 0), false)
			placePlayers(Config.PARK_POS + Vector3.new(8, 0, -6), Config.SANTA_BODY)
			setPhase("heal")
			notify(nil, "💖 Скорее! Вылечи Деда Мороза волшебным зельем")
		end
	end)
end

-- Кнопки в логове: зелья и котёл
function Story.setupLair()
	local info = lair :: Lair.LairInfo
	for i, bottle in ipairs(info.potions) do
		local potion = Config.Potions[i]
		prompt(bottle, "Взять зелье", potion.Name, { "lair" }, function(player)
			if phase ~= "lair" or not bottle.Parent then
				return
			end
			bottle:Destroy()
			local n = (workspace:GetAttribute("Potions") or 0) + 1
			workspace:SetAttribute("Potions", n)
			for _, p in ipairs(Players:GetPlayers()) do
				notify(p, Lang.t(("🧪 %s нашёл: %s (%d/3)"):format(player.DisplayName, Lang.t(potion.Name, p), n), p))
			end
			if n >= 3 then
				notify(nil, "⚗ Все зелья собраны! Смешай их в котле в лаборатории")
			end
		end, 0.4)
	end
	prompt(info.cauldron, "Смешать зелья", "Котёл", { "lair" }, function(player)
		if phase ~= "lair" then
			return
		end
		if (workspace:GetAttribute("Potions") or 0) < 3 then
			notify(player, "Сначала собери все 3 зелья в домиках на склоне")
			return
		end
		info.brew.Color = Color3.fromRGB(255, 215, 90)
		local light = info.brew:FindFirstChildOfClass("PointLight")
		if light then
			light.Color = Color3.fromRGB(255, 220, 120)
			light.Range = 24
			light.Brightness = 3
		end
		local bubbles = info.brew:FindFirstChild("Bubbles") :: ParticleEmitter?
		if bubbles then
			bubbles.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
			bubbles.Rate = 30
		end
		setPhase("mixed")
		notify(nil, "✨ Волшебное зелье готово! Садись в сани и лети к Деду Морозу")
	end, 1.2)
end

function Story.finale(_player: Player)
	if phase ~= "heal" then
		return
	end
	if Story.stopRides then
		Story.stopRides()
	end
	setPhase("finale")
	-- Дед Мороз встаёт и садится в сани — дальше их рисуют игроки (StoryPath.finale)
	task.delay(1.5, function()
		clearNamed("SantaBody")
		clearNamed("ParkedSleigh")
	end)
	task.delay(Config.FINALE_T, function()
		-- игра не заканчивается: все остаются на курорте, гуляют, летают, исследуют
		workspace:SetAttribute("StoryDone", true)
		for _, p in ipairs(Players:GetPlayers()) do
			p:SetAttribute("StoryDone", true)
		end
		if Story.onWin then
			Story.onWin()
		end
		setPhase("done")
	end)
end

function Story.init(map: Instance)
	mapFolder = map
	folder = Instance.new("Folder")
	folder.Name = "Story"
	folder.Parent = map
	findPartSpots()
	-- логово стоит всегда: туда летят по сюжету, а после прохождения — на санях с базы
	lair = Lair.build(folder)
	Story.setupLair()
	storyFunc.OnServerInvoke = choose
	-- погиб в логове — возвращаем на вершину
	local function setup(player: Player)
		player.CharacterAdded:Connect(function(character)
			if phase == "lair" or phase == "mixed" then
				task.wait(0.4)
				if character.Parent then
					character:PivotTo(CFrame.new(Config.LAIR_LAND + Vector3.new(6, 5, -14)))
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, p in ipairs(Players:GetPlayers()) do
		setup(p)
	end
	if RunService:IsStudio() then
		-- в Studio: /story — сразу к финальной миссии
		Players.PlayerAdded:Connect(function(p)
			p.Chatted:Connect(function(msg)
				if msg == "/story" then
					Story.start()
				end
			end)
		end)
	end
end

return Story
