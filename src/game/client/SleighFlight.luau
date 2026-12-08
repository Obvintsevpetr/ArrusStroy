-- Полёт на санях у игрока.
-- "santa": игрок сидит в санях Деда Мороза и летит с ним один круг (купил у киоска за монеты).
-- "own": свои сани (Game Pass) — кнопка 🛷 справа у кнопки звука. Управление: куда смотрит камера +
-- WASD / джойстик; Пробел или E — вверх, Q или Ctrl — вниз (на телефоне — кнопки ⬆ ⬇).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local UIKit = require(Shared.UIKit)
local Util = require(Shared.Util)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)
local SleighModel = require(Shared.SleighModel)
local SantaFlight = require(script.Parent.SantaFlight)
local StoryPath = require(Shared.StoryPath)

local sleighFunc = Remotes.func("Sleigh")
local player = Players.LocalPlayer

local SleighFlight = {}

local busy = false
local function request(action: string, arg: any?)
	if busy then
		return
	end
	busy = true
	local ok, okFlag, message = pcall(function()
		return sleighFunc:InvokeServer(action, arg)
	end)
	busy = false
	if ok and message and message ~= "" then
		UIKit.toast(message, okFlag and Color3.fromRGB(30, 100, 60) or Color3.fromRGB(110, 30, 40))
	end
	if ok and okFlag and action == "ride" then
		Music.chime(true)
	end
end

-- Земля под точкой (без персонажа и саней)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function groundAt(x: number, z: number, y: number?): (number, boolean)
	local list: { Instance } = {}
	if player.Character then
		table.insert(list, player.Character)
	end
	local map = workspace:FindFirstChild("Map")
	for _, name in ipairs({ "Sleighs", "Vehicles", "Train", "Border", "Attractions" }) do
		local f = map and map:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	local snow = workspace:FindFirstChild("ClientSnow")
	if snow then
		table.insert(list, snow)
	end
	params.FilterDescendantsInstances = list
	local fromY = math.max(600, (y or 0) + 20)
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -(fromY + 100), 0), params)
	return hit and hit.Position.Y or 0, hit ~= nil
end

