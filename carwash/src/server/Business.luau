-- Бизнес: персонал, зарплаты, реклама, стены боксов, форма, доход офлайн, отчёт за день.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Parts = require(Shared.Parts)
local Remotes = require(Shared.Remotes)
local Lang = require(Shared.Lang)
local Plots = require(script.Parent.Plots)
local Data = require(script.Parent.Data)
local Npc = require(script.Parent.Npc)
local Notify = require(script.Parent.Notify)
local Cars = require(script.Parent.Cars)
local Litter = require(script.Parent.Litter)
local Rating = require(script.Parent.Rating)
local ItemModels = require(Shared.ItemModels)

local Business = {}

local FLOOR = Plots.FLOOR
local reportEvent = Remotes.event("DayReport")
local offlineEvent = Remotes.event("Offline")

-- Форма работника (открывается с уровнем)
Business.UNIFORMS = {
	{ Name = "Без формы", Level = 1 },
	{ Name = "Бирюзовая", Level = 2, Shirt = Color3.fromRGB(30, 190, 200), Pants = Color3.fromRGB(30, 50, 80) },
	{ Name = "Синяя", Level = 4, Shirt = Color3.fromRGB(30, 100, 220), Pants = Color3.fromRGB(240, 240, 245) },
	{ Name = "Оранжевая", Level = 6, Shirt = Color3.fromRGB(255, 140, 30), Pants = Color3.fromRGB(40, 40, 45) },
	{ Name = "Золотая", Level = 10, Shirt = Color3.fromRGB(255, 205, 60), Pants = Color3.fromRGB(30, 30, 35) },
}
local STAFF_UNIFORM = { Color3.fromRGB(30, 190, 200), Color3.fromRGB(30, 50, 80) }

-- ---------------- состояние ----------------
type Worker = { id: string, npc: Model?, bay: number?, busy: boolean, t: number }
local workers: { [any]: { Worker } } = {}

local function data(plot: any): any
	return plot.owner and Data.get(plot.owner)
end

local function staffCount(d: any, id: string): number
	local s = d and d.staff[id]
	return s and s.n or 0
end

local function staffLevel(d: any, id: string): number
	local s = d and d.staff[id]
	return s and s.lv or 1
end

local function syncStaff(player: Player)
	local d = Data.get(player)
	if d then
		player:SetAttribute("Staff", HttpService:JSONEncode(d.staff))
		player:SetAttribute("Walls", HttpService:JSONEncode(d.walls))
		player:SetAttribute("Uniform", d.uniform)
		player:SetAttribute("AdUntil", d.ad and d.ad.u or 0)
		player:SetAttribute("Likes", d.likes)
		player:SetAttribute("Auto", HttpService:JSONEncode(d.auto or {}))
	end
end
Business.sync = syncStaff

-- ---------------- работники на участке ----------------
local function spawnWorker(plot: any, id: string, idx: number): Worker
	local npc = Npc.create("Staff_" .. id, STAFF_UNIFORM)
	local w: Worker = { id = id, npc = npc, bay = nil, busy = false, t = 0 }
	if not npc then
		return w
	end
	local head = npc:FindFirstChild("Head") :: BasePart?
	if head then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(120, 26)
		gui.StudsOffset = Vector3.new(0, 2.2, 0)
		gui.MaxDistance = 60
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = Color3.fromRGB(120, 240, 255)
		t.TextStrokeTransparency = 0.4
		t.Text = (Config.Staff[id] and Config.Staff[id].Name or id)
		t.Parent = gui
		gui.Parent = head
	end
	local pos: Vector3
	if id == "cashier" then
		pos = Plots.toWorld(plot, Config.REGISTER.X, Config.REGISTER.Z + 3, FLOOR)
	elseif id == "washer" then
		w.bay = idx
		pos = Plots.toWorld(plot, Config.bayX(idx) - 6.5, Config.BAY_Z0 + 2, FLOOR)
	elseif id == "guard" then
		pos = Plots.toWorld(plot, Config.ENTRY_X + 8, 6, FLOOR)
	elseif id == "manager" then
		pos = Plots.toWorld(plot, -33, 60, FLOOR)
		for _, it in ipairs(plot.items:GetChildren()) do
			if it:GetAttribute("Id") == "manager_desk" then
				pos = (it:GetPivot() * CFrame.new(0, 0, 2.2)).Position
			end
		end
	else
		pos = Plots.toWorld(plot, -36 + idx * 4, 20, FLOOR)
	end
	Npc.place(npc, CFrame.new(pos), plot.npcs)
	return w
