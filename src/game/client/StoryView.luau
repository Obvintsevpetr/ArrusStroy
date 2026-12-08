-- Финальная миссия у игрока: панель задания с подсказками, луч к цели, кат-сцены
-- (крушение саней, попытка взлететь, полёты, грустный конец, финал), окно выбора и записка.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)
local SleighModel = require(Shared.SleighModel)
local StoryPath = require(Shared.StoryPath)
local FirstPerson = require(script.Parent.FirstPerson)
local Effects = require(script.Parent.Effects)
local SantaFlight = require(script.Parent.SantaFlight)

local player = Players.LocalPlayer
local storyFunc = Remotes.func("Story")

local StoryView = {}

local NOTE_TEXT = "Дорогой друг!\n\n"
	.. "Если ты читаешь эту записку — со мной случилась беда, и без волшебного зелья я не проснусь.\n\n"
	.. "В трёх домиках эльфов на склоне этой горы спрятаны три зелья: 🔴 Огненное, 🔵 Ледяное и 🟢 Еловое. "
	.. "Собери их и смешай в котле здесь, в лаборатории.\n\n"
	.. "Потом садись в мои сани и лети ко мне. Одна капля — и Новый год спасён!\n\n"
	.. "Твой Дед Мороз 🎅"

local TRAGIC_LINES = {
	"Ты решил остаться дома…",
	"Дед Мороз так и не очнулся.",
	"Огни погасли один за другим. Подарки остались лежать в мешке.",
	"В этом году праздника не будет…",
}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function story(): (string?, number)
	return workspace:GetAttribute("Story"), workspace:GetAttribute("StoryT") or 0
end

local function storyFolder(): Instance?
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Story")
end

-- поиск по папке сюжета (в ней и всё логово) — с запоминанием, чтобы не искать каждый кадр
local found: { [string]: BasePart } = {}
local lastSearch: { [string]: number } = {}
local function findPart(name: string): BasePart?
	local cached = found[name]
	if cached and cached:IsDescendantOf(workspace) then
		return cached
	end
	found[name] = nil
	local t = os.clock()
	if t - (lastSearch[name] or 0) < 1 then
		return nil
	end
	lastSearch[name] = t
	local f = storyFolder()
	local obj = f and f:FindFirstChild(name, true)
	local part = if obj and obj:IsA("Model") then obj.PrimaryPart elseif obj and obj:IsA("BasePart") then obj else nil
	if part then
		found[name] = part
	end
	return part
end

local function myIndex(): number
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		return a.UserId < b.UserId
	end)
	for i, p in ipairs(list) do
		if p == player then
			return i - 1
		end
	end
	return 0
end

local function root(): BasePart?
	return Util.getRoot(player)
end

local function humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- ---------------- управление персонажем ----------------
local controls: any = nil
task.spawn(function()
	pcall(function()
		local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")
		controls = (require(module :: ModuleScript) :: any):GetControls()
	end)
end)
local function setControls(on: boolean)
	if controls then
		pcall(function()
			if on then
				controls:Enable()
			else
				controls:Disable()
			end
		end)
	end
end

-- Взрыв (только картинка: никого не толкает)
local function boom(pos: Vector3, size: number)
	local e = Instance.new("Explosion")
	e.Position = pos
	e.BlastRadius = size
	e.BlastPressure = 0
	e.DestroyJointRadiusPercent = 0
	e.ExplosionType = Enum.ExplosionType.NoCraters
	e.Parent = workspace
	local flash = Util.part({ Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos), Transparency = 1, CanCollide = false, CanQuery = false, Parent = workspace })
	local light = Util.new("PointLight", { Range = size * 6, Brightness = 8, Color = Color3.fromRGB(255, 170, 80), Parent = flash })
	TweenService:Create(light, TweenInfo.new(1.2), { Brightness = 0 }):Play()
	game:GetService("Debris"):AddItem(flash, 1.5)
end

