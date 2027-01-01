-- Подсказки без слов: ряд крупных картинок «что сделать», стрелки по полу к нужному месту
-- и рука, которая показывает, какую кнопку нажать. Сами смотрят, что у игрока уже есть.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local Art = require(script.Parent.Art)
local C = UI.C

local Hints = {}
Hints.wanted = {} :: { string } -- что сейчас нужно купить (планшет подсвечивает)
Hints.onTablet = nil :: (() -> boolean)?

local player = Players.LocalPlayer

-- ---------------- ряд картинок ----------------
local panel = UI.panel(UI.gui, UDim2.fromOffset(400, 108), UDim2.new(0.5, 0, 0, 104))
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Visible = false
local row = UI.frame(panel, UDim2.new(1, -20, 1, -16), UDim2.fromOffset(10, 12), C.white, 1)
local list = UI.list(row, 8, true, Enum.HorizontalAlignment.Center)
list.VerticalAlignment = Enum.VerticalAlignment.Center

-- что рисовать: { icon?, item?, key?, done? } или строка-значок между ними
type Pic = { icon: string?, item: string?, key: string?, done: boolean? }
local shown = ""
local function draw(pics: { any })
	local sig = ""
	for _, p in ipairs(pics) do
		sig ..= type(p) == "string" and p or (p.icon or p.item or "") .. (p.key or "") .. tostring(p.done) .. "|"
	end
	if sig == shown then
		return
	end
	shown = sig
	for _, c in ipairs(row:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local w = 24
	for i, p in ipairs(pics) do
		if type(p) == "string" then
			local t = UI.text(row, p, UDim2.fromOffset(34, 40), nil, C.orange)
			t.LayoutOrder = i
			w += 42
		else
			local f = UI.frame(row, UDim2.fromOffset(82, 82), nil, C.white)
			f.LayoutOrder = i
			UI.corner(f, 24)
			UI.grad(f, p.done and Color3.fromRGB(200, 250, 215) or Color3.fromRGB(225, 246, 255), p.done and C.green or C.sky, 90)
			UI.stroke(f, C.white, 4, 0)
			if p.item then
				Art.item(f, p.item, UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.07, 0.05))
			else
				local t = UI.text(f, p.icon or "", UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.13, 0.1), C.white)
				local lim = t:FindFirstChildOfClass("UITextSizeConstraint")
				if lim then
					lim.MaxTextSize = 56
				end
			end
			if p.done then
				UI.text(f, "✔", UDim2.fromOffset(34, 34), UDim2.new(1, -30, 1, -32), Color3.fromRGB(20, 140, 70)).ZIndex = 3
			elseif p.key and Art.keys() then
				Art.key(f, p.key, 32, UDim2.new(1, -26, 1, -28)).ZIndex = 3
			end
			w += 90
		end
	end
	panel.Size = UDim2.fromOffset(w, 108)
	local sc = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = panel
	sc.Scale = 0.7
	UI.tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- ---------------- стрелки по полу ----------------
local N = 9
local folder = Instance.new("Folder")
folder.Name = "HintArrows"
folder.Parent = workspace
local chevrons: { { Part } } = {}
for i = 1, N do
	local pair = {}
	for s = 1, 2 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = C.gold
		p.Size = Vector3.new(0.45, 0.06, 1.7)
		p.Transparency = 1
		p.Parent = folder
		pair[s] = p
	end
	chevrons[i] = pair
end
-- большая стрелка над целью
local head = Instance.new("Model")
local cone: { Part } = {}
for s = 1, 3 do
	local p = chevrons[1][1]:Clone()
	p.Size = s == 1 and Vector3.new(0.7, 2.2, 0.7) or Vector3.new(0.6, 1.9, 0.6)
	p.Parent = folder
	cone[s] = p
end
head:Destroy()

