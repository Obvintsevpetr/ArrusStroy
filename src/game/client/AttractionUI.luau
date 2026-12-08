-- Развлечения возле базы (после прохождения финальной миссии): кнопка 🎡, каталог,
-- режим расстановки с полупрозрачным образцом, а также анимация поставленных развлечений
-- (карусели крутятся, качели качаются, батут подбрасывает, салютная установка стреляет).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)
local AttractionModels = require(Shared.AttractionModels)
local FirstPerson = require(script.Parent.FirstPerson)
local Effects = require(script.Parent.Effects)

local attrFunc = Remotes.func("Attraction")
local player = Players.LocalPlayer

local AttractionUI = {}

local function isOwner(): boolean
	return workspace:GetAttribute("StoryDone") == true and workspace:GetAttribute("OwnerId") == player.UserId
end

-- ---------------- Анимация поставленных развлечений ----------------
type Rotor = { model: Model, pivot: CFrame, mode: string, axis: string, speed: number, cabins: { { part: BasePart, rot: CFrame } } }
local rotors: { Rotor } = {}
local fountains: { BasePart } = {}
local prompts: { ProximityPrompt } = {}

local function track(m: Instance)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Rotor" and d.PrimaryPart then
			local cabins = {}
			for _, c in ipairs(d:GetDescendants()) do
				if c:IsA("BasePart") and c.Name == "Cabin" then
					table.insert(cabins, { part = c, rot = c.CFrame.Rotation })
				end
			end
			table.insert(rotors, {
				model = d,
				pivot = d:GetPivot(),
				mode = d:GetAttribute("Mode") or "spin",
				axis = d:GetAttribute("Axis") or "Y",
				speed = d:GetAttribute("Speed") or 0.5,
				cabins = cabins,
			})
		elseif d:IsA("BasePart") and d.Name == "Bouncer" then
			d.Touched:Connect(function(hit)
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and hit:IsDescendantOf(char) then
					local v = root.AssemblyLinearVelocity
					if v.Y < 40 then
						root.AssemblyLinearVelocity = Vector3.new(v.X, 85, v.Z)
					end
				end
			end)
		elseif d:IsA("BasePart") and d.Name == "FireworkFountain" then
			table.insert(fountains, d)
		elseif d:IsA("ProximityPrompt") and d.Name == "RemoveAttraction" then
			d.Enabled = isOwner()
			table.insert(prompts, d)
		end
	end
end

local function axisAngles(axis: string, a: number): CFrame
	if axis == "X" then
		return CFrame.Angles(a, 0, 0)
	elseif axis == "Z" then
		return CFrame.Angles(0, 0, a)
	end
	return CFrame.Angles(0, a, 0)
end

local function animate()
	local t = workspace:GetServerTimeNow()
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	for i = #rotors, 1, -1 do
		local r = rotors[i]
		if not r.model.Parent then
			table.remove(rotors, i)
		elseif (r.pivot.Position - camPos).Magnitude < 450 then
			local a = if r.mode == "swing" then math.sin(t * r.speed * 2) * 0.7 else t * r.speed
			r.model:PivotTo(r.pivot * axisAngles(r.axis, a))
			for _, c in ipairs(r.cabins) do
				c.part.CFrame = CFrame.new(c.part.Position) * c.rot
			end
		end
	end
end

local function fountainLoop()
	while true do
		task.wait(4 + math.random() * 3)
		local cam = workspace.CurrentCamera
		for i = #fountains, 1, -1 do
			local f = fountains[i]
			if not f.Parent then
				table.remove(fountains, i)
			elseif cam and (f.Position - cam.CFrame.Position).Magnitude < 260 then
				Effects.fireworks(3, f.Position, 2, 0.35)
			end
		end
	end
end

-- ---------------- Расстановка ----------------
local placing: { key: string, ghost: Model, rot: number, x: number, z: number, ok: boolean, hl: Highlight }? = nil
local tapPos: Vector2? = nil
local bar: Frame
local hint: TextLabel

local function stopPlacing()
	if placing then
		placing.ghost:Destroy()
		placing = nil
	end
	bar.Visible = false
	FirstPerson.setFree("attrplace", false)
end