end

local function rebuildWorkers(plot: any)
	for _, w in ipairs(workers[plot] or {}) do
		if w.npc then
			w.npc:Destroy()
		end
	end
	workers[plot] = {}
	local d = data(plot)
	if not d then
		return
	end
	for _, id in ipairs(Config.StaffOrder) do
		for i = 1, staffCount(d, id) do
			table.insert(workers[plot], spawnWorker(plot, id, i))
		end
	end
end

local function hasManagerDesk(plot: any): boolean
	for _, it in ipairs(plot.items:GetChildren()) do
		if it:GetAttribute("Id") == "manager_desk" then
			return true
		end
	end
	return false
end

-- шаг работы всех работников
local function tick(plot: any, dt: number)
	local d = data(plot)
	if not d then
		return
	end
	for _, w in ipairs(workers[plot] or {}) do
		w.t += dt
		local lv = staffLevel(d, w.id)
		if w.id == "washer" and w.bay then
			local car = Cars.inBay(plot, w.bay)
			if car and car.state == "wash" then
				if w.npc and not w.busy then
					w.busy = true
					Npc.walk(w.npc, { (car.model:GetPivot() * CFrame.new(-6, 0, 0)).Position }, 12, function()
						if w.npc then
							Npc.face(w.npc, car.model:GetPivot().Position)
						end
					end)
				end
				if w.t >= 2.2 / (0.7 + lv * 0.3) then
					w.t = 0
					Cars.autoWashStep(car)
				end
			elseif w.busy then
				w.busy = false
				if w.npc then
					Npc.walk(w.npc, { Plots.toWorld(plot, Config.bayX(w.bay) - 6.5, Config.BAY_Z0 + 2, FLOOR) }, 10)
				end
			end
		elseif w.id == "cashier" then
			if Cars.payReady(plot) and w.t >= 2.4 / lv then
				w.t = 0
				Cars.pay(nil, plot)
			end
		elseif w.id == "cleaner" then
			if not w.busy and w.t >= 3 / lv then
				local trash = plot.litter:GetChildren()[1]
				if trash and trash:IsA("BasePart") then
					w.busy = true
					w.t = 0
					local function done()
						w.busy = false
						if trash.Parent then
							Litter.clean(trash, nil)
							Rating.update(plot)
						end
					end
					if w.npc then
						Npc.walk(w.npc, { trash.Position }, 10 + lv * 2, done)
					else
						done()
					end
				end
			end
		elseif w.id == "manager" then
			if w.t >= 6 and hasManagerDesk(plot) then
				w.t = 0
				local orders = { { "Water", "water_box", 15 }, { "Shampoo", "shampoo_box", 15 } }
				local waxOk = false
				for _, it in ipairs(plot.items:GetChildren()) do
					if it:GetAttribute("Id") == "wax" then
						waxOk = true
					end
				end
				if waxOk then
					table.insert(orders, { "Wax", "wax_box", 8 })
				end
				for _, o in ipairs(orders) do
					local stock, itemId, minimum = o[1], o[2], o[3]
					local it = Config.Items[itemId]
					if (d.stock[stock] or 0) < minimum and it then
						if Data.spend(plot.owner, it.Price) then
							d.stock[stock] = (d.stock[stock] or 0) + it.Amount
							plot.owner:SetAttribute("Stock", HttpService:JSONEncode(d.stock))
							Notify.send(plot.owner, ("📋 Менеджер заказал: %s (−$%d)"):format(Lang.t(it.Name, plot.owner), it.Price), "info")
						end
					end
				end
			end
		end
	end
end

-- ---------------- стены боксов ----------------
local function wallX(s: number): number
	return Config.bayX(1) - Config.BAY_W / 2 + (s - 1) * Config.BAY_W
end

