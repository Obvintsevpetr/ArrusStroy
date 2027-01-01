-- Режим строительства: прозрачная сетка на участке, предметы тянутся мышкой или пальцем.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Placement = require(Shared.Placement)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local C = UI.C

local Build = {}

local player = Players.LocalPlayer
local buildFunc = Remotes.func("Build")
local FLOOR = 0.5 -- верх площадки участка (как на сервере)
local LIFT = 0.45 -- предмет чуть приподнят, пока его тянут
local OK, BAD = Color3.fromRGB(90, 235, 140), Color3.fromRGB(255, 80, 90)

local active = false
local busy = false -- ждём ответ сервера
local plotFolder: Instance? = nil
local plotCF = CFrame.new()
local selected: Model? = nil
local dragging = false
local dragInput: InputObject? = nil
local grab = Vector3.zero -- на сколько центр предмета смещён от точки под курсором
local cur = { x = 0, z = 0, r = 0, ok = true }
local why: string? = nil
local oldSpeed = 16
local faded: { BasePart } = {}
local gridFolder: Folder? = nil

-- ---------------- кнопки ----------------
local bar = UI.frame(UI.gui, UDim2.fromOffset(500, 104), UDim2.new(0.5, -250, 1, -120), C.white, 1)
bar.Visible = false
local hint = UI.panel(bar, UDim2.fromOffset(420, 38), UDim2.fromOffset(40, 0))
UI.text(hint, "🔨 Нажми на предмет и тяни его по клеткам", UDim2.new(1, -24, 1, -14), UDim2.fromOffset(12, 8), C.deep)
local rotate: () -> ()
local rotBtn = UI.button(bar, "🔄 Повернуть [R]", UDim2.fromOffset(240, 54), UDim2.fromOffset(0, 48), C.aqua, C.blue, function()
	rotate()
end)
UI.button(bar, "✅ Готово", UDim2.fromOffset(240, 54), UDim2.fromOffset(260, 48), C.green, Color3.fromRGB(30, 160, 90), function()
	Build.set(false)
end)

-- ---------------- подсветка ----------------
local mark = Instance.new("Part") -- клетки под выбранным предметом
mark.Name = "BuildMark"
mark.Anchored = true
mark.CanCollide = false
mark.CanQuery = false
mark.CanTouch = false
mark.CastShadow = false
mark.Material = Enum.Material.Neon
mark.Transparency = 0.55
local glow = Instance.new("Highlight")
glow.FillTransparency = 0.75
glow.OutlineTransparency = 0
glow.DepthMode = Enum.HighlightDepthMode.Occluded

local function bays(): number
	return player:GetAttribute("Bays") or 1
end

local function items(): Instance?
	return plotFolder and plotFolder:FindFirstChild("Items")
end

-- ---------------- сетка: прозрачные квадраты в один стад ----------------
local function buildGrid()
	local f = Instance.new("Folder")
	f.Name = "BuildGrid"
	local w, d = Config.PLOT_W, Config.PLOT_D
	local function part(size: Vector3, cf: CFrame, t: number)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = C.white
		p.Transparency = t
		p.Size = size
		p.CFrame = plotCF * cf
		p.Parent = f
		return p
	end
	local y = FLOOR + 0.16
	-- сетка только на своей земле
	local right = Config.rightX(bays())
	local wide, mid = right + w / 2, (right - w / 2) / 2
	part(Vector3.new(wide, 0.02, d), CFrame.new(mid, y - 0.03, d / 2), 0.82).Color = Color3.fromRGB(110, 210, 255)
	-- каждая вторая линия ярче, чтобы сетка читалась издалека
	for x = -w / 2, right do
		part(Vector3.new(0.05, 0.02, d), CFrame.new(x, y, d / 2), x % 2 == 0 and 0.45 or 0.75)
	end
	for z = 0, d do
		part(Vector3.new(wide, 0.02, 0.05), CFrame.new(mid, y, z), z % 2 == 0 and 0.45 or 0.75)
	end
	f.Parent = workspace
	gridFolder = f
end