local function startPlacing(key: string)
	stopPlacing()
	local ghost = AttractionModels.build(key, true)
	if not ghost then
		return
	end
	for _, d in ipairs(ghost:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			if d.Transparency < 1 then
				d.Transparency = math.max(d.Transparency, 0.45)
			end
		elseif d:IsA("ProximityPrompt") or d:IsA("Light") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	local hl = Util.new("Highlight", {
		FillTransparency = 0.6,
		OutlineTransparency = 0.2,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Parent = ghost,
	})
	ghost.Parent = workspace
	tapPos = nil
	placing = { key = key, ghost = ghost, rot = 0, x = 0, z = 0, ok = false, hl = hl }
	bar.Visible = true
	FirstPerson.setFree("attrplace", true)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function updateGhost()
	local p = placing
	if not p then
		return
	end
	local cam = workspace.CurrentCamera
	local screen = tapPos or UserInputService:GetMouseLocation()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not tapPos then
		screen = cam.ViewportSize / 2
	end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local ignore: { Instance } = { p.ghost }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local pos: Vector3
	if hit then
		pos = hit.Position
	elseif ray.Direction.Y < -0.01 then
		pos = ray.Origin + ray.Direction * (-ray.Origin.Y / ray.Direction.Y)
	else
		return
	end
	local x, z = math.floor(pos.X + 0.5), math.floor(pos.Z + 0.5)
	p.x, p.z = x, z
	local count = workspace:GetAttribute("AttrCount") or 0
	p.ok = Vector3.new(x, 0, z).Magnitude <= Config.ATTR_R and count < Config.ATTR_MAX
	p.ghost:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(p.rot), 0))
	p.hl.FillColor = p.ok and Color3.fromRGB(70, 230, 110) or Color3.fromRGB(240, 60, 60)
	p.hl.OutlineColor = p.hl.FillColor
	if count >= Config.ATTR_MAX then
		hint.Text = ("Больше %d развлечений не поместится"):format(Config.ATTR_MAX)
	elseif not p.ok then
		hint.Text = "Слишком далеко от базы"
	else
		hint.Text = ("Поставлено: %d / %d"):format(count, Config.ATTR_MAX)
	end
end

local busy = false
local function place()
	local p = placing
	if not p or busy then
		return
	end
	if not p.ok then
		UIKit.toast(hint.Text, Color3.fromRGB(110, 30, 40))
		return
	end
	busy = true
	local ok, okFlag, message = pcall(function()
		return attrFunc:InvokeServer("place", p.key, p.x, p.z, p.rot)
	end)
	busy = false
	if ok and message and message ~= "" then
		UIKit.toast(message, okFlag and Color3.fromRGB(30, 100, 60) or Color3.fromRGB(110, 30, 40))
	end
	if ok and okFlag then
		Music.chime(true)
		stopPlacing()
	end
end

local function rotate()
	if placing then
		placing.rot = (placing.rot + 45) % 360
	end
end