local function buildWall(plot: any, s: number, typ: string)
	local old = plot.walls:FindFirstChild("W" .. s)
	if old then
		old:Destroy()
	end
	if typ == "" then
		return
	end
	local m = Instance.new("Model")
	m.Name = "W" .. s
	m:SetAttribute("Type", typ)
	local x = wallX(s)
	local z0, z1 = Config.BAY_Z0 + 0.7, Config.BAY_Z1 - 0.7
	local h = 12
	local white = Color3.fromRGB(240, 242, 246)
	local function seg(za: number, zb: number, y0: number, hh: number, color: Color3, mat: Enum.Material, extra: any?)
		Parts.P(m, Vector3.new(0.5, hh, zb - za), Plots.cfAt(plot, x, (za + zb) / 2, 0, FLOOR + y0 + hh / 2), color, mat, extra)
	end
	if typ == "wall" then
		seg(z0, z1, 0, h, white, Enum.Material.SmoothPlastic)
		seg(z0, z1, 3, 0.4, Color3.fromRGB(30, 190, 200), Enum.Material.SmoothPlastic)
	elseif typ == "glass" then
		seg(z0, z1, 0, 1.2, white, Enum.Material.SmoothPlastic)
		seg(z0, z1, 1.2, h - 1.2, Color3.fromRGB(170, 225, 255), Enum.Material.Glass, { Transparency = 0.55 })
		for z = z0, z1, 6 do
			seg(z - 0.15, z + 0.15, 1.2, h - 1.2, Color3.fromRGB(200, 205, 215), Enum.Material.Metal)
		end
	elseif typ == "door" then
		local dz = (z0 + z1) / 2
		seg(z0, dz - 2.2, 0, h, white, Enum.Material.SmoothPlastic)
		seg(dz + 2.2, z1, 0, h, white, Enum.Material.SmoothPlastic)
		seg(dz - 2.2, dz + 2.2, 8, h - 8, white, Enum.Material.SmoothPlastic)
		seg(dz - 2.4, dz - 2.2, 0, 8, Color3.fromRGB(30, 190, 200), Enum.Material.SmoothPlastic)
		seg(dz + 2.2, dz + 2.4, 0, 8, Color3.fromRGB(30, 190, 200), Enum.Material.SmoothPlastic)
	end
	m.Parent = plot.walls
end

function Business.restoreWalls(plot: any)
	local d = data(plot)
	if not d then
		return
	end
	plot.walls:ClearAllChildren()
	for k, typ in pairs(d.walls) do
		local s = tonumber(k)
		if s and s >= 2 and s <= plot.bayCount then
			buildWall(plot, s, typ)
		end
	end
end

-- ---------------- автомойка-портал ----------------
local function buildGantry(plot: any, k: number)
	local bay = plot.bays:FindFirstChild("Bay" .. k)
	if not bay or bay:FindFirstChild("Gantry") then
		return
	end
	local g = ItemModels.gantry()
	g:PivotTo(Plots.cfAt(plot, Config.bayX(k), Config.BAY_STOP_Z, 0, FLOOR))
	g:SetAttribute("Z0", Config.BAY_Z0 + 3)
	g:SetAttribute("Z1", Config.BAY_Z1 - 3)
	g.Parent = bay
	plot.folder:SetAttribute("Auto" .. k, true)
end

function Business.restoreAuto(plot: any)
	local d = data(plot)
	if not d or not d.auto then
		return
	end
	for key in pairs(d.auto) do
		local k = tonumber(key)
		if k and k <= plot.bayCount then
			buildGantry(plot, k)
		end
	end
end

local autoT: { [any]: { [number]: number } } = {}

local function autoTick(plot: any, dt: number)
	local d = data(plot)
	if not d or not d.auto then
		return
	end
	autoT[plot] = autoT[plot] or {}
	for key in pairs(d.auto) do
		local k = tonumber(key) :: number
		local bay = plot.bays:FindFirstChild("Bay" .. k)
		local g = bay and bay:FindFirstChild("Gantry")
		if g then
			local car = Cars.inBay(plot, k)
			local on = car ~= nil and car.state == "wash"
			if g:GetAttribute("On") ~= on then
				g:SetAttribute("On", on)
				g:SetAttribute("T0", workspace:GetServerTimeNow())
			end
			if on and car then
				local t = (autoT[plot][k] or 0) + dt
				if t >= Config.AUTOWASH_STEP then
					t = 0
					Cars.autoWashStep(car)
				end
				autoT[plot][k] = t
			end
		end
	end