local function arrows(target: Vector3?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local t = os.clock()
	local on = target ~= nil and root ~= nil
	if on then
		local base = (target :: Vector3) + Vector3.new(0, 3.4 + math.sin(t * 4) * 0.5, 0)
		local spin = CFrame.new(base) * CFrame.Angles(0, t * 2, 0)
		cone[1].CFrame = spin * CFrame.new(0, 1.5, 0)
		cone[2].CFrame = spin * CFrame.new(0.55, 0.25, 0) * CFrame.Angles(0, 0, math.rad(-45))
		cone[3].CFrame = spin * CFrame.new(-0.55, 0.25, 0) * CFrame.Angles(0, 0, math.rad(45))
	end
	for _, p in ipairs(cone) do
		p.Transparency = on and 0 or 1
	end
	local from, dir, dist = Vector3.zero, Vector3.zAxis, 0
	if on then
		local a, b = (root :: BasePart).Position, target :: Vector3
		from = Vector3.new(a.X, a.Y - 2.7, a.Z)
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		dist = flat.Magnitude
		dir = dist > 0.1 and flat.Unit or Vector3.zAxis
	end
	local gap = math.clamp(dist / N, 2.6, 6)
	for i, pair in ipairs(chevrons) do
		local d = (i - 1 + (t * 1.6) % 1) * gap + 2.5
		local vis = on and dist > 7 and d < dist - 2
		local cf = CFrame.lookAt(from + dir * d, from + dir * (d + 1))
		for s, p in ipairs(pair) do
			p.Transparency = vis and 0.15 + 0.5 * (1 - math.sin(math.clamp(d / math.max(dist, 1), 0, 1) * math.pi)) or 1
			if vis then
				p.CFrame = cf * CFrame.new((s == 1 and 1 or -1) * 0.5, 0, 0) * CFrame.Angles(0, math.rad(s == 1 and 42 or -42), 0)
			end
		end
	end
end

-- ---------------- что сейчас делать ----------------
local SUPPLY = { Water = "water_box", Shampoo = "shampoo_box", Wax = "wax_box" }
local BUILD = { "water", "foam", "rags" }
local target: Vector3? = nil
local hand: TextLabel? = nil

local function myPlot(): Instance?
	local i = player:GetAttribute("Plot")
	local plots = workspace:FindFirstChild("Plots")
	return i and plots and plots:FindFirstChild("Plot" .. i) or nil
end

local function think()
	target = nil
	Hints.wanted = {}
	local tut = player:GetAttribute("Tut") or 0
	local plot = myPlot()
	if not plot or not Hud.settings.hints or player:GetAttribute("Building") then
		panel.Visible = false
		return
	end
	local learning = tut < Config.TUT_STEPS
	local carrying = player:GetAttribute("Carrying")
	local box: Model? = nil
	for _, b in ipairs((plot :: any).Boxes:GetChildren()) do
		if b.Name == "Box" and not b:GetAttribute("Carrier") and not b:GetAttribute("Falling") and (not box or b:GetAttribute("Placed")) then
			box = b
		end
	end
	local pics: { any }? = nil
	local pos: Vector3? = nil
	if carrying and learning then
		local it = Config.Items[carrying]
		pics = { { icon = "📦" }, "➡️", { icon = it and it.Bay and "🚗" or "⬇️", key = "G" } }
		if it and it.Bay then
			local cf = Config.plotCF(player:GetAttribute("Plot"))
			-- у каждого предмета своё место вдоль бокса
			local n = table.find(BUILD, carrying) or 1
			pos = (cf * CFrame.new(Config.bayX(1) + Config.CAR_HALF_W + 2.4, 0.5, Config.BAY_STOP_Z - 9 + n * 4.5)).Position
		end
	elseif box and learning then
		pos = box:GetPivot().Position
		if box:GetAttribute("Placed") then
			pics = { { icon = "📦", key = "F" }, "➡️", { item = box:GetAttribute("Item") } }
		else
			pics = { { icon = "📦" }, "➡️", { icon = "💪", key = "E" } }
		end
	elseif learning and tut < 6 then
		local have = {}
		for _, m in ipairs((plot :: any).Items:GetChildren()) do
			have[m:GetAttribute("Id")] = true
		end
		pics = { { icon = "📱", key = "Q" }, "➡️" }
		for _, id in ipairs(BUILD) do
			table.insert(pics :: any, { item = id, done = have[id] })
			if not have[id] then
				table.insert(Hints.wanted, id)
			end
		end
	elseif learning and tut == 6 then
		pics = { { icon = "🚗" }, "➡️", { icon = "💦" }, { icon = "🧼" }, { icon = "🧽" }, { icon = "✨" } }
		pos = player:GetAttribute("TutTarget")
	elseif learning then
		pics = { { icon = "🙋" }, "➡️", { icon = "💵", key = "E" } }
		pos = player:GetAttribute("TutTarget")
	end
	-- кончились вода, шампунь или воск: показываем, что заказать, а потом — какую коробку открыть
	if not pics then
		local id: string? = nil
		for _, c in ipairs((plot :: any).Cars:GetChildren()) do
			id = id or (SUPPLY :: any)[c:GetAttribute("NoSupply") or ""]
		end
		if id then
			local came: Model? = nil
			for _, b in ipairs((plot :: any).Boxes:GetChildren()) do
				if b.Name == "Box" and b:GetAttribute("Item") == id and not b:GetAttribute("Falling") and not b:GetAttribute("Carrier") then
					came = b
				end
			end
			if came then
				pics = { { icon = "📦", key = "F" }, "➡️", { icon = Art.ICONS[id] } }
				pos = came:GetPivot().Position
			else
				pics = { { icon = "📱", key = "Q" }, "➡️", { icon = Art.ICONS[id] } }
				Hints.wanted = { id }
			end
		end
	end
	-- во время мойки свои картинки показывает панель этапов
	local car = player:GetAttribute("Washing")
	panel.Visible = pics ~= nil and not car
	target = not car and pos or nil
	if pics and panel.Visible then
		draw(pics)
	end
	local open = Hints.onTablet and Hints.onTablet()
	local need = #Hints.wanted > 0 and not open and panel.Visible
	if need and not hand then
		hand = Art.hand(UI.gui, UDim2.new(0.5, -4, 1, -84))
	elseif not need and hand then
		hand:Destroy()
		hand = nil
	end
end

function Hints.start()
	local acc = 1
	RunService.RenderStepped:Connect(function(dt)
		acc += dt
		if acc > 0.25 then
			acc = 0
			think()
			Hud.toastTop(panel.Visible)
		end
		arrows(target)
	end)
end

return Hints