-- ---------------- Окно каталога ----------------
local function buildCatalog(gui: ScreenGui): Frame
	local window = UIKit.panel({
		Name = "AttrCatalog",
		Size = UDim2.fromOffset(620, 440),
		Position = UDim2.fromScale(0.5, 0.52),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	local scale = Util.new("UIScale", { Parent = window })
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, vp.X / 660, vp.Y / 490)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	UIKit.label({
		Size = UDim2.new(1, -90, 0, 38),
		Position = UDim2.fromOffset(16, 10),
		Text = "🎡 Развлечения для курорта",
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 6,
		Parent = window,
	})
	UIKit.label({
		Size = UDim2.new(1, -32, 0, 22),
		Position = UDim2.fromOffset(16, 48),
		Text = "Выбери и поставь возле базы. Убрать — подойди и удерживай E",
		TextColor3 = Color3.fromRGB(200, 215, 240),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 6,
		Parent = window,
	})
	UIKit.button({
		Size = UDim2.fromOffset(44, 44),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Text = "✖",
		ZIndex = 6,
		Parent = window,
	}, function()
		window.Visible = false
	end)
	local grid = Util.new("Frame", {
		Size = UDim2.new(1, -32, 1, -92),
		Position = UDim2.fromOffset(16, 80),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = window,
	})
	Util.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(140, 80),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	for i, a in ipairs(Config.Attractions) do
		local cell = UIKit.button({
			LayoutOrder = i,
			BackgroundColor3 = Color3.fromRGB(40, 60, 105),
			Text = "",
			ZIndex = 6,
			Parent = grid,
		}, function()
			window.Visible = false
			startPlacing(a.Key)
		end)
		UIKit.label({
			Size = UDim2.new(1, 0, 0.55, 0),
			Text = a.Icon,
			ZIndex = 7,
			Parent = cell,
		})
		UIKit.label({
			Size = UDim2.new(1, 0, 0.42, 0),
			Position = UDim2.fromScale(0, 0.58),
			Text = a.Name,
			ZIndex = 7,
			Parent = cell,
		})
	end
	return window
end

function AttractionUI.start(gui: ScreenGui)
	local catalog = buildCatalog(gui)
	FirstPerson.watch(catalog, "attrcatalog")

	local btn = UIKit.button({
		Name = "AttrButton",
		Size = UDim2.fromOffset(54, 54),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -136, 0, 12),
		BackgroundColor3 = Color3.fromRGB(120, 60, 170),
		Text = "🎡",
		Visible = false,
		Parent = gui,
	}, function()
		if placing then
			stopPlacing()
		end
		catalog.Visible = not catalog.Visible
	end)
	UIKit.autoScale(btn)

	-- ⚡ тест для автора игры: сразу убрать весь снег
	local devBtn = UIKit.button({
		Name = "DevClear",
		Size = UDim2.fromOffset(54, 54),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -198, 0, 12),
		BackgroundColor3 = Color3.fromRGB(200, 140, 20),
		Text = "⚡",
		Visible = false,
		Parent = gui,
	}, function()
		Remotes.event("DevClear"):FireServer()
	end)
	UIKit.autoScale(devBtn)
	local function devRefresh()
		devBtn.Visible = player:GetAttribute("IsCreator") == true and workspace:GetAttribute("Story") == nil
	end
	player:GetAttributeChangedSignal("IsCreator"):Connect(devRefresh)
	workspace:GetAttributeChangedSignal("Story"):Connect(devRefresh)
	devRefresh()

	-- нижняя панель режима расстановки
	bar = UIKit.panel({
		Name = "AttrPlaceBar",
		Size = UDim2.fromOffset(470, 104),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		BackgroundTransparency = 0.1,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	UIKit.autoScale(bar)
	hint = UIKit.label({
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.fromOffset(10, 6),
		Text = "",
		ZIndex = 6,
		Parent = bar,
	})
	local function barBtn(text: string, x: number, color: Color3, fn: () -> ())
		UIKit.button({
			Size = UDim2.fromOffset(142, 54),
			Position = UDim2.fromOffset(x, 42),
			BackgroundColor3 = color,
			Text = text,
			ZIndex = 6,
			Parent = bar,
		}, fn)
	end
	barBtn("↻ Повернуть", 10, Color3.fromRGB(60, 90, 160), rotate)
	barBtn("✔ Поставить", 164, Color3.fromRGB(40, 150, 80), place)
	barBtn("✖ Отмена", 318, Color3.fromRGB(150, 40, 50), stopPlacing)

	local function refresh()
		local own = isOwner()
		btn.Visible = own
		if not own then
			catalog.Visible = false
			stopPlacing()
		end
		for i = #prompts, 1, -1 do
			if prompts[i].Parent then
				prompts[i].Enabled = own
			else
				table.remove(prompts, i)
			end
		end
	end
	workspace:GetAttributeChangedSignal("StoryDone"):Connect(refresh)
	workspace:GetAttributeChangedSignal("OwnerId"):Connect(refresh)
	refresh()

	UserInputService.InputBegan:Connect(function(input, processed)
		if not placing then
			return
		end
		if input.KeyCode == Enum.KeyCode.R and not processed then
			rotate()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			stopPlacing()
		elseif not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			place()
		elseif not processed and input.UserInputType == Enum.UserInputType.Touch then
			tapPos = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.TouchMoved:Connect(function(input, processed)
		if placing and not processed then
			tapPos = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)

	-- поставленные развлечения
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 60)
		local folder = map and map:WaitForChild("Attractions", 60)
		if not folder then
			return
		end
		for _, m in ipairs(folder:GetChildren()) do
			track(m)
		end
		folder.ChildAdded:Connect(function(m)
			task.wait(0.3) -- дождаться всех деталей
			track(m)
		end)
	end)
	RunService.RenderStepped:Connect(function()
		animate()
		updateGhost()
	end)
	task.spawn(fountainLoop)
end

return AttractionUI
