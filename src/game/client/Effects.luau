-- Визуальные эффекты: снежные брызги, «+снежки», стрелка к базе, салют и экран победы.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Builder = require(Shared.Builder)

local player = Players.LocalPlayer
local Effects = {}

local fxFolder = Instance.new("Folder")
fxFolder.Name = "LocalFx"
fxFolder.Parent = workspace

local function anchorAt(pos: Vector3): Part
	return Util.part({
		Name = "Fx",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(pos),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = fxFolder,
	})
end

-- Снежные брызги при копании.
function Effects.puff(pos: Vector3, radius: number)
	local p = anchorAt(pos + Vector3.new(0, 0.5, 0))
	p.Size = Vector3.new(4 + radius * 8, 1, 4 + radius * 8)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(245, 250, 255))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(50, 50)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, -25, 0)
	e.Rate = 0
	e.Parent = p
	e:Emit(10 + radius * 10)
	Debris:AddItem(p, 1.5)
end

-- Всплывающее «+9 ❄» над местом копания.
function Effects.floatText(pos: Vector3, text: string, color: Color3)
	local p = anchorAt(pos + Vector3.new(0, 2, 0))
	local gui = Util.new("BillboardGui", {
		Size = UDim2.fromOffset(140, 44),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Parent = p,
	})
	local label = UIKit.label({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color, Parent = gui })
	label.TextStrokeTransparency = 0.3
	TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { CFrame = p.CFrame + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(p, 1)
end

-- Светящаяся стрелка от игрока к точке продажи, когда сумка полна.
function Effects.startGuideBeam()
	local beam = Instance.new("Beam")
	beam.Width0 = 0.6
	beam.Width1 = 0.6
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(80, 190, 255))
	beam.Transparency = NumberSequence.new(0.2)
	beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 2
	beam.Segments = 20
	beam.CurveSize0 = 0
	beam.Enabled = false
	beam.Parent = fxFolder

	local target = Instance.new("Attachment")
	local targetPart = anchorAt(Vector3.zero)
	target.Parent = targetPart
	beam.Attachment1 = target

	local function update()
		local full = Config.load(player) >= Config.loadCapacity(player) - 0.01
		local root = Util.getRoot(player)
		local map = workspace:FindFirstChild("Map")
		local sellPad = map and map:FindFirstChild("SellPad") :: BasePart?
		if Config.driving(player) then
			-- машина: луч ведёт на площадку выгрузки у гаража
			local garage = map and map:FindFirstChild("Garage")
			sellPad = garage and garage:FindFirstChild("UnloadPad") :: BasePart?
		end
		if full and root and sellPad and not workspace:GetAttribute("Victory") then
			local a0 = root:FindFirstChild("GuideAttachment") :: Attachment?
			if not a0 then
				local att = Instance.new("Attachment")
				att.Name = "GuideAttachment"
				att.Position = Vector3.new(0, -1.5, 0)
				att.Parent = root
				a0 = att
			end
			beam.Attachment0 = a0
			targetPart.CFrame = CFrame.new(sellPad.Position + Vector3.new(0, 1, 0))
			beam.Enabled = true
		else
			beam.Enabled = false
		end
	end
	player:GetAttributeChangedSignal("Snowballs"):Connect(update)
	player:GetAttributeChangedSignal("VSnow"):Connect(update)
	player:GetAttributeChangedSignal("Driving"):Connect(update)
	player:GetAttributeChangedSignal("Bag"):Connect(update)
	player:GetAttributeChangedSignal("UpBag"):Connect(update)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		update()
	end)
	update()
end