end

-- ---------------- доход офлайн ----------------
local function offline(player: Player, plot: any)
	local d = Data.get(player)
	if not d or not d.seen or d.stats.cars < 3 then
		return
	end
	local hours = math.min(Config.OFFLINE_MAX_H, (os.time() - d.seen) / 3600)
	if hours < 0.05 then
		return
	end
	local ready = 0
	for k = 1, plot.bayCount do
		if Plots.bayReady(plot, k) then
			ready += 1
		end
	end
	if ready == 0 then
		return
	end
	-- примерно 20 машин в час на бокс при обычной игре
	local perHour = ready * 20 * d.prices.wash * Config.OFFLINE_RATE
	local earned = math.floor(perHour * hours)
	if earned > 0 then
		Data.addMoney(player, earned, "offline")
		offlineEvent:FireClient(player, earned, hours)
	end
end

-- ---------------- форма ----------------
function Business.applyUniform(player: Player, character: Model?)
	local d = Data.get(player)
	local ch = character or player.Character
	if not d or not ch then
		return
	end
	local u = Business.UNIFORMS[d.uniform or 1]
	if not u or not u.Shirt then
		return
	end
	for _, c in ipairs(ch:GetChildren()) do
		if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
			c:Destroy()
		end
	end
	local bc = ch:FindFirstChildOfClass("BodyColors")
	if bc then
		bc.TorsoColor3 = u.Shirt
		bc.LeftArmColor3 = u.Shirt
		bc.RightArmColor3 = u.Shirt
		bc.LeftLegColor3 = u.Pants
		bc.RightLegColor3 = u.Pants
	end
	for _, p in ipairs(ch:GetChildren()) do
		if p:IsA("BasePart") then
			local n = p.Name
			if string.find(n, "Torso") or string.find(n, "Arm") or string.find(n, "Hand") then
				p.Color = u.Shirt
			elseif string.find(n, "Leg") or string.find(n, "Foot") then
				p.Color = u.Pants
			end
		end
	end
end

-- ---------------- действия из планшета ----------------
local function act(player: Player, action: string, a: any, b: any): (boolean, string?)
	local plot = Plots.byOwner[player]
	local d = Data.get(player)
	if not plot or not d then
		return false, "Сначала займи участок"
	end
	if action == "hire" then
		local s = Config.Staff[a]
		if not s then
			return false, nil
		end
		if d.level < s.Level then
			return false, ("🔒 Откроется на %d уровне"):format(s.Level)
		end
		local n = staffCount(d, a)
		local max = a == "washer" and math.min(s.Max, plot.bayCount) or s.Max
		if n >= max then
			return false, a == "washer" and "Мойщиков не больше, чем боксов" or "Больше нанять нельзя"
		end
		if s.Needs and not hasManagerDesk(plot) then
			return false, "Сначала купи и поставь «Стенд менеджера»"
		end
		if not Data.spend(player, s.Hire) then
			return false, "Не хватает денег"
		end
		d.staff[a] = { n = n + 1, lv = staffLevel(d, a) }
		rebuildWorkers(plot)
		syncStaff(player)
		return true, ("👷 Нанят: %s"):format(Lang.t(s.Name, player))
	elseif action == "fire" then
		local n = staffCount(d, a)
		if n <= 0 then
			return false, nil
		end
		d.staff[a].n = n - 1
		rebuildWorkers(plot)
		syncStaff(player)
		return true, nil
	elseif action == "train" then
		local s = Config.Staff[a]
		if not s or staffCount(d, a) == 0 then
			return false, nil
		end
		local lv = staffLevel(d, a)
		if lv >= 3 then
			return false, "Максимальный уровень"
		end
		local price = s.Hire * lv * 2
		if not Data.spend(player, price) then
			return false, "Не хватает денег"
		end
		d.staff[a].lv = lv + 1
		syncStaff(player)
		return true, ("📈 Работник стал опытнее (ур. %d)"):format(lv + 1)
	elseif action == "ad" then
		local ad = Config.Ads[a]
		if not ad then
			return false, nil
		end
		if d.ad and d.ad.u > os.time() then
			return false, "Реклама уже идёт"
		end
		if not Data.spend(player, ad.Price) then
			return false, "Не хватает денег"
		end
		d.ad = { u = os.time() + ad.Minutes * 60, b = ad.Boost }
		syncStaff(player)
		return true, "📣 Реклама запущена! Клиентов станет больше"
	elseif action == "wall" then
		local s = tonumber(a)
		if not s or s < 2 or s > plot.bayCount then
			return false, nil
		end
		if b == "" then
			d.walls[tostring(s)] = nil
			buildWall(plot, s, "")
			syncStaff(player)
			return true, nil
		end
		local def
		for _, w in ipairs(Config.Walls) do
			if w.Id == b then
				def = w
			end
		end
		if not def then
			return false, nil
		end
		if not Data.spend(player, def.Price) then
			return false, "Не хватает денег"
		end
		d.walls[tostring(s)] = b
		buildWall(plot, s, b)
		syncStaff(player)
		Rating.update(plot)
		return true, "🧱 Стена построена"
	elseif action == "autowash" then
		local k = tonumber(a)
		if not k or k < 1 or k > plot.bayCount then
			return false, nil
		end
		d.auto = d.auto or {}
		if d.auto[tostring(k)] then
			return false, "Здесь уже есть автомойка"
		end
		if d.level < Config.AUTOWASH_LEVEL then
			return false, ("🔒 Откроется на %d уровне"):format(Config.AUTOWASH_LEVEL)
		end
		if not Data.spend(player, Config.AUTOWASH_PRICE) then
			return false, "Не хватает денег"
		end
		d.auto[tostring(k)] = true
		buildGantry(plot, k)
		syncStaff(player)
		return true, ("🤖 Автомойка в боксе %d готова! Машины моются сами"):format(k)
	elseif action == "uniform" then
		local u = Business.UNIFORMS[a]
		if not u or d.level < u.Level then
			return false, "🔒 Ещё закрыто"
		end
		d.uniform = a
		syncStaff(player)
		if player.Character then
			if not u.Shirt then
				player:LoadCharacter()
			else
				Business.applyUniform(player, player.Character)
			end
		end
		return true, nil
	end
	return false, nil