-- крыша и стены здания прозрачные, чтобы видеть, что под ними
local function fadeRoofs()
	for _, name in ipairs({ "Bays", "Base" }) do
		local b = plotFolder and plotFolder:FindFirstChild(name)
		if name == "Base" then
			b = b and b:FindFirstChild("Lobby")
		end
		for _, p in ipairs(b and b:GetDescendants() or {}) do
			if p:IsA("BasePart") and (p.Name == "Wall" or p.Name == "Window" or plotCF:PointToObjectSpace(p.Position).Y > 9) then
				p.LocalTransparencyModifier = p.Name == "Wall" and 0.7 or 0.9
				table.insert(faded, p)
			end
		end
	end
end

-- ---------------- предмет ----------------
local function showItem(lift: boolean)
	local m = selected
	if not m then
		mark.Parent = nil
		glow.Parent = nil
		return
	end
	m:PivotTo(plotCF * CFrame.new(cur.x, FLOOR + (lift and LIFT or 0), cur.z) * CFrame.Angles(0, cur.r * math.pi / 2, 0))
	local id = m:GetAttribute("Id")
	local cx, cz = Placement.cells(id, cur.r)
	local col = cur.ok and OK or BAD
	mark.Size = Vector3.new(cx, 0.04, cz)
	mark.CFrame = plotCF * CFrame.new(cur.x, FLOOR + 0.2, cur.z)
	mark.Color = col
	mark.Parent = workspace
	glow.Adornee = m
	glow.FillColor = col
	glow.OutlineColor = col
	glow.Parent = UI.gui
end

local function check()
	local m, it = selected, items()
	if m and it then
		cur.ok, why = Placement.canPlace(bays(), it, m:GetAttribute("Id"), cur.x, cur.z, cur.r, m)
	end
end

local function reset()
	local m = selected
	if m then
		cur.x, cur.z, cur.r, cur.ok = m:GetAttribute("X"), m:GetAttribute("Z"), m:GetAttribute("R"), true
	end
end

local function select(m: Model?)
	selected = m
	reset()
	showItem(false)
	rotBtn.Parent.Visible = m ~= nil
end

-- отправить новое место на сервер; не подошло — предмет возвращается назад
local function commit()
	local m = selected
	if not m then
		return
	end
	if cur.x == m:GetAttribute("X") and cur.z == m:GetAttribute("Z") and cur.r == m:GetAttribute("R") then
		showItem(false)
		return
	end
	if not cur.ok then
		if why then
			Hud.toast(why, "bad")
		end
		reset()
		showItem(false)
		return
	end
	showItem(false)
	busy = true
	local done, ok, msg = pcall(function()
		return buildFunc:InvokeServer(m, cur.x, cur.z, cur.r)
	end)
	busy = false
	if not (done and ok) then
		if done and msg then
			Hud.toast(msg, "bad")
		end
		if m.Parent and selected == m then
			reset()
			showItem(false)
		elseif m.Parent then
			m:PivotTo(plotCF * CFrame.new(m:GetAttribute("X"), FLOOR, m:GetAttribute("Z")) * CFrame.Angles(0, m:GetAttribute("R") * math.pi / 2, 0))
		end
	end
end

function rotate()
	local m, it = selected, items()
	if not active or busy or not m or not it then
		return
	end
	cur.r = (cur.r + 1) % 4
	local id = m:GetAttribute("Id")
	cur.x, cur.z = Placement.snap(id, cur.x, cur.z, cur.r)
	check()
	if dragging then
		showItem(true)
		return
	end
	-- повёрнутый предмет может не влезть на то же место — чуть сдвигаем
	if not cur.ok then
		local x, z = Placement.nearest(bays(), it, id, cur.x, cur.z, cur.r, m)
		if x and z and (Vector2.new(x, z) - Vector2.new(cur.x, cur.z)).Magnitude <= 4 then
			cur.x, cur.z, cur.ok = x, z, true
		end
	end
	commit()
end

-- ---------------- курсор и палец ----------------
local function floorPoint(pos: Vector3): Vector3?
	local ray = workspace.CurrentCamera:ScreenPointToRay(pos.X, pos.Y)
	local o = plotCF:PointToObjectSpace(ray.Origin)
	local d = plotCF:VectorToObjectSpace(ray.Direction)
	if d.Y > -0.02 then
		return nil
	end
	local t = (FLOOR - o.Y) / d.Y
	return t > 0 and o + d * t or nil
end

