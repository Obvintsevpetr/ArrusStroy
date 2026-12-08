-- Луна у игрока:
-- • Луна в небе: пока она далеко, её рисует круглый «диск» (туман атмосферы скрыл бы настоящую),
--   чем выше летишь, тем прозрачнее атмосфера; вблизи видна настоящая Луна.
-- • На Луне слабая сила тяжести — прыжки высокие.
-- • Ракета гномов: отсчёт, взлёт с паром и огнём, камера сбоку, посадка.
-- • Снежная пушка против гномов и раскрытие капсулы с ракетой.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)
local RocketModel = require(Shared.RocketModel)
local Effects = require(script.Parent.Effects)
local FirstPerson = require(script.Parent.FirstPerson)

local player = Players.LocalPlayer
local rocketFunc = Remotes.func("Rocket")
local gunEvent = Remotes.event("SnowGun")

local MoonView = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local cache: { [string]: Instance } = {}
local function findNamed(name: string): Instance?
	local c = cache[name]
	if c and c.Parent then
		return c
	end
	local map = workspace:FindFirstChild("Map")
	local found = map and map:FindFirstChild(name, true)
	if found then
		cache[name] = found
	end
	return found
end

-- ---------------- Луна в небе ----------------
local function buildSkyMoon(): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "SkyMoon"
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = math.huge
	gui.Size = UDim2.fromOffset(100, 100)
	local disc = Util.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(240, 238, 225),
		BorderSizePixel = 0,
		Parent = gui,
	})
	Util.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = disc })
	Util.new("UIGradient", {
		Rotation = 35,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 245), Color3.fromRGB(175, 172, 165)),
		Parent = disc,
	})
	for _, cr in ipairs({ { 0.28, 0.3, 0.2 }, { 0.6, 0.22, 0.13 }, { 0.55, 0.6, 0.24 }, { 0.22, 0.66, 0.12 }, { 0.75, 0.48, 0.09 } }) do
		local f = Util.new("Frame", {
			Size = UDim2.fromScale(cr[3], cr[3]),
			Position = UDim2.fromScale(cr[1], cr[2]),
			BackgroundColor3 = Color3.fromRGB(190, 186, 176),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Parent = disc,
		})
		Util.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	end
	-- мягкое свечение вокруг
	local glow = Util.new("Frame", {
		Size = UDim2.fromScale(1.6, 1.6),
		Position = UDim2.fromScale(-0.3, -0.3),
		BackgroundColor3 = Color3.fromRGB(220, 230, 255),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = gui,
	})
	Util.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = glow })
	return gui
end

-- Земля в небе Луны: голубой шар с облаками над горизонтом
local function buildSkyEarth(): (BillboardGui, BasePart)
	local anchor = Util.part({ Name = "EarthMarker", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(Config.MOON_C + Vector3.new(2500, 4200, 9000)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Parent = workspace.CurrentCamera })
	local gui = Instance.new("BillboardGui")
	gui.Name = "SkyEarth"
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = math.huge
	gui.Adornee = anchor
	local disc = Util.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(60, 120, 220), BorderSizePixel = 0, Parent = gui })
	Util.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = disc })
	Util.new("UIGradient", { Rotation = 30, Color = ColorSequence.new(Color3.fromRGB(120, 190, 255), Color3.fromRGB(20, 50, 120)), Parent = disc })
	for _, b in ipairs({ { 0.2, 0.25, 0.35, 0.22, Color3.fromRGB(80, 160, 90) }, { 0.55, 0.5, 0.3, 0.28, Color3.fromRGB(90, 170, 100) }, { 0.15, 0.62, 0.7, 0.1, Color3.fromRGB(245, 248, 255) }, { 0.4, 0.12, 0.45, 0.08, Color3.fromRGB(245, 248, 255) } }) do
		local f = Util.new("Frame", { Position = UDim2.fromScale(b[1], b[2]), Size = UDim2.fromScale(b[3], b[4]), BackgroundColor3 = b[5], BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = disc })
		Util.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	end
	local glow = Util.new("Frame", { Size = UDim2.fromScale(1.25, 1.25), Position = UDim2.fromScale(-0.125, -0.125), BackgroundColor3 = Color3.fromRGB(140, 200, 255), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 0, Parent = gui })
	Util.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = glow })
	return gui, anchor
end

-- ---------------- Полёт ракеты ----------------
local flightModel: Model? = nil
local flightT: number? = nil