end

-- ---------------- гости: лайк и просьба помочь ----------------
local likedBy: { [any]: { [number]: boolean } } = {}
local askEvent = Remotes.event("HelpAsk")

local function setupGuests(plot: any)
	local board = plot.base:FindFirstChild("OwnerBoard") :: BasePart
	local like = Instance.new("ProximityPrompt")
	like.Name = "Like"
	like.ActionText = "👍 Нравится"
	like.ObjectText = ""
	like.KeyboardKeyCode = Enum.KeyCode.L
	like.MaxActivationDistance = 30
	like.RequiresLineOfSight = false
	like.UIOffset = Vector2.new(0, 60)
	like.Enabled = false
	like.Parent = board
	local help = like:Clone()
	help.Name = "Help"
	help.ActionText = "🧽 Попросить помочь мыть"
	help.KeyboardKeyCode = Enum.KeyCode.H
	help.UIOffset = Vector2.new(0, 0)
	help.Parent = board
	like.Triggered:Connect(function(player)
		local owner = plot.owner
		if not owner or owner == player then
			return
		end
		likedBy[plot] = likedBy[plot] or {}
		if likedBy[plot][player.UserId] then
			Notify.send(player, "Ты уже поставил лайк", "info")
			return
		end
		likedBy[plot][player.UserId] = true
		local d = Data.get(owner)
		if d then
			d.likes += 1
			syncStaff(owner)
		end
		Notify.send(owner, ("👍 %s поставил лайк твоей мойке!"):format(player.DisplayName), "good")
		Notify.send(player, "👍 Лайк поставлен!", "good")
	end)
	help.Triggered:Connect(function(player)
		local owner = plot.owner
		if not owner or owner == player or plot.helpers[player] then
			return
		end
		askEvent:FireClient(owner, player.UserId, player.DisplayName)
		Notify.send(player, "Запрос отправлен хозяину мойки", "info")
	end)
end

local function setGuestPrompts(plot: any)
	local board = plot.base:FindFirstChild("OwnerBoard")
	if board then
		for _, n in ipairs({ "Like", "Help" }) do
			local p = board:FindFirstChild(n) :: ProximityPrompt?
			if p then
				p.Enabled = plot.owner ~= nil
			end
		end
	end
