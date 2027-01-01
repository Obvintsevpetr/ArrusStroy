-- Вход в игру: сначала выбор сохранения (3 слота), потом облёт участков и выбор места.
-- Пока меню открыто, обычный интерфейс спрятан, а персонаж стоит на месте.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local C = UI.C

local Menu = {}

local player = Players.LocalPlayer
local call = Remotes.func("Menu")

local gui = Instance.new("ScreenGui")
gui.Name = "CarWashMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- всё меню рисуется на холсте 1000×600 и масштабируется под экран (телефон тоже)
local canvas = UI.frame(gui, UDim2.fromOffset(1000, 600), UDim2.fromScale(0.5, 0.5), C.white, 1)
canvas.AnchorPoint = Vector2.new(0.5, 0.5)
local fit = Instance.new("UIScale")
fit.Parent = canvas
local function resize()
	local v = workspace.CurrentCamera.ViewportSize
	fit.Scale = math.clamp(math.min(v.X / 1040, v.Y / 620), 0.35, 1.5)
end

local function outlined(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3?, max: number?): TextLabel
	local t = UI.text(parent, text, size, pos, color or C.white)
	local lim = t:FindFirstChildOfClass("UITextSizeConstraint")
	if lim then
		lim.MaxTextSize = max or 30
	end
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5
	st.Color = C.deep
	st.Parent = t
	return t
end

local slotsPage = UI.frame(canvas, UDim2.fromScale(1, 1), nil, C.white, 1)
local plotPage = UI.frame(canvas, UDim2.fromScale(1, 1), nil, C.white, 1)
plotPage.Visible = false

local open = true
local page = "slots"
local index = 1
local busy = false
local owners: { any } = {}
local camCF = CFrame.new()
local wantCF = CFrame.new()

-- ---------------- камера ----------------
local function plotView(i: number, t: number): CFrame
	local cf = Config.plotCF(i)
	local a = math.sin(t * 0.25) * 0.22
	local center = Vector3.new(-36, 4, 44)
	local eye = center + CFrame.Angles(0, a, 0):VectorToWorldSpace(Vector3.new(-8, 32, -66))
	return cf * CFrame.lookAt(eye, center)
end

local function cityView(t: number): CFrame
	local a = t * 0.05
	return CFrame.lookAt(Vector3.new(math.cos(a) * 300, 170, math.sin(a) * 300), Vector3.new(0, 0, 0))
end

-- светящаяся рамка вокруг участка
local frame = Instance.new("Model")
frame.Name = "LotFrame"
local function showFrame(i: number?)
	frame:ClearAllChildren()
	if not i then
		frame.Parent = nil
		return
	end
	local cf = Config.plotCF(i)
	local w, d = Config.PLOT_W, Config.PLOT_D
	local color = owners[i] and C.red or C.green
	for _, r in ipairs({ { 0, 0, w, 1 }, { 0, d, w, 1 }, { -w / 2, d / 2, 1, d }, { w / 2, d / 2, 1, d } }) do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = 0.15
		p.Size = Vector3.new(r[3], 0.8, r[4])
		p.CFrame = cf * CFrame.new(r[1], 1.1, r[2])
		p.Parent = frame
	end
	frame.Parent = workspace
end

-- ---------------- страница участков ----------------
outlined(plotPage, "Выбери свой участок", UDim2.new(1, 0, 0, 52), UDim2.fromOffset(0, 18), C.white, 46)
outlined(plotPage, "Здесь откроется твоя мойка", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 72), C.aqua, 22)
local card = UI.panel(plotPage, UDim2.fromOffset(500, 190), UDim2.new(0.5, -250, 1, -214))
local plotTitle = UI.text(card, "", UDim2.fromOffset(300, 34), UDim2.fromOffset(100, 22), C.deep)
local plotState = UI.text(card, "", UDim2.fromOffset(300, 24), UDim2.fromOffset(100, 58), C.green, UI.FONT2)
local pickBtn: TextButton
local choose: () -> ()
local go: (number) -> ()
UI.button(card, "<", UDim2.fromOffset(62, 62), UDim2.fromOffset(20, 24), C.sky, C.blue, function()
	go(-1)
end)
UI.button(card, ">", UDim2.fromOffset(62, 62), UDim2.new(1, -82, 0, 24), C.sky, C.blue, function()
	go(1)
end)
pickBtn = UI.button(card, "Выбрать этот участок", UDim2.fromOffset(340, 54), UDim2.new(0.5, -170, 0, 98), C.green, Color3.fromRGB(30, 160, 90), function()
	choose()
end)
UI.text(card, "A / D или стрелки — листать, Enter — выбрать", UDim2.new(1, -40, 0, 18), UDim2.fromOffset(20, 162), Color3.fromRGB(80, 110, 150), UI.FONT2)

local function refresh()
	plotTitle.Text = ("Участок %d / %d"):format(index, Config.PLOTS)
	local who = owners[index]
	plotState.Text = who and ("Занято: %s"):format(who) or "Свободно, бесплатно"
	plotState.TextColor3 = who and C.red or Color3.fromRGB(30, 160, 90)
	pickBtn.Parent.Visible = not who
	showFrame(index)
end

function go(d: number)
	if busy or page ~= "plots" then
		return
	end
	index = (index - 1 + d) % Config.PLOTS + 1
	refresh()
	task.spawn(function()
		local now = call:InvokeServer("plots")
		if type(now) == "table" and open then
			owners = now
			refresh()
		end
	end)
end

local blur = Instance.new("BlurEffect")
blur.Size = 14

local function openPlots()
	owners = call:InvokeServer("plots")
	for i = 1, Config.PLOTS do
		if not owners[i] then
			index = i
			break
		end
	end
	page = "plots"
	slotsPage.Visible = false
	plotPage.Visible = true
	UI.tween(blur, 0.6, { Size = 0 })
	refresh()