local function padRocket(key: string): Model?
	return findNamed(key == "lair" and "LairRocket" or "MoonPadRocket") :: Model?
end

local function padPos(key: string): Vector3
	if key == "lair" then
		return Config.ROCKET_LAIR + Vector3.new(0, 1, 0)
	end
	return Config.MOON_PAD + Vector3.new(0, Config.FLOOR + 0.8, 0)
end

local function setHidden(m: Model?, hidden: boolean)
	if not m then
		return
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

local function flightCF(): (CFrame?, number)
	local t0 = workspace:GetAttribute("RocketT")
	local from = workspace:GetAttribute("RocketFrom")
	if type(t0) ~= "number" or type(from) ~= "string" then
		return nil, 0
	end
	local to = from == "lair" and "moon" or "lair"
	return RocketModel.path(padPos(from), padPos(to), t0, now(), Config.ROCKET_T)
end

-- ---------------- Капсула ----------------
local capsuleParts: { { part: BasePart, hinge: CFrame, stripe: boolean } }? = nil
local capsuleShown = -1

local function animateCapsule()
	local openT = workspace:GetAttribute("CapsuleOpenT")
	if type(openT) ~= "number" then
		return
	end
	local k = math.clamp((now() - openT) / 3.5, 0, 1)
	if k == capsuleShown then
		return
	end
	if not capsuleParts then
		local m = findNamed("RocketCapsule")
		if not m then
			return
		end
		capsuleParts = {}
		for _, d in ipairs(m:GetChildren()) do
			local h = d:GetAttribute("Hinge")
			if d:IsA("BasePart") and typeof(h) == "CFrame" then
				table.insert(capsuleParts :: any, { part = d, hinge = h, stripe = d.Name == "Stripe" })
			end
		end
	end
	capsuleShown = k
	local e = 1 - (1 - k) ^ 3
	for _, p in ipairs(capsuleParts :: any) do
		local cf = RocketModel.petalCF(p.hinge, e)
		p.part.CFrame = p.stripe and cf * CFrame.new(0, 0, -0.5) or cf
	end
	local cap = findNamed("CapsuleCap") :: BasePart?
	if cap then
		cap.CFrame = CFrame.new(Config.ROCKET_LAIR + Vector3.new(0, 35 + 40 * e, 0))
		cap.Transparency = e
	end
end

-- ---------------- Снежная пушка ----------------
local function snowball(from: Vector3, to: Vector3)
	local ball = Util.part({
		Name = "SnowShot",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.9, 0.9, 0.9),
		Color = Color3.fromRGB(245, 250, 255),
		Material = Enum.Material.Snow,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CFrame = CFrame.new(from),
		Parent = workspace,
	})
	local dur = math.clamp((to - from).Magnitude / 220, 0.06, 0.5)
	TweenService:Create(ball, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = CFrame.new(to) }):Play()
	Debris:AddItem(ball, dur + 0.05)
	task.delay(dur, function()
		Effects.puff(to, 0.6)
	end)
end

local function gnomeOf(inst: Instance?): Model?
	while inst and inst ~= workspace do
		if inst:IsA("Model") and inst.Name == "Gnome" then
			return inst
		end
		inst = inst.Parent
	end
	return nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local lastShot = 0
local function shoot(tool: Tool)
	if os.clock() - lastShot < 0.22 then
		return
	end
	lastShot = os.clock()
	local cam = workspace.CurrentCamera
	local screen = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter and cam.ViewportSize / 2 or UserInputService:GetMouseLocation()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		screen = cam.ViewportSize / 2
	end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local ignore: { Instance } = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 220, rayParams)
	local to = hit and hit.Position or ray.Origin + ray.Direction * 220
	local muzzle = tool:FindFirstChild("Muzzle") :: BasePart?
	local from = muzzle and muzzle.Position or ray.Origin
	snowball(from, to)
	Music.chime(false)
	local g = hit and gnomeOf(hit.Instance)
	if g then
		gunEvent:FireServer(g, to)
	end
end