-- Один залп салюта.
local function firework(origin: Vector3)
	local color = Builder.LIGHT_COLORS[math.random(1, #Builder.LIGHT_COLORS)]
	local rocket = Builder.ball(fxFolder, origin, 0.8, color, Enum.Material.Neon)
	rocket.CanCollide = false
	local height = math.random(50, 80)
	local tween = TweenService:Create(rocket, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(origin + Vector3.new(math.random(-8, 8), height, math.random(-8, 8))),
	})
	tween:Play()
	tween.Completed:Wait()
	rocket.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 60
	light.Brightness = 5
	light.Parent = rocket
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(25, 35)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 2
	e.Acceleration = Vector3.new(0, -12, 0)
	e.Rate = 0
	e.Parent = rocket
	e:Emit(120)
	TweenService:Create(light, TweenInfo.new(1.5), { Brightness = 0 }):Play()
	Debris:AddItem(rocket, 3)
end

-- Залпы салюта вокруг точки.
function Effects.fireworks(count: number, center: Vector3, spread: number, interval: number?)
	task.spawn(function()
		for _ = 1, count do
			local origin = center + Vector3.new(math.random(-spread, spread), 1, math.random(-spread, spread))
			task.spawn(firework, origin)
			task.wait((interval or 0.4) * math.random(6, 14) / 10)
		end
	end)
end

-- Грустный конец: праздника не будет.
local function tragicScreen(returnAfter: number)
	local gui = UIKit.screen("VictoryUI", 20)
	local panel = UIKit.panel({
		Size = UDim2.fromOffset(600, 210),
		Position = UDim2.fromScale(0.5, 0.45),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(20, 24, 40),
		Parent = gui,
	})
	panel.BackgroundTransparency = 1
	UIKit.autoScale(panel)
	TweenService:Create(panel, TweenInfo.new(3), { BackgroundTransparency = 0.15 }):Play()
	local title = UIKit.label({
		Size = UDim2.new(1, -30, 0, 56),
		Position = UDim2.fromOffset(15, 18),
		Text = "КОНЕЦ",
		TextColor3 = Color3.fromRGB(170, 180, 210),
		TextTransparency = 1,
		Parent = panel,
	})
	local sub = UIKit.label({
		Size = UDim2.new(1, -30, 0, 60),
		Position = UDim2.fromOffset(15, 80),
		Text = "В этом году Новый год так и не наступил…\nМожет, в следующий раз ты решишься помочь Деду Морозу?",
		TextColor3 = Color3.fromRGB(200, 205, 225),
		TextWrapped = true,
		TextTransparency = 1,
		Parent = panel,
	})
	sub.TextScaled = true
	TweenService:Create(title, TweenInfo.new(3), { TextTransparency = 0 }):Play()
	TweenService:Create(sub, TweenInfo.new(4), { TextTransparency = 0 }):Play()
	local countdown = UIKit.label({
		Size = UDim2.new(1, -30, 0, 26),
		Position = UDim2.fromOffset(15, 160),
		Text = "",
		TextColor3 = Color3.fromRGB(150, 150, 170),
		Parent = panel,
	})
	task.spawn(function()
		for t = returnAfter, 1, -1 do
			countdown.Text = ("Возвращение в лобби через %d с"):format(t)
			task.wait(1)
		end
		countdown.Text = "Летим в лобби…"
	end)
end

-- Экран победы + салют. mode = "tragic" — грустный конец.
-- onClose — когда игрок закрыл панель (после спасения Деда Мороза игра продолжается).
function Effects.victory(elapsed: number, returnAfter: number, mode: string?, onClose: (() -> ())?)
	if mode == "tragic" then
		tragicScreen(returnAfter)
		return
	end
	Music.chime(true)
	local gui = UIKit.screen("VictoryUI", 20)
	local panel = UIKit.panel({
		Size = UDim2.fromOffset(560, 230),
		Position = UDim2.fromScale(0.5, 0.42),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(120, 25, 35),
		Parent = gui,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = 0.1
	scale.Parent = panel
	-- панель влетает сверху, раскручиваясь
	panel.Position = UDim2.fromScale(0.5, -0.3)
	panel.Rotation = -25
	TweenService:Create(panel, TweenInfo.new(1.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.42), Rotation = 0 }):Play()
	TweenService:Create(scale, TweenInfo.new(1.1, Enum.EasingStyle.Back), { Scale = UIKit.screenScale() }):Play()

	UIKit.label({
		Size = UDim2.new(1, -30, 0, 60),
		Position = UDim2.fromOffset(15, 14),
		Text = "🎉 С НОВЫМ ГОДОМ! 🎉",
		TextColor3 = UIKit.GOLD,
		Parent = panel,
	})
	UIKit.label({
		Size = UDim2.new(1, -30, 0, 34),
		Position = UDim2.fromOffset(15, 82),
		Text = mode == "saved" and "Ты спас Деда Мороза — праздник состоялся!" or "Весь снег убран — гости приехали!",
		Parent = panel,
	})
	UIKit.label({
		Size = UDim2.new(1, -30, 0, 30),
		Position = UDim2.fromOffset(15, 122),
		Text = ("⏱ Время: %02d:%02d   •   ❄ Ты убрал: %s м"):format(
			math.floor(elapsed / 60),
			math.floor(elapsed % 60),
			tostring(player:GetAttribute("Cleared") or 0)
		),
		TextColor3 = Color3.fromRGB(200, 230, 255),
		Parent = panel,
	})
	if returnAfter and returnAfter > 0 then
		local countdown = UIKit.label({
			Size = UDim2.new(1, -30, 0, 26),
			Position = UDim2.fromOffset(15, 168),
			Text = "",
			TextColor3 = Color3.fromRGB(220, 220, 220),
			Parent = panel,
		})
		task.spawn(function()
			for t = returnAfter, 1, -1 do
				countdown.Text = ("Возвращение в лобби через %d с"):format(t)
				task.wait(1)
			end
			countdown.Text = "Летим в лобби…"
		end)
	else
		-- игра продолжается: гуляй, летай, исследуй
		UIKit.label({
			Size = UDim2.new(1, -30, 0, 22),
			Position = UDim2.fromOffset(15, 156),
			Text = "Курорт твой: гуляй, летай и исследуй! Полёт в логово открыт 🏔",
			TextColor3 = Color3.fromRGB(220, 220, 220),
			Parent = panel,
		})
		UIKit.button({
			Size = UDim2.fromOffset(220, 40),
			Position = UDim2.new(0.5, 0, 1, -10),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = Color3.fromRGB(40, 140, 80),
			Text = "Гулять дальше ▶",
			Parent = panel,
		}, function()
			gui:Destroy()
			if onClose then
				onClose()
			end
		end)
	end

	-- салют над базой и площадью
	task.spawn(function()
		for _ = 1, 40 do
			local origin = Vector3.new(math.random(-120, 120), 1, math.random(20, 200))
			task.spawn(firework, origin)
			task.wait(math.random(3, 8) / 10)
		end
	end)
end

return Effects