function SleighFlight.start(gui: ScreenGui)
	-- ---------- кнопки ----------
	local flyBtn = UIKit.button({
		Name = "SleighToggle",
		Size = UDim2.fromOffset(54, 54),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -74, 0, 12),
		BackgroundColor3 = Color3.fromRGB(170, 30, 40),
		Text = "🛷",
		Visible = false,
		Parent = gui,
	}, function()
		request("fly")
	end)
	UIKit.autoScale(flyBtn)

	-- пассажир: кнопка «выпрыгнуть» (на ПК — Пробел)
	local leaveBtn = UIKit.button({
		Name = "SleighLeave",
		Size = UDim2.fromOffset(170, 54),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		BackgroundColor3 = Color3.fromRGB(170, 30, 40),
		Text = "🪂 Выпрыгнуть",
		Visible = false,
		Parent = gui,
	}, function()
		request("leave")
	end)
	UIKit.autoScale(leaveBtn)

	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local vertical = 0 -- -1 вниз, 1 вверх (кнопки и клавиши)
	local held = { up = false, down = false }
	local function updVertical()
		local kUp = UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E)
		local kDown = UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		vertical = ((kUp or held.up) and 1 or 0) - ((kDown or held.down) and 1 or 0)
	end
	local function holdButton(text: string, pos: UDim2, key: string): TextButton
		local b = UIKit.button({
			Size = UDim2.fromOffset(70, 70),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = pos,
			BackgroundColor3 = UIKit.DARK,
			BackgroundTransparency = 0.25,
			Text = text,
			Visible = false,
			Parent = gui,
		}, function() end)
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				held[key] = true
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				held[key] = false
			end
		end)
		UIKit.autoScale(b)
		return b
	end
	local upBtn = holdButton("⬆", UDim2.new(1, -16, 0.42, 0), "up")
	local downBtn = holdButton("⬇", UDim2.new(1, -16, 0.42, 84), "down")
	local hint = UIKit.label({
		Size = UDim2.fromOffset(620, 30),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Text = "🛷 Лети туда, куда смотришь  •  Пробел/E — вверх  •  Q/Ctrl — вниз  •  🛷 — приземлиться",
		TextColor3 = Color3.fromRGB(255, 230, 160),
		Visible = false,
		Parent = gui,
	})
	hint.TextStrokeTransparency = 0.3
	UIKit.autoScale(hint)

	local function refreshButtons()
		local mode = player:GetAttribute("Flying")
		flyBtn.Visible = player:GetAttribute("PassSleigh") == true and not workspace:GetAttribute("Victory")
		flyBtn.Text = mode == "own" and "🛬" or "🛷"
		upBtn.Visible = mode == "own" and touch
		downBtn.Visible = mode == "own" and touch
		hint.Visible = mode == "own" and not touch
		leaveBtn.Visible = mode == "passenger"
	end
	player:GetAttributeChangedSignal("PassSleigh"):Connect(refreshButtons)
	refreshButtons()

	-- киоск Деда Мороза на базе, сани в логово и обратно
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "SantaPrompt" then
			request("ride")
		elseif prompt.Name == "TripPrompt" then
			request("trip")
		elseif prompt.Name == "TripHomePrompt" then
			request("triphome")
		end
	end)

	-- надписи у саней в логово: «пока недоступно» до прохождения финальной миссии
	local function unlocked(): boolean
		return player:GetAttribute("StoryDone") == true or workspace:GetAttribute("StoryDone") == true
	end
	local function refreshTrip()
		local map = workspace:FindFirstChild("Map")
		local sleigh = map and map:FindFirstChild("TripSleigh")
		if not sleigh then
			return
		end
		local open = unlocked()
		local prompt = sleigh:FindFirstChild("TripPrompt", true) :: ProximityPrompt?
		if prompt then
			prompt.ObjectText = open and "✅ Бесплатно" or "🔒 Пока недоступно"
		end
		local status = sleigh:FindFirstChild("TripStatus", true) :: TextLabel?
		if status then
			status.Text = open and "✅ Доступно! Нажми, чтобы полететь" or "🔒 Пока недоступно — пройди финальную миссию"
			status.TextColor3 = open and Color3.fromRGB(150, 255, 170) or Color3.fromRGB(255, 150, 150)
		end
	end
	player:GetAttributeChangedSignal("StoryDone"):Connect(refreshTrip)
	workspace:GetAttributeChangedSignal("StoryDone"):Connect(refreshTrip)
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		if map then
			map:WaitForChild("TripSleigh", 30)
		end
		refreshTrip()
	end)

	-- свободные места у киоска Деда Мороза
	local function refreshKiosk()
		local map = workspace:FindFirstChild("Map")
		local prompt = map and map:FindFirstChild("SantaPrompt", true) :: ProximityPrompt?
		if not prompt then
			return
		end
		local free = workspace:GetAttribute("SantaFree") or 3
		if free > 0 then
			prompt.ObjectText = ("💰 %s • мест: %d"):format(Util.format(Config.SANTA_RIDE_PRICE), free)
		else
			prompt.ObjectText = "🔒 Все места заняты"
		end
	end
	workspace:GetAttributeChangedSignal("SantaFree"):Connect(refreshKiosk)
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		for _ = 1, 30 do
			if map and map:FindFirstChild("SantaPrompt", true) then
				break
			end
			task.wait(1)
		end
		refreshKiosk()
	end)

	-- ---------- полёт ----------
	local mode: string? = nil
	local pos = Vector3.zero
	local vel = Vector3.zero
	local yaw = 0

	local function humanoidAndRoot(): (Humanoid?, BasePart?)
		local character = player.Character
		return character and character:FindFirstChildOfClass("Humanoid"), character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end

	local function land(toBase: boolean)
		local humanoid, root = humanoidAndRoot()
		if root then
			local x, z = root.Position.X, root.Position.Z
			local gy, found = groundAt(x, z, root.Position.Y)
			if toBase or not found then
				x, z = 0, 12
				gy = groundAt(x, z)
			end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(x, gy + 4, z) * CFrame.Angles(0, yaw, 0)
		end
		if humanoid then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end

	player:GetAttributeChangedSignal("Flying"):Connect(function()
		local new = player:GetAttribute("Flying")
		local old = mode
		mode = new
		refreshButtons()
		local humanoid, root = humanoidAndRoot()
		if new and humanoid and root then
			humanoid.PlatformStand = true
			if new == "own" then
				pos = root.Position + Vector3.new(0, 10, 0)
				vel = Vector3.zero
				local look = root.CFrame.LookVector
				yaw = math.atan2(-look.X, -look.Z)
			end
		elseif not new and (old == "trip" or old == "triphome") then
			-- прилетели: встаём рядом с санями
			local dest = old == "trip" and Config.TRIP_LAIR or Config.TRIP_POS
			if root and humanoid then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(dest + Vector3.new(9, 4, 0))
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		elseif not new and (old == "rocket" or old == "rocketwait") then
			-- ракета: сервер сам ставит на площадку
			if humanoid then
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		elseif not new and old then
			land(old == "santa")
			if old == "santa" then
				UIKit.toast("🎅 Спасибо, что летал с Дедом Морозом! С Новым годом!", Color3.fromRGB(150, 30, 40))
			end
		end
	end)
	player.CharacterAdded:Connect(function()
		mode = nil
		refreshButtons()
	end)
	workspace:GetAttributeChangedSignal("Victory"):Connect(refreshButtons)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed then
			updVertical()
			if mode == "passenger" and input.KeyCode == Enum.KeyCode.Space then
				request("leave")
			end
		end
	end)

	-- запрыгнуть в чужие сани: прыжок к свободному месту в санях игрока, который летит сам
	local lastBoard = 0
	RunService.Heartbeat:Connect(function()
		if mode or os.clock() - lastBoard < 1 then
			return
		end
		local humanoid, root = humanoidAndRoot()
		if not humanoid or not root then
			return
		end
		local st = humanoid:GetState()
		if st ~= Enum.HumanoidStateType.Jumping and st ~= Enum.HumanoidStateType.Freefall then
			return
		end
		local map = workspace:FindFirstChild("Map")
		local sleighs = map and map:FindFirstChild("Sleighs")
		if not sleighs then
			return
		end
		for _, m in ipairs(sleighs:GetChildren()) do
			local id = tonumber(string.match(m.Name, "^Sleigh_(%d+)$"))
			local owner = id and id ~= player.UserId and Players:GetPlayerByUserId(id)
			if owner and owner:GetAttribute("Flying") == "own" and m:IsA("Model") then
				local pivot = m:GetPivot()
				for _, seat in ipairs(SleighModel.SEATS) do
					if (root.Position - (pivot * seat).Position).Magnitude < 6 then
						lastBoard = os.clock()
						task.spawn(request, "board", id)
						return
					end
				end
			end
		end
	end)
	UserInputService.InputEnded:Connect(function()
		updVertical()
	end)

	RunService.RenderStepped:Connect(function(dt)
		if not mode then
			return
		end
		if mode == "rocket" or mode == "rocketwait" then
			return -- ракетой управляет MoonView
		end
		local humanoid, root = humanoidAndRoot()
		if not humanoid or not root then
			return
		end
		humanoid.PlatformStand = true
		if mode == "trip" or mode == "triphome" then
			local cf = StoryPath.trip(mode, player:GetAttribute("FlyT") or 0, workspace:GetServerTimeNow())
			root.CFrame = cf * SleighModel.SEAT
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			return
		end
		if mode == "passenger" and root:FindFirstChild("PassengerWeld") then
			-- приварен к саням на сервере: летим вместе с ними сами по себе
			local m0 = root:FindFirstChild("PassengerWeld") :: Weld
			if m0.Part0 then
				yaw = select(2, root.CFrame:ToEulerAnglesYXZ())
			end
			return
		end
		if mode == "passenger" then
			local owner = Players:GetPlayerByUserId(player:GetAttribute("RideWith") or 0)
			local map = workspace:FindFirstChild("Map")
			local sleighs = map and map:FindFirstChild("Sleighs")
			local m = owner and sleighs and sleighs:FindFirstChild("Sleigh_" .. owner.UserId) :: Model?
			if m then
				if not m:GetAttribute("NoCollideLocal") then
					m:SetAttribute("NoCollideLocal", true)
					for _, d in ipairs(m:GetDescendants()) do
						if d:IsA("BasePart") then
							d.CanCollide = false
						end
					end
				end
				root.CFrame = m:GetPivot() * (SleighModel.SEATS[player:GetAttribute("Seat") or 1] or SleighModel.PASSENGER)
				yaw = select(2, root.CFrame:ToEulerAnglesYXZ())
			end
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			return
		end
		if mode == "santa" then
			local cf = SantaFlight.cframeAt(workspace:GetServerTimeNow()) * (SleighModel.SEATS[player:GetAttribute("Seat") or 1] or SleighModel.PASSENGER)
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			return
		end
		-- свои сани
		updVertical()
		local cam = workspace.CurrentCamera
		local move = humanoid.MoveDirection
		local look = cam.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-flat.Z, 0, flat.X)
		local f, s = move:Dot(flat), move:Dot(right)
		local want = look * f + cam.CFrame.RightVector * s + Vector3.new(0, vertical, 0)
		if want.Magnitude > 1 then
			want = want.Unit
		end
		vel = vel:Lerp(want * Config.FLY_SPEED, math.clamp(dt * 3, 0, 1))
		pos += vel * dt
		-- не выше неба, не ниже земли, не дальше железной дороги
		-- над долиной — до железной дороги; выше 400 стадов — открытый космос (можно долететь до Луны),
		-- но вне долины ниже 400 не опуститься (кроме Луны)
		local c = Config.VALLEY_C
		local flatPos = Vector3.new(pos.X - c.X, 0, pos.Z - c.Z)
		local maxR = Config.BORDER_R - 12
		local nearMoon = (pos - Config.MOON_C).Magnitude < Config.MOON_R * 3
		local minY = 5
		if flatPos.Magnitude > maxR and not nearMoon then
			if pos.Y < 400 then
				if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(c.X, 0, c.Z)).Magnitude < maxR + 60 then
					flatPos = flatPos.Unit * maxR -- у края долины — упираемся в стену
					vel = Vector3.new(0, vel.Y, 0)
				else
					minY = 400
				end
			end
		end
		local gy, found = groundAt(c.X + flatPos.X, c.Z + flatPos.Z, pos.Y)
		if found then
			minY = math.max(minY, gy + 5)
		end
		pos = Vector3.new(c.X + flatPos.X, math.clamp(pos.Y, minY, Config.MOON_C.Y + 1500), c.Z + flatPos.Z)
		-- сани всегда смотрят туда же, куда камера (плавно поворачиваются)
		local camYaw = math.atan2(-flat.X, -flat.Z)
		local dy = (camYaw - yaw + math.pi) % (2 * math.pi) - math.pi
		local turn = math.clamp(dy, -1, 1) * math.clamp(dt * 6, 0, 1)
		yaw += turn
		local bank = math.clamp(-s * 0.35 - turn / math.max(dt, 1e-3) * 0.08, -0.45, 0.45)
		local pitch = math.clamp(math.asin(math.clamp(look.Y, -1, 1)) * math.max(f, 0) + vertical * 0.2, -0.5, 0.5)
		root.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, bank)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)
end

return SleighFlight