-- ---------------- Старт ----------------
function MoonView.start(gui: ScreenGui)
	-- встроенная луна неба не нужна: настоящая Луна — наша
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.CelestialBodiesShown = false
	end
	Lighting.ChildAdded:Connect(function(c)
		if c:IsA("Sky") then
			c.CelestialBodiesShown = false
		end
	end)

	local skyMoon = buildSkyMoon()
	skyMoon.Parent = player:WaitForChild("PlayerGui")
	local skyEarth, earthAnchor = buildSkyEarth()
	skyEarth.Parent = player:WaitForChild("PlayerGui")
	local atmo: Atmosphere? = nil
	local baseDensity, baseHaze = 0.28, 0.6
	local baseGravity = workspace.Gravity

	-- подпись отсчёта ракеты и лунной пыли
	local info = UIKit.label({
		Name = "MoonInfo",
		Size = UDim2.fromOffset(460, 34),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -210),
		Text = "",
		TextColor3 = Color3.fromRGB(255, 235, 170),
		Visible = false,
		Parent = gui,
	})
	info.TextStrokeTransparency = 0.3
	UIKit.autoScale(info)

	-- кнопки ракеты (ProximityPrompt)
	ProximityPromptService.PromptTriggered:Connect(function(pr)
		if pr.Name ~= "RocketPrompt" then
			return
		end
		local ok, okFlag, message = pcall(function()
			return rocketFunc:InvokeServer("board", pr:GetAttribute("Pad"))
		end)
		if ok and message and message ~= "" then
			UIKit.toast(message, okFlag and Color3.fromRGB(30, 100, 60) or Color3.fromRGB(110, 30, 40))
		end
		if ok and okFlag then
			Music.chime(true)
		end
	end)

	-- пушка
	local function hookTool(tool: Instance)
		if tool:IsA("Tool") and tool:GetAttribute("SnowGun") and not tool:GetAttribute("Hooked") then
			tool:SetAttribute("Hooked", true)
			tool.Activated:Connect(function()
				shoot(tool)
			end)
		end
	end
	local function hookCharacter(character: Model)
		character.ChildAdded:Connect(hookTool)
		for _, c in ipairs(character:GetChildren()) do
			hookTool(c)
		end
	end
	player.CharacterAdded:Connect(hookCharacter)
	if player.Character then
		hookCharacter(player.Character)
	end
	gunEvent.OnClientEvent:Connect(function(kind, a, b)
		if kind == "shot" and typeof(a) == "Vector3" and typeof(b) == "Vector3" then
			snowball(a + Vector3.new(0, 1, 0), b)
		elseif kind == "hit" and typeof(a) == "Vector3" then
			Effects.puff(a, 1)
			Effects.floatText(a + Vector3.new(0, 2, 0), "Ай! 😵", Color3.fromRGB(255, 200, 200))
		elseif kind == "poof" and typeof(a) == "Vector3" then
			Effects.puff(a, 2.5)
			Effects.puff(a + Vector3.new(0, 2, 0), 2)
			Effects.floatText(a + Vector3.new(0, 3, 0), "Пуф! ❄", Color3.fromRGB(200, 235, 255))
			Music.chime(true)
		elseif kind == "capsule" and typeof(a) == "Vector3" then
			Effects.fireworks(10, a + Vector3.new(0, 4, 0), 30, 0.25)
		end
	end)

	-- камера в полёте ракеты: сбоку
	local camOn = false
	local camPos: Vector3? = nil
	local function cameraStep()
		local cf, u = flightCF()
		local cam = workspace.CurrentCamera
		if not cf then
			return
		end
		local pos = cf.Position
		local axis = cf.UpVector
		local side = cf.RightVector
		local want: Vector3
		if u < 0.2 then
			-- взлёт: с земли сбоку
			local from = workspace:GetAttribute("RocketFrom")
			local pad = padPos(from == "lair" and "lair" or "moon")
			want = pad + Vector3.new(70, 18, 30)
		elseif u > 0.85 then
			local from = workspace:GetAttribute("RocketFrom")
			local pad = padPos(from == "lair" and "moon" or "lair")
			want = pad + Vector3.new(70, 22, 30)
		else
			want = pos + side * 55 - axis * 25 + Vector3.new(0, 8, 0)
		end
		camPos = camPos and camPos:Lerp(want, 0.08) or want
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(camPos :: Vector3, pos + axis * 14)
	end
	local function setCam(on: boolean)
		if on == camOn then
			return
		end
		camOn = on
		FirstPerson.setCinematic(on)
		if on then
			camPos = nil
			RunService:BindToRenderStep("RocketCam", Enum.RenderPriority.Camera.Value + 2, cameraStep)
		else
			RunService:UnbindFromRenderStep("RocketCam")
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
	end

	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local camP = cam.CFrame.Position

		-- Луна в небе и атмосфера
		local marker = findNamed("MoonMarker") :: BasePart?
		if marker then
			skyMoon.Adornee = marker
			local dist = (marker.Position - camP).Magnitude
			skyMoon.Enabled = dist > 2600
			local px = (Config.MOON_BALL / dist) * cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2))
			skyMoon.Size = UDim2.fromOffset(math.clamp(px, 30, 2000), math.clamp(px, 30, 2000))
		end
		-- Земля видна из космоса и с Луны
		local edist = (earthAnchor.Position - camP).Magnitude
		skyEarth.Enabled = camP.Y > Config.MOON_C.Y - 1500
		local epx = (5200 / edist) * cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2))
		skyEarth.Size = UDim2.fromOffset(math.clamp(epx, 40, 1400), math.clamp(epx, 40, 1400))
		if not atmo or not atmo.Parent then
			atmo = Lighting:FindFirstChildOfClass("Atmosphere")
			if atmo then
				baseDensity, baseHaze = atmo.Density, atmo.Haze
			end
		end
		if atmo then
			local k = math.clamp((camP.Y - 250) / 1200, 0, 1)
			atmo.Density = baseDensity * (1 - k)
			atmo.Haze = baseHaze * (1 - k)
		end

		-- сила тяжести на Луне
		local root = Util.getRoot(player)
		local onMoon = root ~= nil and root.Position.Y > Config.MOON_C.Y - 800
		workspace.Gravity = onMoon and baseGravity * Config.MOON_GRAVITY or baseGravity
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			if hum:GetAttribute("BaseJump") == nil then
				hum:SetAttribute("BaseJump", hum.JumpHeight)
			end
			if not hum.UseJumpPower then
				-- высота прыжка задана в стадах — на Луне втрое выше
				hum.JumpHeight = (hum:GetAttribute("BaseJump") :: number) * (onMoon and 3 or 1)
			end
		end

		-- ракета в полёте
		local t0 = workspace:GetAttribute("RocketT")
		local from = workspace:GetAttribute("RocketFrom")
		if type(t0) == "number" and type(from) == "string" then
			if flightT ~= t0 then
				if flightModel then
					flightModel:Destroy()
				end
				flightModel = RocketModel.build("FlyingRocket")
				for _, d in ipairs((flightModel :: Model):GetDescendants()) do
					if d:IsA("BasePart") then
						d.CanCollide = false
						d.CanQuery = false
					end
				end
				flightModel.Parent = workspace
				flightT = t0
				setHidden(padRocket("lair"), true)
				setHidden(padRocket("moon"), true)
			end
			local cf, u = flightCF()
			if cf and flightModel then
				flightModel:PivotTo(cf)
				local dt = now() - t0
				RocketModel.engines(flightModel, u < 0.995, dt < 6 or dt > Config.ROCKET_T - 5)
			end
		elseif flightModel then
			flightModel:Destroy()
			flightModel = nil
			flightT = nil
			setHidden(padRocket("lair"), false)
			setHidden(padRocket("moon"), false)
		end

		-- я в ракете
		local mode = player:GetAttribute("Flying")
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = RocketModel.SEATS[player:GetAttribute("Seat") or 1] or RocketModel.SEATS[1]
		if root and humanoid and (mode == "rocket" or mode == "rocketwait") then
			humanoid.PlatformStand = true
			local base: CFrame?
			if mode == "rocket" then
				base = flightCF()
			else
				local pr = padRocket(player:GetAttribute("RocketPad") or "lair")
				base = pr and pr:GetPivot()
			end
			if base then
				root.CFrame = base * seat
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end
		setCam(mode == "rocket")

		-- подписи
		local text = ""
		if mode == "rocketwait" then
			local at = workspace:GetAttribute("RocketLaunch_" .. tostring(player:GetAttribute("RocketPad")))
			if type(at) == "number" then
				text = ("🚀 Старт через %d…"):format(math.max(0, math.ceil(at - now())))
			end
		elseif mode == "rocket" then
			text = "🚀 Летим!"
		elseif Config.moonTool(player) then
			text = ("🌙 Лунная пыль: %d / %d   •   Лунное море: %d / %d"):format(
				math.floor(player:GetAttribute("MoonDust") or 0),
				Config.MOON_BAG,
				workspace:GetAttribute("MoonDone") or 0,
				Config.MOON_SQUARES
			)
		end
		info.Text = text
		info.Visible = text ~= ""

		animateCapsule()
	end)
end

return MoonView