end

-- ---------------- жизненный цикл ----------------
function Business.onClaim(player: Player, plot: any)
	Business.restoreWalls(plot)
	Business.restoreAuto(plot)
	rebuildWorkers(plot)
	offline(player, plot)
	syncStaff(player)
	setGuestPrompts(plot)
end

function Business.onJoin(player: Player)
	syncStaff(player)
end

function Business.onLeave(player: Player)
	local plot = Plots.byOwner[player]
	if plot then
		for _, w in ipairs(workers[plot] or {}) do
			if w.npc then
				w.npc:Destroy()
			end
		end
		workers[plot] = nil
		likedBy[plot] = nil
		autoT[plot] = nil
		task.defer(setGuestPrompts, plot)
	end
end

-- новый игровой день: зарплаты и отчёт
function Business.newDay(day: number)
	for player, plot in pairs(Plots.byOwner) do
		local d = Data.get(player)
		if d then
			local salary = 0
			for id, s in pairs(d.staff) do
				local c = Config.Staff[id]
				if c and s.n > 0 then
					salary += c.Salary * s.n * (1 + (s.lv - 1) * 0.5)
				end
			end
			salary = math.floor(salary)
			local fired = false
			if salary > 0 then
				if not Data.spend(player, salary) then
					-- денег нет — один работник уходит
					for _, id in ipairs(Config.StaffOrder) do
						if not fired and staffCount(d, id) > 0 then
							d.staff[id].n -= 1
							fired = true
						end
					end
					rebuildWorkers(plot)
					syncStaff(player)
				end
			end
			local t = d.stats.today
			reportEvent:FireClient(player, {
				day = day - 1,
				earned = t.earned,
				spent = t.spent,
				cars = t.cars,
				salary = fired and 0 or salary,
				fired = fired,
				rating = plot.folder:GetAttribute("Rating") or 0,
			})
			d.stats.days += 1
			d.stats.today = { earned = 0, spent = 0, cars = 0, salary = 0 }
		end
	end
end

function Business.start()
	Remotes.func("Biz").OnServerInvoke = function(player, action, a, b)
		if type(action) ~= "string" then
			return false, nil
		end
		local ok, msg = act(player, action, a, b)
		return ok, msg and Lang.t(msg, player) or nil
	end
	Remotes.event("HelpAnswer").OnServerEvent:Connect(function(owner, userId, yes)
		local plot = Plots.byOwner[owner]
		local guest = type(userId) == "number" and Players:GetPlayerByUserId(userId)
		if not plot or not guest then
			return
		end
		if yes then
			plot.helpers[guest] = true
			plot.folder:SetAttribute("H" .. guest.UserId, true)
			Notify.send(guest, ("✅ %s разрешил тебе мыть машины на его мойке!"):format(owner.DisplayName), "good")
		else
			Notify.send(guest, "❌ Хозяин отказал", "bad")
		end
	end)
	for _, plot in ipairs(Plots.list) do
		setupGuests(plot)
	end
	Cars.hasStaff = function(plot, id)
		return staffCount(data(plot), id)
	end
	Cars.adBoost = function(plot)
		local d = data(plot)
		if d and d.ad and d.ad.u > os.time() then
			return d.ad.b
		end
		return 1
	end
	-- кофейный автомат: клиенты терпеливее
	Cars.patienceBonus = function(plot)
		local bonus = 0
		for _, it in ipairs(plot.items:GetChildren()) do
			local c = Config.Items[it:GetAttribute("Id")]
			if c and c.Patience then
				bonus += c.Patience
			end
		end
		return math.min(bonus, 0.6)
	end
	-- автомат с напитками приносит немного денег сам
	task.spawn(function()
		while true do
			task.wait(20)
			for player, plot in pairs(Plots.byOwner) do
				local sum = 0
				for _, it in ipairs(plot.items:GetChildren()) do
					local c = Config.Items[it:GetAttribute("Id")]
					if c and c.Income then
						sum += c.Income
					end
				end
				if sum > 0 then
					Data.addMoney(player, sum, "vending")
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(0.25)
			for _, plot in ipairs(Plots.list) do
				if plot.owner then
					tick(plot, dt)
					autoTick(plot, dt)
				end
			end
		end
	end)
end

return Business
