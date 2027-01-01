-- Покупки из планшета, коробки доставки, перенос коробок и распаковка там, где поставил.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ItemModels = require(Shared.ItemModels)
local Remotes = require(Shared.Remotes)
local Parts = require(Shared.Parts)
local Lang = require(Shared.Lang)
local Placement = require(Shared.Placement)
local Plots = require(script.Parent.Plots)
local Data = require(script.Parent.Data)
local Notify = require(script.Parent.Notify)
local Climate = require(script.Parent.Climate)

local Shop = {}

local FLOOR = Plots.FLOOR
local BOX_Y = ItemModels.BOX_H / 2 -- центр коробки над полом
local carrying: { [Player]: Model } = {}

-- события для туториала и квестов
Shop.hooks = {
	bought = nil :: ((Player, string) -> ())?,
	picked = nil :: ((Player, string) -> ())?,
	dropped = nil :: ((Player, string, number) -> ())?,
	unpacked = nil :: ((Player, string, number) -> ())?,
	moved = nil :: ((Player, string, number) -> ())?,
	bay = nil :: ((Player, number) -> ())?,
}
Shop.onBays = nil :: ((any) -> ())?

local function plotOf(player: Player): any
	return Plots.byOwner[player]
end

local function syncStock(player: Player)
	local d = Data.get(player)
	if d then
		player:SetAttribute("Stock", HttpService:JSONEncode(d.stock))
		player:SetAttribute("Prices", HttpService:JSONEncode(d.prices))
		player:SetAttribute("Bays", d.bays)
		player:SetAttribute("Pending", #d.pending)
	end
end
Shop.sync = syncStock

-- ---------------- коробки ----------------
local function prompt(parent: Instance, name: string, action: string, object: string, hold: number, key: Enum.KeyCode?): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	if key then
		p.KeyboardKeyCode = key
	end
	p.Parent = parent
	return p
end

local function setBoxPhysics(box: Model, carried: boolean)
	for _, d in ipairs(box:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = not carried and d == box.PrimaryPart
			d.CanCollide = not carried and d.Name == "Body"
			d.Massless = carried
			d.CanQuery = not carried
		end
	end
	for _, pr in ipairs(box:GetDescendants()) do
		if pr:IsA("ProximityPrompt") then
			pr.Enabled = not carried and (pr.Name ~= "Unpack" or box:GetAttribute("Placed") == true or box:GetAttribute("Supply") == true)
		end
	end
end

local function weldInside(box: Model)
	local root = box.PrimaryPart :: BasePart
	for _, d in ipairs(box:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root and not d:FindFirstChild("BoxWeld") then
			local w = Instance.new("WeldConstraint")
			w.Name = "BoxWeld"
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
			d.Anchored = false
		end
	end
end

local deliveryCount: { [any]: number } = {}

function Shop.createBox(plot: any, id: string, drop: boolean?): Model
	local it = Config.Items[id]
	local owner = plot.owner
	local box = ItemModels.box(Lang.t(it and it.Name or id, owner), it and it.Supply ~= nil)
	box:SetAttribute("Item", id)
	box:SetAttribute("Supply", it and it.Supply ~= nil or false)
	weldInside(box)
	local n = (deliveryCount[plot] or 0) % 9
	deliveryCount[plot] = n + 1
	local dv = Config.DELIVERY
	local x = dv.X - 2.7 + (n % 3) * 2.7
	local z = dv.Z - 2.7 + math.floor(n / 3) * 2.7
	box.Parent = plot.boxes
	if drop then
		-- покупку сбрасывают на парашюте: видно, куда она приехала
		box:SetAttribute("Falling", true)
		box:PivotTo(Plots.cfAt(plot, x, z, 0, FLOOR + BOX_Y + 34))
		task.spawn(function()
			local chute = Instance.new("Model")
			chute.Name = "Chute"
			local top = box:GetPivot() * CFrame.new(0, 7, 0)
			for i = 0, 5 do
				local a = i / 6 * math.pi * 2
				Parts.egg(chute, Vector3.new(3.4, 2.6, 3.4), top * CFrame.new(math.cos(a) * 1.9, 0, math.sin(a) * 1.9), i % 2 == 0 and Color3.fromRGB(255, 95, 95) or Color3.fromRGB(255, 255, 255), nil, { CanCollide = false, CanQuery = false })
				Parts.rod(chute, (top * CFrame.new(math.cos(a) * 3, -0.6, math.sin(a) * 3)).Position, (box:GetPivot() * CFrame.new(0, 1.2, 0)).Position, 0.07, Color3.fromRGB(240, 240, 240), nil, { CanCollide = false, CanQuery = false, CastShadow = false })
			end
			Parts.egg(chute, Vector3.new(4.6, 3.2, 4.6), top * CFrame.new(0, 0.5, 0), Color3.fromRGB(255, 205, 60), nil, { CanCollide = false, CanQuery = false })
			chute.WorldPivot = box:GetPivot()
			chute.Parent = plot.boxes
			local t0 = os.clock()
			while box.Parent and os.clock() - t0 < 2.6 do
				local k = (os.clock() - t0) / 2.6
				local cf = Plots.cfAt(plot, x, z, 0, FLOOR + BOX_Y + 34 * (1 - k)) * CFrame.Angles(0, 0, math.sin(k * 9) * 0.12 * (1 - k))
				box:PivotTo(cf)
				chute:PivotTo(cf)
				task.wait()
			end
			chute:Destroy()
			if box.Parent then
				box:PivotTo(Plots.cfAt(plot, x, z, 0, FLOOR + BOX_Y))
				box:SetAttribute("Falling", nil)
				setBoxPhysics(box, false)
			end
		end)
	end
	local root = box.PrimaryPart :: BasePart
	prompt(root, "Take", Lang.t("Взять коробку", owner), Lang.t(it and it.Name or id, owner), 0.2, Enum.KeyCode.E)
	prompt(root, "Unpack", Lang.t("Распаковать", owner), Lang.t(it and it.Name or id, owner), 0.6, Enum.KeyCode.F)
	setBoxPhysics(box, false)
	if drop then
		for _, prName in ipairs({ "Take", "Unpack" }) do
			local pr = root:FindFirstChild(prName) :: ProximityPrompt?
			if pr then
				pr.Enabled = false
			end
		end
	else
		box:PivotTo(Plots.cfAt(plot, x, z, 0, FLOOR + BOX_Y))
	end
	return box
end

local function carry(player: Player, box: Model)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or carrying[player] then
		return
	end
	carrying[player] = box
	box:SetAttribute("Carrier", player.UserId)
	box:SetAttribute("Placed", false)
	setBoxPhysics(box, true)
	local r = box.PrimaryPart :: BasePart
	-- коробка между ладонями: руки вперёд выставляет клиент (Carry)
	r.CFrame = root.CFrame * CFrame.new(0, 0.35, -1.75)
	local w = Instance.new("WeldConstraint")
	w.Name = "CarryWeld"
	w.Part0 = root
	w.Part1 = r
	w.Parent = r
	player:SetAttribute("Carrying", box:GetAttribute("Item"))
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 14
	end
end

local function release(player: Player): Model?
	local box = carrying[player]
	carrying[player] = nil
	player:SetAttribute("Carrying", nil)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 16
	end
	if box then
		local w = box.PrimaryPart and box.PrimaryPart:FindFirstChild("CarryWeld")
		if w then
			w:Destroy()
		end
		box:SetAttribute("Carrier", nil)
	end
	return box
end

-- поставить коробку перед собой
local function drop(player: Player)
	local box = carrying[player]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not box or not root then
		return
	end
	local plot = Plots.at(root.Position)
	local own = plotOf(player)
	if not plot or (plot ~= own and not plot.helpers[player]) then
		Notify.send(player, "Поставь коробку на своём участке", "bad")
		return
	end
	local look = root.CFrame.LookVector
	local pos = root.Position + Vector3.new(look.X, 0, look.Z).Unit * 3
	local l = Plots.toLocal(plot, pos)
	local x = math.floor(l.X * 2 + 0.5) / 2
	local z = math.floor(l.Z * 2 + 0.5) / 2
	-- этикеткой к игроку
	local ll = plot.cf:VectorToObjectSpace(look)
	local yaw = math.atan2(-ll.X, -ll.Z) + math.pi
	local rot = math.floor(yaw / (math.pi / 2) + 0.5) % 4
	release(player)
	box:SetAttribute("Placed", true)
	box:SetAttribute("X", x)
	box:SetAttribute("Z", z)
	box:SetAttribute("R", rot)
	setBoxPhysics(box, false)
	box:PivotTo(Plots.cfAt(plot, x, z, rot, FLOOR + BOX_Y))
	box.Parent = plot.boxes
	local id = box:GetAttribute("Item")
	if Shop.hooks.dropped then
		Shop.hooks.dropped(player, id, Plots.bayAt(plot, x, z))
	end
end

local function removePending(d: any, id: string)
	for i, p in ipairs(d.pending) do
		if p == id then
			table.remove(d.pending, i)
			return
		end
	end
end

function Shop.attachItem(plot: any, m: Model)
	if m.PrimaryPart then
		Climate.attach(plot, m)
	end
end

-- Режим строительства: хозяин передвинул предмет. Проверяем место ещё раз на сервере.
local function moveItem(player: Player, m: any, x: any, z: any, rot: any): (boolean, string?)
	local plot = plotOf(player)
	local d = Data.get(player)
	if not plot or not d or typeof(m) ~= "Instance" or not m:IsA("Model") or m.Parent ~= plot.items then
		return false, nil
	end
	if type(x) ~= "number" or type(z) ~= "number" or type(rot) ~= "number" or x ~= x or z ~= z or rot ~= rot then
		return false, nil
	end
	if math.abs(x) > 500 or math.abs(z) > 500 or math.abs(rot) > 100 then
		return false, nil
	end
	rot = math.floor(rot) % 4
	local id = m:GetAttribute("Id")
	x, z = Placement.snap(id, x, z, rot)
	local ok, why = Plots.canPlace(plot, id, x, z, rot, m)
	if not ok then
		return false, why
	end
	local ox, oz = m:GetAttribute("X"), m:GetAttribute("Z")
	for _, rec in ipairs(d.items) do
		if rec.i == id and rec.x == ox and rec.z == oz then
			rec.x, rec.z, rec.r = x, z, rot
			break
		end
	end
	local bay = Plots.bayAt(plot, x, z)
	m:SetAttribute("X", x)
	m:SetAttribute("Z", z)
	m:SetAttribute("R", rot)
	m:SetAttribute("Bay", bay)
	m:PivotTo(Plots.cfAt(plot, x, z, rot))
	if Shop.onBays then
		Shop.onBays(plot)
	end
	if Shop.hooks.moved then
		Shop.hooks.moved(player, id, bay)
	end
	return true, nil
end

local function unpack(player: Player, box: Model)
	local plot = Plots.at(box:GetPivot().Position)
	if not plot or not plot.owner or not Plots.canWork(plot, player) or carrying[player] then
		return
	end
	local owner = plot.owner
	local d = Data.get(owner)
	local id = box:GetAttribute("Item")
	local it = Config.Items[id]
	if not d or not it then
		return
	end
	if it.Supply then
		d.stock[it.Supply] = (d.stock[it.Supply] or 0) + it.Amount
		removePending(d, id)
		box:Destroy()
		Notify.send(player, ("📦 +%d: %s"):format(it.Amount, Lang.t(it.Name, player)), "good")
		syncStock(owner)
		return
	end
	local x, z, rot = box:GetAttribute("X"), box:GetAttribute("Z"), box:GetAttribute("R")
	if not box:GetAttribute("Placed") or not x then
		Notify.send(player, "Сначала отнеси коробку и поставь её на место", "bad")
		return
	end
	local nx, nz, why = Plots.nearestPlace(plot, id, x, z, rot)
	if not nx or not nz then
		Notify.send(player, "⚠ " .. Lang.t(why or "Сюда нельзя", player), "bad")
		return
	end
	x, z = nx, nz
	box:Destroy()
	removePending(d, id)
	table.insert(d.items, { i = id, x = x, z = z, r = rot })
	local m = Plots.spawnItem(plot, id, x, z, rot)
	Shop.attachItem(plot, m)
	-- эффект распаковки
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = m:GetPivot() + Vector3.new(0, 1.5, 0)
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(120, 230, 255))
	e.Size = NumberSequence.new(0.7, 0)
	e.Speed = NumberRange.new(6, 10)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.5, 0.8)
	e.Rate = 0
	e.Parent = p
	e:Emit(40)
	game:GetService("Debris"):AddItem(p, 2)
	syncStock(owner)
	if Shop.onBays then
		Shop.onBays(plot)
	end
	if Shop.hooks.unpacked then
		Shop.hooks.unpacked(player, id, Plots.bayAt(plot, x, z))
	end
	if it.Bay and Plots.bayAt(plot, x, z) == 0 then
		Notify.send(player, "Оборудование работает только в боксе — передвинь его кнопкой 🔨 Стройка", "bad")
	end
end

-- ---------------- восстановление участка из сохранения ----------------
function Shop.restore(player: Player, plot: any)
	local d = Data.get(player)
	plot.bayCount = math.clamp(d.bays, 1, Config.BAYS)
	for k = 1, plot.bayCount do
		Plots.buildBay(plot, k)
	end
	local keep = {}
	for _, rec in ipairs(d.items) do
		if Config.Items[rec.i] then
			local ok = Plots.canPlace(plot, rec.i, rec.x, rec.z, rec.r, nil)
			if ok then
				table.insert(keep, rec)
				local m = Plots.spawnItem(plot, rec.i, rec.x, rec.z, rec.r)
				if rec.s then
					m:SetAttribute("Set", rec.s)
				end
				Shop.attachItem(plot, m)
			else
				table.insert(d.pending, rec.i) -- место занято — вернём коробкой
			end
		end
	end
	d.items = keep
	deliveryCount[plot] = 0
	for _, id in ipairs(d.pending) do
		if Config.Items[id] then
			Shop.createBox(plot, id)
		end
	end
	syncStock(player)
end

-- ---------------- покупки ----------------
local function buy(player: Player, action: string, a: any, b: any): (boolean, string?)
	local plot = plotOf(player)
	local d = Data.get(player)
	if not plot or not d then
		return false, "Сначала займи участок"
	end
	if action == "item" then
		local it = Config.Items[a]
		if not it then
			return false, nil
		end
		if (d.level or 1) < (it.Level or 1) then
			return false, ("🔒 Откроется на %d уровне"):format(it.Level)
		end
		if #d.pending >= 20 then
			return false, "Сначала распакуй коробки на доставке"
		end
		if not Data.spend(player, it.Price) then
			return false, "Не хватает денег"
		end
		table.insert(d.pending, a)
		Shop.createBox(plot, a, true)
		syncStock(player)
		if Shop.hooks.bought then
			Shop.hooks.bought(player, a)
		end
		return true, "📦 Куплено! Коробка приехала на площадку доставки"
	elseif action == "bay" then
		local nextBay = plot.bayCount + 1
		if nextBay > Config.BAYS then
			return false, "Все боксы уже куплены"
		end
		if a ~= nextBay then
			return false, "Сначала купи предыдущий бокс"
		end
		if not Data.spend(player, Config.BAY_PRICES[nextBay]) then
			return false, "Не хватает денег"
		end
		d.bays = nextBay
		plot.bayCount = nextBay
		Plots.buildBay(plot, nextBay)
		syncStock(player)
		if Shop.onBays then
			Shop.onBays(plot)
		end
		if Shop.hooks.bay then
			Shop.hooks.bay(player, nextBay)
		end
		return true, ("🏗 Бокс %d построен! Поставь в него оборудование"):format(nextBay)
	elseif action == "tool" then
		local nextLv = (d.tool or 1) + 1
		local t = Config.Tools[nextLv]
		if not t then
			return false, "У тебя лучший инструмент"
		end
		if not Data.spend(player, t.Price) then
			return false, "Не хватает денег"
		end
		d.tool = nextLv
		player:SetAttribute("Tool", nextLv)
		return true, "🔧 Инструмент улучшен: " .. Lang.t(t.Name, player)
	elseif action == "price" then
		local s = Config.Services[a]
		if not s or type(b) ~= "number" then
			return false, nil
		end
		d.prices[a] = math.clamp(math.floor(b), s.Min, s.Max)
		syncStock(player)
		return true, nil
	end
	return false, nil
end

function Shop.start()
	-- знак «+1 бокс» у границы участка
	Plots.onBuyBay = function(player, k)
		local ok, msg = buy(player, "bay", k, nil)
		if msg then
			Notify.send(player, msg, ok and "good" or "bad")
		end
		if ok then
			Remotes.event("Bought"):FireClient(player, "bay", k, Config.BAY_PRICES[k])
		end
	end
	Remotes.event("Bought")
	Remotes.func("Shop").OnServerInvoke = function(player, action, a, b)
		if type(action) ~= "string" then
			return false, nil
		end
		local ok, msg = buy(player, action, a, b)
		return ok, msg and Lang.t(msg, player) or nil
	end
	Remotes.event("Carry").OnServerEvent:Connect(function(player, action)
		if action == "drop" then
			drop(player)
		end
	end)
	Remotes.func("Build").OnServerInvoke = function(player, m, x, z, rot)
		local ok, msg = moveItem(player, m, x, z, rot)
		return ok, msg and Lang.t(msg, player) or nil
	end
	-- кнопки коробок
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr, player)
		local box = pr:FindFirstAncestorOfClass("Model")
		if not box or box.Name ~= "Box" then
			return
		end
		local plot = Plots.at(box:GetPivot().Position)
		if not plot or not Plots.canWork(plot, player) then
			Notify.send(player, "Это не твоя коробка", "bad")
			return
		end
		if pr.Name == "Take" then
			if carrying[player] then
				Notify.send(player, "Ты уже несёшь коробку", "bad")
				return
			end
			carry(player, box)
			if Shop.hooks.picked then
				Shop.hooks.picked(player, box:GetAttribute("Item"))
			end
		elseif pr.Name == "Unpack" then
			unpack(player, box)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local box = release(p)
		if box then
			box:Destroy()
		end
	end)
end

function Shop.carrying(player: Player): Model?
	return carrying[player]
end

-- снять коробку с рук (например, при смерти) — вернуть на доставку
function Shop.dropToDelivery(player: Player)
	local box = release(player)
	local plot = plotOf(player)
	if box then
		local id = box:GetAttribute("Item")
		box:Destroy()
		if plot and id then
			Shop.createBox(plot, id, true)
		end
	end
end

return Shop