local function itemUnder(pos: Vector3): Model?
	local folder = items()
	if not folder then
		return nil
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(pos.X, pos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	local inst: Instance? = hit and hit.Instance
	while inst and inst.Parent ~= folder do
		inst = inst.Parent
	end
	if inst then
		return inst :: Model
	end
	-- промахнулся мимо тонкой детали: берём предмет, на чьи клетки нажали
	local p = floorPoint(pos)
	if p then
		for _, m in ipairs(folder:GetChildren()) do
			local fp = Placement.footprint(m:GetAttribute("Id"), m:GetAttribute("X"), m:GetAttribute("Z"), m:GetAttribute("R"))
			if p.X > fp[1] and p.X < fp[3] and p.Z > fp[2] and p.Z < fp[4] then
				return m :: Model
			end
		end
	end
	return nil
end

local function dragTo(pos: Vector3)
	local m = selected
	local p = floorPoint(pos)
	if not m or not p then
		return
	end
	local x, z = Placement.snap(m:GetAttribute("Id"), p.X + grab.X, p.Z + grab.Z, cur.r)
	if x ~= cur.x or z ~= cur.z then
		cur.x, cur.z = x, z
		check()
		showItem(true)
	end
end

-- пока тянем предмет, камера и персонаж стоят на месте
local function freeze(on: boolean)
	local cam = workspace.CurrentCamera
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if on then
		cam.CameraType = Enum.CameraType.Scriptable
		if hum then
			oldSpeed = hum.WalkSpeed
			hum.WalkSpeed = 0
		end
	else
		cam.CameraType = Enum.CameraType.Custom
		if hum and hum.WalkSpeed == 0 then
			hum.WalkSpeed = oldSpeed
		end
	end
end

local function stopDrag(save: boolean)
	if not dragging then
		return
	end
	dragging = false
	dragInput = nil
	freeze(false)
	if save then
		commit()
	else
		reset()
		showItem(false)
	end
end

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Build.set(on: boolean)
	if on == active then
		return
	end
	if on then
		local index = player:GetAttribute("Plot")
		local plots = workspace:FindFirstChild("Plots")
		if not index or not plots then
			return
		end
		if player:GetAttribute("Carrying") then
			Hud.toast("Сначала положи коробку", "bad")
			return
		end
		plotFolder = plots:FindFirstChild("Plot" .. index)
		plotCF = Config.plotCF(index)
		active = true
		player:SetAttribute("Building", true)
		select(nil)
		buildGrid()
		fadeRoofs()
	else
		stopDrag(false)
		select(nil)
		active = false
		player:SetAttribute("Building", nil)
		if gridFolder then
			gridFolder:Destroy()
			gridFolder = nil
		end
		for _, p in ipairs(faded) do
			p.LocalTransparencyModifier = 0
		end
		table.clear(faded)
	end
	bar.Visible = active
	Hud.tabletButton.Parent.Visible = not active
	-- камера отъезжает, чтобы было видно площадку вокруг
	player.CameraMinZoomDistance = active and 30 or 0.5
	ProximityPromptService.Enabled = not active
end

function Build.start()
	Hud.onBuild = function()
		Build.set(not active)
	end
	local function updKeys()
		rotBtn.Text = (UserInputService.PreferredInput == Enum.PreferredInput.Touch and "🔄 Повернуть" or "🔄 Повернуть [R]")
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updKeys)
	updKeys()
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			Build.set(not active)
			return
		end
		if not active then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			rotate()
		elseif isPointer(input) and not dragging and not busy then
			local m = itemUnder(input.Position)
			if m ~= selected then
				select(m)
			end
			local p = floorPoint(input.Position)
			if m and p then
				grab = Vector3.new(cur.x - p.X, 0, cur.z - p.Z)
				dragging = true
				dragInput = input
				freeze(true)
				showItem(true)
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging or not dragInput then
			return
		end
		if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			dragTo(input.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
			stopDrag(true)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		stopDrag(false)
	end)
	player.CharacterRemoving:Connect(function()
		Build.set(false)
	end)
	player:GetAttributeChangedSignal("Plot"):Connect(function()
		if player:GetAttribute("Plot") == nil then
			Build.set(false)
		end
	end)
	RunService.Heartbeat:Connect(function()
		if active and selected and not selected.Parent then
			stopDrag(false)
			select(nil)
		end
	end)
end

return Build