local function addFire(m: Model?)
	if not m or not m.PrimaryPart then
		return
	end
	local part = m.PrimaryPart
	if part:FindFirstChild("StoryFx") then
		return
	end
	local fx = Instance.new("Folder")
	fx.Name = "StoryFx"
	fx.Parent = part
	Util.new("Fire", { Size = 6, Heat = 12, Color = Color3.fromRGB(255, 120, 40), SecondaryColor = Color3.fromRGB(255, 220, 90), Parent = part })
	Util.new("Smoke", { Color = Color3.fromRGB(60, 60, 66), Opacity = 0.5, RiseVelocity = 4, Size = 5, Parent = part })
end

local function removeFire(m: Model?)
	if not m or not m.PrimaryPart then
		return
	end
	for _, d in ipairs(m.PrimaryPart:GetChildren()) do
		if d.Name == "StoryFx" or d:IsA("Fire") or d:IsA("Smoke") then
			d:Destroy()
		end
	end
end

function StoryView.start(gui: ScreenGui)
	-- ---------------- кинорамка ----------------
	local bars = {}
	for k, anchor in ipairs({ 0, 1 }) do
		local b = Util.new("Frame", {
			Name = "CineBar" .. k,
			Size = UDim2.new(1, 0, 0.11, 0),
			Position = UDim2.fromScale(0, anchor == 0 and -0.11 or 1),
			Visible = false, -- только во время сцен (иначе торчит чёрной полосой под верхней панелью Roblox)
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 40,
			Parent = gui,
		})
		bars[k] = b
	end
	local caption = UIKit.label({
		Size = UDim2.new(0.8, 0, 0.06, 0),
		Position = UDim2.fromScale(0.5, 0.92),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "",
		TextColor3 = Color3.fromRGB(255, 235, 190),
		ZIndex = 41,
		Parent = gui,
	})
	local fade = Util.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 39,
		Visible = true,
		Parent = gui,
	})
	fade.Active = false

	-- ---------------- камера сюжета ----------------
	-- cine.goal() → (позиция камеры, куда смотрит) или nil, когда сцена закончилась
	local cineGoal: (() -> (Vector3?, Vector3?))? = nil
	local cineOn = false
	local function cineStart(goal: () -> (Vector3?, Vector3?), text: string?)
		cineGoal = goal
		caption.Text = text or ""
		if not cineOn then
			cineOn = true
			FirstPerson.setCinematic(true)
			setControls(false)
			bars[1].Visible = true
			bars[2].Visible = true
			TweenService:Create(bars[1], TweenInfo.new(0.6), { Position = UDim2.fromScale(0, 0) }):Play()
			TweenService:Create(bars[2], TweenInfo.new(0.6), { Position = UDim2.fromScale(0, 0.89) }):Play()
		end
	end
	local function cineStop()
		cineGoal = nil
		if not cineOn then
			return
		end
		cineOn = false
		caption.Text = ""
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		local h = humanoid()
		if h then
			cam.CameraSubject = h
		end
		FirstPerson.setCinematic(false)
		setControls(true)
		TweenService:Create(bars[1], TweenInfo.new(0.6), { Position = UDim2.fromScale(0, -0.11) }):Play()
		TweenService:Create(bars[2], TweenInfo.new(0.6), { Position = UDim2.fromScale(0, 1) }):Play()
		task.delay(0.7, function()
			if not cineOn then
				bars[1].Visible = false
				bars[2].Visible = false
			end
		end)
	end
	RunService:BindToRenderStep("StoryCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if not cineGoal then
			return
		end
		local pos, look = cineGoal()
		if not pos or not look then
			cineStop()
			return
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local goal = CFrame.lookAt(pos, look)
		cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(dt * 2.5, 0, 1))
	end)

	-- ---------------- игрок сидит в санях (полёты) ----------------
	local seatAt: (() -> CFrame?)? = nil
	RunService:BindToRenderStep("StorySeat", Enum.RenderPriority.Camera.Value - 1, function()
		if not seatAt then
			return
		end
		local cf = seatAt()
		local r, h = root(), humanoid()
		if not cf then
			seatAt = nil
			if h then
				h.PlatformStand = false
			end
			return
		end
		if r and h then
			h.PlatformStand = true
			r.CFrame = cf
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
		end
	end)

	-- ---------------- панель задания ----------------
	local quest = UIKit.panel({
		Name = "StoryQuest",
		Size = UDim2.fromOffset(520, 120),
		Position = UDim2.new(0.5, 0, 0, 104),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(90, 20, 30),
		Visible = false,
		Parent = gui,
	})
	UIKit.autoScale(quest)
	local qTitle = UIKit.label({
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.fromOffset(10, 6),
		Text = "",
		TextColor3 = UIKit.GOLD,
		Parent = quest,
	})
	local qLines = {}
	for k = 1, 3 do
		qLines[k] = UIKit.label({
			Size = UDim2.new(1, -24, 0, 24),
			Position = UDim2.fromOffset(12, 10 + k * 26),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(235, 235, 245),
			Parent = quest,
		})
	end

	-- ---------------- луч к цели ----------------
	local fxFolder = workspace:FindFirstChild("LocalFx") or workspace
	local beam = Instance.new("Beam")
	beam.Width0, beam.Width1 = 0.7, 0.7
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 210, 90))
	beam.Transparency = NumberSequence.new(0.15)
	beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 2
	beam.Segments = 20
	beam.Enabled = false
	beam.Parent = fxFolder
	local targetPart = Util.part({ Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Parent = fxFolder })
	local a1 = Instance.new("Attachment")
	a1.Parent = targetPart
	beam.Attachment1 = a1

	local noteRead = false

	-- что делать сейчас: заголовок, строки подсказок, точка для луча
	local function objective(): (string?, { string }, Vector3?)
		local s = story()
		if s == "gohome" then
			return "🏠 Весь снег убран!", { "Иди к дому — шале на базе" }, Config.HOUSE_POS + Vector3.new(0, 2, 0)
		elseif s == "wreck" then
			return "😱 Сани Деда Мороза разбились!", { "Подойди к разбитым саням и сделай выбор" }, Config.CRASH_POS + Vector3.new(0, 2, 0)
		elseif s == "parts" then
			local mask = workspace:GetAttribute("PartsMask") or "000"
			local _, count = string.gsub(mask, "1", "")
			local lines = {}
			for i, part in ipairs(Config.StoryParts) do
				local done = string.sub(mask, i, i) == "1"
				lines[i] = (done and "✔ " or part.Icon .. " ") .. part.Name .. (done and "" or " — " .. part.Hint)
			end
			return ("🔧 Найди детали для саней: %d/3"):format(count), lines, nil
		elseif s == "ready" then
			return "🛷 Все детали на месте!", { "Садись в сани и взлетай" }, Config.CRASH_POS + Vector3.new(0, 2, 0)
		elseif s == "lair" then
			local n = workspace:GetAttribute("Potions") or 0
			if n >= 3 then
				local pot = findPart("Cauldron")
				return "⚗ Все зелья собраны!", { "Смешай их в котле в лаборатории" }, pot and pot.Position
			end
			if not noteRead then
				local note = findPart("LairNote")
				return "🏔 Логово Деда Мороза", { "Загляни в лабораторию — на столе записка" }, note and note.Position
			end
			return ("🧪 Найди зелья: %d/3"):format(n), { "Они в домиках эльфов на склоне горы", "🔴 Огненное  •  🔵 Ледяное  •  🟢 Еловое" }, nil
		elseif s == "mixed" then
			local sleigh = findPart("LairSleigh")
			return "✨ Волшебное зелье готово!", { "Садись в сани и лети к Деду Морозу" }, sleigh and sleigh.Position
		elseif s == "heal" then
			local body = findPart("SantaBody")
			return "💖 Спаси Деда Мороза!", { "Вылечи его волшебным зельем" }, body and body.Position
		end
		return nil, {}, nil
	end

	local function refreshQuest()
		local title, lines, target = objective()
		quest.Visible = title ~= nil and not cineOn and not workspace:GetAttribute("Victory")
		qTitle.Text = title or ""
		for k = 1, 3 do
			qLines[k].Text = lines[k] or ""
		end
		quest.Size = UDim2.fromOffset(560, 44 + #lines * 26)
		local r = root()
		if target and r and not cineOn then
			local a0 = r:FindFirstChild("StoryAttachment") :: Attachment?
			if not a0 then
				local att = Instance.new("Attachment")
				att.Name = "StoryAttachment"
				att.Position = Vector3.new(0, -1.5, 0)
				att.Parent = r
				a0 = att
			end
			beam.Attachment0 = a0
			targetPart.CFrame = CFrame.new(target)
			beam.Enabled = true
		else
			beam.Enabled = false
		end
	end
	task.spawn(function()
		while true do
			refreshQuest()
			task.wait(0.3)
		end
	end)

	-- ---------------- окно выбора ----------------
	local choice = UIKit.panel({
		Name = "StoryChoice",
		Size = UDim2.fromOffset(640, 300),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(30, 26, 48),
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	UIKit.autoScale(choice)
	UIKit.label({ Size = UDim2.new(1, -30, 0, 42), Position = UDim2.fromOffset(15, 14), Text = "Дед Мороз без сознания…", TextColor3 = UIKit.GOLD, ZIndex = 31, Parent = choice })
	UIKit.label({
		Size = UDim2.new(1, -40, 0, 50),
		Position = UDim2.fromOffset(20, 62),
		Text = "Сани разбиты, Новый год под угрозой. Что ты сделаешь?",
		TextColor3 = Color3.fromRGB(225, 225, 240),
		TextWrapped = true,
		ZIndex = 31,
		Parent = choice,
	})
	local busy = false
	local function choose(c: string)
		if busy then
			return
		end
		busy = true
		local ok, accepted = pcall(function()
			return storyFunc:InvokeServer(c)
		end)
		busy = false
		if ok and accepted then
			choice.Visible = false
		else
			choice.Visible = false
			UIKit.toast("Подойди ближе к саням", Color3.fromRGB(110, 30, 40))
		end
	end
	local stay = UIKit.button({
		Size = UDim2.new(0.5, -30, 0, 130),
		Position = UDim2.new(0, 20, 0, 130),
		BackgroundColor3 = Color3.fromRGB(70, 74, 92),
		Text = "🏠 Остаться дома\nПраздника в этом году не будет",
		ZIndex = 31,
		Parent = choice,
	}, function()
		choose("stay")
	end)
	stay.TextWrapped = true
	local go = UIKit.button({
		Size = UDim2.new(0.5, -30, 0, 130),
		Position = UDim2.new(0.5, 10, 0, 130),
		BackgroundColor3 = Color3.fromRGB(190, 35, 45),
		Text = "🛷 Лететь в логово Деда Мороза\nи спасти Новый год!",
		ZIndex = 31,
		Parent = choice,
	}, function()
		choose("go")
	end)
	go.TextWrapped = true
	FirstPerson.watch(choice, "storyChoice")
	Remotes.event("StoryChoice").OnClientEvent:Connect(function()
		if story() == "wreck" then
			choice.Visible = true
		end
	end)

	-- ---------------- записка ----------------
	local note = UIKit.panel({
		Name = "StoryNote",
		Size = UDim2.fromOffset(560, 470),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(245, 232, 200),
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	UIKit.autoScale(note)
	UIKit.label({ Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 14), Text = "📜 Записка", TextColor3 = Color3.fromRGB(120, 40, 30), ZIndex = 31, Parent = note })
	local noteText = UIKit.label({
		Size = UDim2.new(1, -50, 1, -130),
		Position = UDim2.fromOffset(25, 60),
		Text = NOTE_TEXT,
		TextColor3 = Color3.fromRGB(60, 40, 30),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 31,
		Parent = note,
	})
	noteText.TextScaled = true
	local noteInRange = false
	UIKit.button({
		Size = UDim2.fromOffset(200, 46),
		Position = UDim2.new(0.5, 0, 1, -16),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Color3.fromRGB(150, 50, 40),
		Text = "Понятно ✔",
		ZIndex = 31,
		Parent = note,
	}, function()
		note.Visible = false
		noteRead = true
	end)
	FirstPerson.watch(note, "storyNote")
	RunService.Heartbeat:Connect(function()
		local s = story()
		local r = root()
		local paper = (s == "lair" or s == "mixed") and findPart("LairNote") or nil
		local near = paper ~= nil and r ~= nil and (r.Position - paper.Position).Magnitude < 9
		if near and not noteInRange then
			note.Visible = true
			Music.chime(false)
		elseif not near and noteInRange then
			note.Visible = false
		end
		noteInRange = near
	end)

	-- ---------------- свет ----------------
	local lampState: { [Instance]: { any } } = {}
	local function eachLamp(fn: (BasePart, PointLight?) -> ())
		local map = workspace:FindFirstChild("Map")
		if not map then
			return
		end
		for _, d in ipairs(map:GetDescendants()) do
			if d:IsA("BasePart") and (d.Name == "Glow" or d.Name == "Bulb") then
				fn(d, d:FindFirstChildOfClass("PointLight"))
			end
		end
	end
	local function lightsOut()
		eachLamp(function(p, l)
			lampState[p] = { p.Transparency, l and l.Enabled }
			p.Transparency = 0.9
			if l then
				l.Enabled = false
			end
		end)
		TweenService:Create(Lighting, TweenInfo.new(8), { Brightness = 0.4, ExposureCompensation = -1, OutdoorAmbient = Color3.fromRGB(40, 45, 70) }):Play()
	end
	local function lightsUp()
		eachLamp(function(p, l)
			p.Transparency = 0
			if l then
				l.Enabled = true
				if p.Name == "Glow" then
					TweenService:Create(l, TweenInfo.new(2), { Brightness = 1.6, Range = 30 }):Play()
				else
					l.Brightness = 1.2
				end
			end
		end)
		TweenService:Create(Lighting, TweenInfo.new(3), { Brightness = 2.4, ExposureCompensation = 0.6 }):Play()
	end

	-- ---------------- сцены ----------------
	local shownFor: string? = nil -- фаза+время уже показанной сцены
	local localSleigh: Model? = nil
	local function dropLocalSleigh()
		if localSleigh then
			localSleigh:Destroy()
			localSleigh = nil
		end
	end

	local function sceneCrash(t0: number)
		local dt = now() - t0
		local total = Config.CRASH_SHAKE + Config.CRASH_FALL
		if dt > total + 2 then
			return
		end
		local wasMuted = Music.isMuted()
		Music.setMuted(true)
		if dt < Config.CRASH_SHAKE then
			task.delay(Config.CRASH_SHAKE - dt, function()
				local m = SantaFlight.model
				if m and m.PrimaryPart then
					boom(m.PrimaryPart.Position, 10)
				end
				addFire(m)
			end)
		else
			addFire(SantaFlight.model)
		end
		task.delay(math.max(0, total - dt), function()
			boom(Config.CRASH_POS + Vector3.new(0, 3, 0), 16)
			removeFire(SantaFlight.model)
		end)
		task.delay(math.max(0, total + 3.5 - dt), function()
			if not wasMuted then
				Music.setMuted(false)
			end
		end)
		local landed = Config.CRASH_POS + Vector3.new(26, 22, 34)
		cineStart(function()
			local t = now() - t0
			if t > total + 3.5 then
				return nil, nil
			end
			if t < total then
				local cf = StoryPath.crash(t0, now())
				local p = cf.Position
				local back = Vector3.new(-cf.LookVector.X, 0, -cf.LookVector.Z)
				back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
				-- камера сверху и чуть сзади
				return p + Vector3.new(0, 34, 0) + back * 30, p
			end
			return landed, Config.CRASH_POS
		end, "😱 Что случилось с Дедом Морозом?!")
	end

	local function sceneBroken(t0: number)
		if now() - t0 > Config.BROKEN_T then
			return
		end
		local hero = workspace:GetAttribute("StoryHero") == player.UserId
		local wreck = findPart("Wreck")
		local base = StoryPath.wreckCFrame()
		if hero then
			seatAt = function()
				if now() - t0 > Config.BROKEN_T or story() ~= "broken" then
					return nil
				end
				local shake = math.min(1, (now() - t0) / 2) * 0.06
				return base * CFrame.Angles(math.sin(now() * 40) * shake, 0, math.sin(now() * 33) * shake) * StoryPath.seat(0)
			end
		end
		-- сани дёргаются, чихают дымом и не взлетают
		task.spawn(function()
			for k = 1, 3 do
				task.wait(1.4)
				if wreck then
					Effects.puff(wreck.Position + Vector3.new(0, 2, 0), 2)
					boom(wreck.Position + Vector3.new(math.random(-3, 3), 3, math.random(-3, 3)), 3 + k)
				end
			end
		end)
		cineStart(function()
			if now() - t0 > Config.BROKEN_T or story() ~= "broken" then
				return nil, nil
			end
			return (base * CFrame.new(16, 10, 22)).Position, base.Position + Vector3.new(0, 2, 0)
		end, "🔧 Сани не взлетают… Не хватает деталей!")
	end

	local function sceneFlight(kind: string, t0: number)
		if now() - t0 > Config.FLIGHT_T then
			return
		end
		dropLocalSleigh()
		local m = SleighModel.build({ santa = false, name = "StoryFlight" })
		m.Parent = workspace
		localSleigh = m
		local idx = myIndex()
		local phaseName = kind == "out" and "flyout" or "flyback"
		local function active(): CFrame?
			if story() ~= phaseName then
				return nil
			end
			local cf, u = StoryPath.flight(kind, t0, now())
			if u >= 1 then
				return nil
			end
			return cf
		end
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local cf = active()
			if not cf then
				conn:Disconnect()
				if localSleigh == m then
					dropLocalSleigh()
				end
				return
			end
			m:PivotTo(cf)
		end)
		seatAt = function()
			local cf = active()
			return cf and cf * StoryPath.seat(idx)
		end
		cineStart(function()
			local cf = active()
			if not cf then
				return nil, nil
			end
			return (cf * CFrame.new(10, 14, 44)).Position, cf.Position + Vector3.new(0, 3, 0)
		end, kind == "out" and "✨ Летим в логово Деда Мороза…" or "✨ Летим спасать Деда Мороза…")
	end

	local function sceneTragic(t0: number)
		Music.setMuted(true)
		lightsOut()
		local lineLabel = UIKit.label({
			Size = UDim2.new(0.8, 0, 0.08, 0),
			Position = UDim2.fromScale(0.5, 0.45),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Text = "",
			TextColor3 = Color3.fromRGB(210, 215, 235),
			TextTransparency = 1,
			ZIndex = 41,
			Parent = gui,
		})
		task.spawn(function()
			local wait0 = math.max(0, 2 - (now() - t0))
			task.wait(wait0)
			for _, line in ipairs(TRAGIC_LINES) do
				lineLabel.Text = line
				TweenService:Create(lineLabel, TweenInfo.new(1.2), { TextTransparency = 0 }):Play()
				task.wait(4.5)
				TweenService:Create(lineLabel, TweenInfo.new(1.2), { TextTransparency = 1 }):Play()
				task.wait(1.4)
			end
			lineLabel:Destroy()
			TweenService:Create(fade, TweenInfo.new(3), { BackgroundTransparency = 0.35 }):Play()
		end)
		cineStart(function()
			local t = math.clamp((now() - t0) / Config.TRAGIC_T, 0, 1)
			local c = Config.CRASH_POS
			local pos = c + Vector3.new(18 + t * 40, 8 + t * 80, 24 + t * 60)
			return pos, c
		end, "")
	end

	local function sceneFinale(t0: number)
		local dt = now() - t0
		if dt > Config.FINALE_T + 1 then
			lightsUp()
			return
		end
		removeFire(SantaFlight.model)
		Music.chime(true)
		-- искры исцеления над Дедом Морозом
		local sparkle = Util.part({ Size = Vector3.new(4, 1, 4), CFrame = CFrame.new(Config.SANTA_BODY + Vector3.new(0, 1, 0)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = workspace })
		Util.new("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 120, 200)),
			LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(1.5, 2.5),
			Rate = 80,
			Speed = NumberRange.new(6, 12),
			SpreadAngle = Vector2.new(40, 40),
			Parent = sparkle,
		})
		game:GetService("Debris"):AddItem(sparkle, 3)
		task.delay(math.max(0, 2.5 - dt), function()
			lightsUp()
			Effects.fireworks(36, Config.VALLEY_C + Vector3.new(0, 0, -20), 140, 0.35)
		end)
		local watchFrom = Config.PARK_POS + Vector3.new(30, 16, 70)
		cineStart(function()
			local t = now() - t0
			if t > Config.FINALE_T then
				return nil, nil
			end
			local cf = StoryPath.finale(t0, now())
			-- камера поднимается вслед за санями
			local k = math.clamp((t - 2) / (Config.FINALE_T - 2), 0, 1)
			return watchFrom + Vector3.new(0, k * 90, 0), cf.Position
		end, "🎅 Дед Мороз спасён! Хо-хо-хо!")
	end

	local function onStory()
		local s, t0 = story()
		local key = tostring(s) .. "@" .. tostring(t0)
		if key == shownFor then
			return
		end
		shownFor = key
		if s ~= "wreck" then
			choice.Visible = false
		end
		if s ~= "flyout" and s ~= "flyback" then
			dropLocalSleigh()
		end
		if s == "crash" then
			sceneCrash(t0)
		elseif s == "broken" then
			sceneBroken(t0)
		elseif s == "flyout" then
			sceneFlight("out", t0)
		elseif s == "flyback" then
			sceneFlight("back", t0)
		elseif s == "tragic" then
			sceneTragic(t0)
		elseif s == "finale" then
			sceneFinale(t0)
		end
		if s == "lair" then
			Music.chime(true)
		end
		refreshQuest()
	end
	-- ---------------- гномы в логове: прыгают и смеются ----------------
	local SAD = { "Эх… Деда Мороза всё-таки спасли 😠", "Мы ещё вернёмся! 😤", "Ну вот, праздник состоится… 😒" }
	local gnomes: { { m: Model, base: CFrame, ph: number, label: TextLabel?, text: string } } = {}
	local function collectGnomes()
		local f = storyFolder()
		local lair = f and f:FindFirstChild("Lair")
		if not lair then
			return
		end
		gnomes = {}
		for i, m in ipairs(lair:GetChildren()) do
			if m:IsA("Model") and m.Name == "Gnome" then
				local base = m:GetAttribute("Base")
				if typeof(base) == "CFrame" then
					local label = m:FindFirstChild("GnomeSay", true) :: TextLabel?
					table.insert(gnomes, { m = m, base = base, ph = i * 1.7, label = label, text = label and label.Text or "" })
				end
			end
		end
	end
	local function gnomeTexts()
		local saved = player:GetAttribute("StoryDone") == true or workspace:GetAttribute("StoryDone") == true
		for i, g in ipairs(gnomes) do
			if g.label then
				g.label.Text = saved and SAD[(i - 1) % #SAD + 1] or g.text
			end
		end
	end
	task.spawn(function()
		while #gnomes == 0 do
			collectGnomes()
			gnomeTexts()
			task.wait(2)
		end
	end)
	player:GetAttributeChangedSignal("StoryDone"):Connect(gnomeTexts)
	workspace:GetAttributeChangedSignal("StoryDone"):Connect(gnomeTexts)
	RunService.RenderStepped:Connect(function()
		if #gnomes == 0 then
			return
		end
		local cam = workspace.CurrentCamera.CFrame.Position
		local t = os.clock()
		local saved = player:GetAttribute("StoryDone") == true or workspace:GetAttribute("StoryDone") == true
		for _, g in ipairs(gnomes) do
			if g.m.Parent and (g.base.Position - cam).Magnitude < 300 then
				local cf
				if saved then
					cf = g.base * CFrame.Angles(0, 0, math.sin(t * 1.5 + g.ph) * 0.05) -- грустно покачивается
				else
					-- хохочет: подпрыгивает, трясётся и крутится
					local hop = math.abs(math.sin(t * 5 + g.ph)) * 1.2
					cf = g.base * CFrame.new(0, hop, 0) * CFrame.Angles(math.sin(t * 14 + g.ph) * 0.12, math.sin(t * 2 + g.ph) * 0.5, math.sin(t * 9 + g.ph) * 0.1)
				end
				g.m:PivotTo(cf)
			end
		end
	end)

	workspace:GetAttributeChangedSignal("Story"):Connect(onStory)
	workspace:GetAttributeChangedSignal("StoryT"):Connect(onStory)
	-- после возрождения в полёте — снова в санях
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		shownFor = nil
		onStory()
	end)
	onStory()
end

return StoryView