end

local function finish()
	open = false
	showFrame(nil)
	RunService:UnbindFromRenderStep("CarWashMenu")
	blur:Destroy()
	gui:Destroy()
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
	UI.gui.Enabled = true
end

function choose()
	if busy or page ~= "plots" or owners[index] then
		return
	end
	busy = true
	pickBtn.Text = "Открываем мойку…"
	local ok = call:InvokeServer("claim", index)
	if ok then
		task.wait(0.5)
		finish()
		return
	end
	busy = false
	pickBtn.Text = "Выбрать этот участок"
	UI.play("bad")
	owners = call:InvokeServer("plots")
	refresh()
end

-- ---------------- страница сохранений ----------------
outlined(slotsPage, "🚗 My Car Wash Tycoon", UDim2.new(1, 0, 0, 64), UDim2.fromOffset(0, 46), C.white, 56)
outlined(slotsPage, "Выбери сохранение или начни новую мойку", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 114), C.aqua, 24)
local loading = outlined(slotsPage, "Загружаем сохранения…", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 300), C.white, 28)
local row = UI.frame(slotsPage, UDim2.fromOffset(960, 330), UDim2.fromOffset(20, 180), C.white, 1)

local function agoText(sec: number): string
	if sec < 60 then
		return "Играл только что"
	elseif sec < 3600 then
		return ("Играл %d мин назад"):format(sec // 60)
	elseif sec < 86400 then
		return ("Играл %d ч назад"):format(sec // 3600)
	end
	return ("Играл %d дн назад"):format(sec // 86400)
end

local loadSlots: () -> ()

local function slotCard(i: number, s: any)
	local f = UI.panel(row, UDim2.fromOffset(300, 320), UDim2.fromOffset((i - 1) * 330, 0))
	local head = UI.frame(f, UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 14), C.white)
	UI.corner(head, 14)
	UI.grad(head, C.sky, C.blue, 90)
	UI.text(head, ("Сохранение %d"):format(i), UDim2.new(1, -20, 1, -10), UDim2.fromOffset(10, 5), C.white)
	local function play()
		if busy then
			return
		end
		busy = true
		local ok = call:InvokeServer("play", i)
		busy = false
		if ok then
			openPlots()
		else
			UI.play("bad")
			loadSlots()
		end
	end
	if s.empty then
		UI.text(f, s.failed and "⚠️" or "🧽", UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 84), C.deep):FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 64
		UI.text(f, s.failed and "Не загрузилось" or "Пустой слот", UDim2.new(1, -30, 0, 30), UDim2.fromOffset(15, 164), Color3.fromRGB(90, 120, 160))
		if not s.failed then
			UI.button(f, "Новая мойка", UDim2.new(1, -40, 0, 56), UDim2.new(0, 20, 1, -78), C.aqua, C.blue, play)
		end
		return
	end
	local money = UI.text(f, ("💵 $%d"):format(s.money), UDim2.new(1, -30, 0, 44), UDim2.fromOffset(15, 64), Color3.fromRGB(30, 160, 90))
	money:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 40
	UI.text(f, ("Уровень %d · День %d"):format(s.level, s.day), UDim2.new(1, -30, 0, 24), UDim2.fromOffset(15, 114), C.deep)
	UI.text(f, ("Рейтинг %.1f · Машин: %d"):format(s.rating, s.cars), UDim2.new(1, -30, 0, 22), UDim2.fromOffset(15, 142), C.orange)
	UI.text(f, agoText(s.ago), UDim2.new(1, -30, 0, 18), UDim2.fromOffset(15, 168), Color3.fromRGB(100, 125, 160), UI.FONT2)
	UI.button(f, "Играть", UDim2.new(1, -40, 0, 56), UDim2.fromOffset(20, 198), C.green, Color3.fromRGB(30, 160, 90), play)
	local sure = false
	local del: TextButton
	del = UI.button(f, "Удалить", UDim2.new(1, -120, 0, 34), UDim2.fromOffset(60, 268), C.red, Color3.fromRGB(190, 40, 60), function()
		if busy then
			return
		end
		if not sure then
			sure = true
			del.Text = "Точно удалить?"
			task.delay(3, function()
				if del.Parent then
					sure = false
					del.Text = "Удалить"
				end
			end)
			return
		end
		busy = true
		call:InvokeServer("delete", i)
		busy = false
		loadSlots()
	end)
end

function loadSlots()
	row:ClearAllChildren()
	loading.Visible = true
	local list = call:InvokeServer("slots")
	loading.Visible = false
	for i, s in ipairs(list) do
		slotCard(i, s)
	end
end

function Menu.start()
	UI.gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	blur.Parent = Lighting
	resize()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	-- персонаж ждёт на месте, пока игрок выбирает
	local function hold(ch: Model)
		local root = ch:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if root and open then
			root.Anchored = true
		end
	end
	if player.Character then
		task.spawn(hold, player.Character)
	end
	player.CharacterAdded:Connect(hold)
	local t = 0
	camCF = cityView(0)
	RunService:BindToRenderStep("CarWashMenu", Enum.RenderPriority.Camera.Value + 2, function(dt)
		t += dt
		wantCF = page == "plots" and plotView(index, t) or cityView(t)
		camCF = camCF:Lerp(wantCF, 1 - math.exp(-dt * (page == "plots" and 3 or 6)))
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = camCF
	end)
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not open or page ~= "plots" then
			return
		end
		local k = input.KeyCode
		if k == Enum.KeyCode.A or k == Enum.KeyCode.Left then
			go(-1)
		elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right then
			go(1)
		elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter then
			choose()
		end
	end)
	task.spawn(loadSlots)
end

return Menu
