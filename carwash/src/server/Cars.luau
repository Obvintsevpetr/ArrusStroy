-- Клиенты: машины приезжают, ждут в очереди, моются в боксах, водитель платит на кассе.
-- Иногда клиент уезжает без оплаты — его можно остановить пенным пистолетом.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local CarModels = require(Shared.CarModels)
local Path = require(Shared.Path)
local Remotes = require(Shared.Remotes)
local Lang = require(Shared.Lang)
local Plots = require(script.Parent.Plots)
local Data = require(script.Parent.Data)
local Npc = require(script.Parent.Npc)
local Notify = require(script.Parent.Notify)
local Rating = require(script.Parent.Rating)

local Cars = {}

local FLOOR = Plots.FLOOR

export type Car = {
	id: string,
	plot: any,
	model: Model,
	class: any,
	state: string,
	slot: number,
	bay: number,
	wax: boolean,
	price: number,
	stages: { any },
	stage: number,
	spotDone: { [number]: number },
	spotCount: number,
	pat: number,
	patMax: number,
	waited: number,
	started: boolean,
	moving: boolean,
	moveToken: number,
	path: { Vector3 }?,
	t0: number,
	spd: number,
	v0: number,
	v1: number,
	npc: Model?,
	washers: { [Player]: boolean },
	runaway: boolean,
	atRegister: boolean?,
	payWait: number?,
}

type PlotState = { queue: { Car }, bays: { [number]: Car }, pay: { Car }, ready: number, need: number }

local cars: { [string]: Car } = {}
local states: { [any]: PlotState } = {}
local lastSpot: { [Player]: number } = {}
local budget: { [Player]: number } = {}

-- что слушают другие системы (туториал, квесты)
Cars.hooks = {
	arrived = nil :: ((any, Car) -> ())?,
	stageDone = nil :: ((Player, Car) -> ())?,
	washed = nil :: ((Player?, Car) -> ())?,
	paid = nil :: ((Player?, Car) -> ())?,
	caught = nil :: ((Player, Car) -> ())?,
}
Cars.adBoost = nil :: ((any) -> number)?
Cars.hasStaff = nil :: ((any, string) -> number)?
Cars.patienceBonus = nil :: ((any) -> number)?
Cars.tempOk = nil :: ((any, number) -> boolean)?

local function stateOf(plot: any): PlotState
	local s = states[plot]
	if not s then
		s = { queue = {}, bays = {}, pay = {}, ready = 1, need = 1 } -- первый клиент приезжает сразу
		states[plot] = s
	end
	return s
end

local function data(plot: any): any
	return plot.owner and Data.get(plot.owner)
end

local function W(plot: any, x: number, z: number): Vector3
	return Plots.toWorld(plot, x, z, FLOOR)
end

-- ---------------- движение ----------------
-- Текущее положение машины (по маршруту или по модели)
function Cars.cframe(car: Car): CFrame
	if car.moving and car.path then
		local dist = Path.dist(workspace:GetServerTimeNow() - car.t0, Path.length(car.path), car.spd, car.v0, car.v1)
		return Path.frame(car.path, dist, 2.5)
	end
	return car.model:GetPivot()
end

local function stopAt(car: Car, cf: CFrame)
	car.moveToken += 1
	car.moving = false
	car.path = nil
	car.model:SetAttribute("Path", nil)
	car.model:PivotTo(cf)
end

-- Ехать по точкам мира. done() — по приезду. v0/v1 — скорость в начале и в конце (0 — трогаемся / останавливаемся).
local function drive(car: Car, points: { Vector3 }, speed: number, done: (() -> ())?, v0: number?, v1: number?)
	local start = Cars.cframe(car).Position
	local pts = { Vector3.new(start.X, points[1].Y, start.Z) }
	for _, p in ipairs(points) do
		table.insert(pts, p)
	end
	pts = Path.round(pts, 5)
	local len = Path.length(pts)
	car.moveToken += 1
	local token = car.moveToken
	car.path = pts
	car.t0 = workspace:GetServerTimeNow()
	car.spd = speed
	car.v0, car.v1 = v0 or 0, v1 or 0
	car.moving = true
	-- всё одной строкой: по отдельности атрибуты приходят клиенту не разом, и машина «прыгала»
	car.model:SetAttribute("Path", ("%.3f|%g|%g|%g|"):format(car.t0, speed, car.v0, car.v1) .. Path.encode(pts))
	task.delay(Path.time(len, speed, car.v0, car.v1), function()
		if car.moveToken ~= token or not car.model.Parent then
			return
		end
		local cf = Path.frame(pts, len, 2.5)
		stopAt(car, cf)
		if done then
			done()
		end
	end)
end

local function localPts(plot: any, list: { { number } }): { Vector3 }
	local out = {}
	for _, p in ipairs(list) do
		table.insert(out, W(plot, p[1], p[2]))
	end
	return out
end

-- ---------------- машина ----------------
local function pickClass(rating: number): any
	local pool = {}
	for _, c in ipairs(Config.CarClasses) do
		if rating >= c.Stars then
			table.insert(pool, c)
		end
	end
	local total = 0
	for i, c in ipairs(pool) do
		total += (i == #pool and 1.6 or 1)
		local _ = c
	end
	local r = math.random() * total
	for i, c in ipairs(pool) do
		r -= (i == #pool and 1.6 or 1)
		if r <= 0 then
			return c
		end
	end
	return pool[#pool]
end

local function stageList(wax: boolean): { any }
	local out = {}
	for _, s in ipairs(Config.Stages) do
		if not s.Wax or wax then
			table.insert(out, s)
		end
	end
	return out
end

local function setPat(car: Car)
	car.model:SetAttribute("Pat", math.clamp(car.pat / car.patMax, 0, 1))
end

local function despawn(car: Car)
	cars[car.id] = nil
	if car.npc then
		car.npc:Destroy()
		car.npc = nil
	end
	if car.model.Parent then
		car.model:Destroy()
	end
	local st = states[car.plot]
	if st then
		for i, c in ipairs(st.queue) do
			if c == car then
				table.remove(st.queue, i)
				break
			end
		end
		for k, c in pairs(st.bays) do
			if c == car then
				st.bays[k] = nil
			end
		end
		for i, c in ipairs(st.pay) do
			if c == car then
				table.remove(st.pay, i)
				break
			end
		end
	end
end

-- путь пешком от машины в боксе до гаража: из бокса 1 — через внутреннюю дверь, из остальных — через ворота
local function toLobby(plot: any, bay: number): { Vector3 }
	if bay == 1 then
		return { W(plot, Config.bayX(1) - 6.6, Config.INNER_DOOR_Z), W(plot, Config.LOBBY[3] - 2.5, Config.INNER_DOOR_Z) }
	end
	local x = Config.bayX(bay) - 6.4
	return { W(plot, x, Config.BAY_Z0 + 2), W(plot, x + 1.5, Config.BAY_Z0 - 2), W(plot, Config.LOBBY_DOOR, Config.BAY_Z0 - 2), W(plot, Config.LOBBY_DOOR, Config.LOBBY[2] + 2) }
end
local function fromLobby(plot: any, bay: number): { Vector3 }
	local out = {}
	for _, p in ipairs(toLobby(plot, bay)) do
		table.insert(out, 1, p)
	end
	return out
end

-- уехать с участка по выезду и дальше по дороге
local function exitRoute(car: Car, fast: boolean?, done: (() -> ())?)
	local plot = car.plot
	local out = { { Config.EXIT_X, 4 }, { Config.EXIT_X + 10, Config.LANE_Z } }
	local pts
	if car.bay > 0 then
		pts = localPts(plot, { { Config.bayX(car.bay), Config.BACK_Z }, { Config.EXIT_X, Config.BACK_Z }, out[1], out[2] })
	elseif (car.slot or 1) <= 1 then
		-- первый в очереди объезжает здание сзади
		pts = localPts(plot, { { Config.ENTRY_X, Config.BACK_Z }, { Config.EXIT_X, Config.BACK_Z }, out[1], out[2] })
	else
		-- остальные сразу разворачиваются на выезд
		pts = localPts(plot, { { Config.ENTRY_X, 10 }, { Config.EXIT_X, 14 }, out[1], out[2] })
	end
	local v = fast and Config.RUNAWAY_SPEED or Config.CAR_SPEED
	local vr = fast and Config.RUNAWAY_SPEED + 10 or Config.ROAD_SPEED
	local _, xEnd = Config.laneRange(plot.index)
	drive(car, pts, v, function()
		drive(car, { W(plot, xEnd, Config.LANE_Z) }, vr, function()
			if done then
				done()
			end
			despawn(car)
		end, v, vr)
	end, 0, v)
end

local function freeBay(car: Car)
	local st = stateOf(car.plot)
	if car.bay > 0 and st.bays[car.bay] == car then
		st.bays[car.bay] = nil
	end
end

-- клиент уезжает недовольным
local function leaveAngry(car: Car, why: string)
	if car.state == "leaving" then
		return
	end
	local plot = car.plot
	car.state = "leaving"
	car.model:SetAttribute("State", "angry")
	Rating.review(plot, 1, why)
	local owner = plot.owner
	Notify.send(owner, "😠 Клиент не дождался и уехал", "bad")
	local st = stateOf(plot)
	for i, c in ipairs(st.queue) do
		if c == car then
			table.remove(st.queue, i)
			break
		end
	end
	local function go()
		freeBay(car)
		exitRoute(car)
	end
	if car.npc then
		local door = Cars.cframe(car) * CFrame.new(car.model:GetAttribute("DoorX") or -4, 0, car.model:GetAttribute("DoorZ") or 0)
		Npc.say(car.npc, Lang.t("Слишком долго!", owner), 3)
		local route = car.bay > 0 and fromLobby(plot, car.bay) or {}
		table.insert(route, door.Position)
		Npc.walk(car.npc, route, 14, function()
			if car.npc then
				car.npc:Destroy()
				car.npc = nil
			end
			go()
		end)
	else
		go()
	end
	Cars.advanceQueue(plot)
end

-- ---------------- очередь ----------------
function Cars.advanceQueue(plot: any)
	local st = stateOf(plot)
	for i, car in ipairs(st.queue) do
		if car.state ~= "arriving" and car.slot ~= i then
			car.slot = i
			local q = Config.QUEUE[i]
			drive(car, { W(plot, q.X, q.Z) }, Config.CAR_SPEED * 0.6)
		end
	end
end

local function spawn(plot: any)
	local st = stateOf(plot)
	if #st.queue >= Config.QUEUE_MAX then
		return
	end
	local d = data(plot)
	if not d then
		return
	end
	local rating = plot.folder:GetAttribute("Rating") or 3
	local class = pickClass(rating)
	local color = CarModels.COLORS[math.random(1, #CarModels.COLORS)]
	local m = CarModels.build(class.Id, color, class.Spots)
	local id = HttpService:GenerateGUID(false)
	m.Name = "Car_" .. string.sub(id, 1, 8)
	m:SetAttribute("Id", id)
	m:SetAttribute("Class", class.Id)
	m:SetAttribute("Owner", plot.owner and plot.owner.UserId or 0)
	m:SetAttribute("State", "queue")
	Npc.setGroup(m, "Cars")
	-- старт далеко на дороге
	local xStart = Config.laneRange(plot.index)
	local startCF = CFrame.lookAt(W(plot, xStart, Config.LANE_Z), W(plot, 0, Config.LANE_Z))
	m:PivotTo(startCF)
	m.Parent = plot.cars
	-- есть ли станция воска хотя бы в одном боксе
	local waxOk = false
	for k = 1, plot.bayCount do
		if Plots.bayEquip(plot, k).wax then
			waxOk = true
		end
	end
	local wax = waxOk and math.random() < Config.WAX_CHANCE
	local price = d.prices.wash + (wax and d.prices.wax or 0)
	local patMax = class.Patience * (1 + (Cars.patienceBonus and Cars.patienceBonus(plot) or 0))
	local car: Car = {
		id = id,
		plot = plot,
		model = m,
		class = class,
		state = "arriving",
		slot = 0,
		bay = 0,
		wax = wax,
		price = math.floor(price * class.Mult + 0.5),
		stages = stageList(wax),
		stage = 0,
		spotDone = {},
		spotCount = #CarModels.cells(class.Id),
		pat = patMax,
		patMax = patMax,
		waited = 0,
		started = false,
		moving = false,
		moveToken = 0,
		path = nil,
		t0 = 0,
		spd = 0,
		v0 = 0,
		v1 = 0,
		npc = nil,
		washers = {},
		runaway = false,
	}
	cars[id] = car
	m:SetAttribute("Price", car.price)
	m:SetAttribute("Wax", wax)
	setPat(car)
	table.insert(st.queue, car)
	car.slot = #st.queue
	local q = Config.QUEUE[car.slot]
	drive(car, { W(plot, Config.ENTRY_X - 12, Config.LANE_Z) }, Config.ROAD_SPEED, function()
		drive(car, localPts(plot, { { Config.ENTRY_X, -4 }, { q.X, q.Z } }), Config.CAR_SPEED, function()
			car.state = "queue"
			-- очередь могла сдвинуться, пока ехали
			local now = table.find(st.queue, car)
			if now and now ~= car.slot then
				car.slot = 0
				Cars.advanceQueue(plot)
			end
		end, 18, 0)
	end, Config.ROAD_SPEED, 18)
end

-- ---------------- бокс и мойка ----------------
local function setStage(car: Car, i: number)
	car.stage = i
	car.model:SetAttribute("Stage", i)
end

-- состояние всех клеток одной строкой: символ клетки = последний пройденный этап
local function syncCells(car: Car)
	local t = table.create(car.spotCount)
	for i = 1, car.spotCount do
		t[i] = tostring(car.spotDone[i] or 0)
	end
	car.model:SetAttribute("Cells", table.concat(t))
end

-- закрыть этап: остатки (меньше 8%) дочищаются сами, поэтому застрять нельзя
local DONE_PART = 0.92
local finishWash: (Car, Player?) -> ()
local function checkStage(car: Car, by: Player?): boolean
	local stage = car.stage
	local n = 0
	for i = 1, car.spotCount do
		if (car.spotDone[i] or 0) >= stage then
			n += 1
		end
	end
	if n < math.ceil(car.spotCount * DONE_PART) then
		return false
	end
	for i = 1, car.spotCount do
		car.spotDone[i] = math.max(car.spotDone[i] or 0, stage)
	end
	syncCells(car)
	if by and Cars.hooks.stageDone then
		Cars.hooks.stageDone(by, car)
	end
	if stage >= #car.stages then
		finishWash(car, by)
	else
		setStage(car, stage + 1)
	end
	return true
end

-- запасы на одну мойку
local function takeSupplies(car: Car): (boolean, string?)
	local d = data(car.plot)
	if not d then
		return false, nil
	end
	local need = { Water = 1, Shampoo = 1, Wax = car.wax and 1 or 0 }
	for k, v in pairs(need) do
		if (d.stock[k] or 0) < v then
			return false, k
		end
	end
	for k, v in pairs(need) do
		d.stock[k] -= v
	end
	if car.plot.owner then
		car.plot.owner:SetAttribute("Stock", HttpService:JSONEncode(d.stock))
	end
	return true, nil
end

local NAMES = { Water = "вода", Shampoo = "шампунь", Wax = "воск" }

local function tryStart(car: Car)
	if car.state ~= "bay" then
		return
	end
	local ok, missing = takeSupplies(car)
	if ok then
		car.state = "wash"
		car.model:SetAttribute("State", "wash")
		car.model:SetAttribute("NoSupply", nil)
		setStage(car, 1)
	else
		car.model:SetAttribute("NoSupply", missing)
		if missing and car.plot.owner and (car.model:GetAttribute("Warned") or 0) < os.clock() - 15 then
			car.model:SetAttribute("Warned", os.clock())
			Notify.send(car.plot.owner, ("⚠ Закончился %s! Закажи в планшете → Запасы"):format(Lang.t(NAMES[missing] or missing, car.plot.owner)), "bad")
		end
	end
end

local function arriveBay(car: Car)
	local plot = car.plot
	car.state = "bay"
	car.model:SetAttribute("State", "bay")
	car.model:SetAttribute("Bay", car.bay)
	-- водитель выходит и идёт в зону ожидания
	local npc = Npc.create("Driver")
	if npc then
		local cf = car.model:GetPivot()
		local door = cf * CFrame.new(car.model:GetAttribute("DoorX") or -4, 0, car.model:GetAttribute("DoorZ") or 0)
		Npc.place(npc, CFrame.new(door.Position) * cf.Rotation, plot.npcs)
		car.npc = npc
		local w = Config.WAIT_SPOT
		local route = toLobby(plot, car.bay)
		table.insert(route, W(plot, w.X + math.random(-5, 4), w.Z + math.random(-1, 1)))
		Npc.walk(npc, route, 9, function()
			Npc.face(npc, W(plot, Config.bayX(1), Config.BAY_STOP_Z))
		end)
	end
	tryStart(car)
	if Cars.hooks.arrived then
		Cars.hooks.arrived(plot, car)
	end
end

local function assignBays(plot: any)
	local st = stateOf(plot)
	local front = st.queue[1]
	if not front or front.state ~= "queue" or front.moving then
		return
	end
	for k = 1, plot.bayCount do
		if not st.bays[k] and Plots.bayReady(plot, k) then
			table.remove(st.queue, 1)
			st.bays[k] = front
			front.bay = k
			front.state = "toBay"
			front.model:SetAttribute("State", "toBay")
			local x = Config.bayX(k)
			drive(front, localPts(plot, { { Config.ENTRY_X, Config.FRONT_Z }, { x, Config.FRONT_Z }, { x, Config.BAY_STOP_Z } }), Config.CAR_SPEED * 0.8, function()
				arriveBay(front)
			end)
			Cars.advanceQueue(plot)
			return
		end
	end
end

-- водитель идёт платить (или пытается сбежать)
local function toPay(car: Car)
	local plot = car.plot
	local st = stateOf(plot)
	car.state = "paying"
	car.model:SetAttribute("State", "paying")
	-- пока идёт обучение, никто не сбегает
	local learning = plot.owner and (plot.owner:GetAttribute("Tut") or 0) < Config.TUT_STEPS
	local runaway = not learning and math.random() < Config.RUNAWAY_CHANCE * (car.waited > 40 and 1.7 or 1)
	if not car.npc then
		-- без водителя — оплата сразу
		table.insert(st.pay, car)
		Cars.updatePay(plot)
		return
	end
	if runaway then
		car.runaway = true
		local cf = car.model:GetPivot()
		local door = cf * CFrame.new(car.model:GetAttribute("DoorX") or -4, 0, car.model:GetAttribute("DoorZ") or 0)
		Npc.say(car.npc, "😏", 2)
		local route = fromLobby(plot, car.bay)
		table.insert(route, door.Position)
		Npc.walk(car.npc, route, 20, function()
			if car.npc then
				car.npc:Destroy()
				car.npc = nil
			end
			local guard = Cars.hasStaff and Cars.hasStaff(plot, "guard") or 0
			if guard > 0 then
				-- охранник всегда ловит
				Notify.send(plot.owner, ("🛡 Охранник поймал беглеца! +$%d"):format(car.price), "good")
				Notify.float(car.model:GetPivot().Position + Vector3.new(0, 6, 0), "🛡 +$" .. car.price, Color3.fromRGB(120, 255, 140))
				if plot.owner then
					Data.addMoney(plot.owner, car.price, "guard")
					local d = data(plot)
					if d then
						d.stats.caught += 1
					end
				end
				car.runaway = false
				car.state = "leaving"
				freeBay(car)
				exitRoute(car)
				return
			end
			car.state = "runaway"
			car.model:SetAttribute("State", "runaway")
			car.model:SetAttribute("Runaway", car.price)
			Notify.send(plot.owner, "🚨 Клиент уезжает без оплаты! Стреляй пеной!", "bad")
			freeBay(car)
			exitRoute(car, true, function()
				if car.state == "runaway" then
					local d = data(plot)
					if d then
						d.stats.runaways += 1
					end
					Rating.review(plot, 2, "Уехал без оплаты")
					Notify.send(plot.owner, ("💸 Беглец уехал, потеряно $%d"):format(car.price), "bad")
				end
			end)
		end)
		return
	end
	table.insert(st.pay, car)
	local idx = #st.pay
	local p = Config.PAY_SPOT
	Npc.walk(car.npc, { W(plot, p.X + (idx - 1) * 2.8, p.Z) }, 9, function()
		if car.npc then
			Npc.face(car.npc, W(plot, Config.REGISTER.X, Config.REGISTER.Z))
		end
		car.atRegister = true
		Cars.updatePay(plot)
	end)
	car.payWait = 0
	Cars.updatePay(plot)
end

function finishWash(car: Car, by: Player?)
	car.state = "done"
	car.model:SetAttribute("State", "done")
	car.model:SetAttribute("Stage", #car.stages + 1)
	local body = car.model:FindFirstChild("Body") :: BasePart?
	for _, d in ipairs(car.model:GetChildren()) do
		if d:IsA("BasePart") and d:GetAttribute("Paint") then
			d.Reflectance = car.wax and 0.18 or 0.08
		end
	end
	if body then
		local att = Instance.new("Attachment")
		att.Parent = body
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(180, 230, 255))
		e.Size = NumberSequence.new(0.6, 0)
		e.Lifetime = NumberRange.new(0.6, 1)
		e.Rate = 0
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 1
		e.Parent = att
		e:Emit(60)
	end
	local d = data(car.plot)
	if d then
		d.stats.cars += 1
		d.stats.today.cars += 1
	end
	for p in pairs(car.washers) do
		if p.Parent then
			Data.addXP(p, Config.XP_WASH)
		end
	end
	if Cars.hooks.washed then
		Cars.hooks.washed(by, car)
	end
	toPay(car)
end

-- игрок обработал клетки list на этапе stage (клиент шлёт пачками несколько раз в секунду)
function Cars.clean(player: Player, car: Car, stage: number, list: { any }): boolean
	if car.state ~= "wash" or car.stage ~= stage or not Plots.canWork(car.plot, player) then
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - car.model:GetPivot().Position).Magnitude > 34 then
		return false
	end
	-- «копилка» скорости: не быстрее, чем позволяет инструмент; что не влезло — клиент пришлёт ещё раз
	local d = Data.get(player)
	local tool = Config.Tools[d and d.tool or 1] or Config.Tools[1]
	local now = os.clock()
	local b = math.min(70, (budget[player] or 40) + (now - (lastSpot[player] or 0)) * 45 * tool.Speed)
	lastSpot[player] = now
	local changed = false
	for i = 1, math.min(#list, 60) do
		local c = list[i]
		if b >= 1 and type(c) == "number" and c % 1 == 0 and c >= 1 and c <= car.spotCount and (car.spotDone[c] or 0) < stage then
			b -= 1
			car.spotDone[c] = stage
			changed = true
		end
	end
	budget[player] = b
	if changed then
		car.started = true
		car.washers[player] = true
		if not checkStage(car, player) then
			syncCells(car)
		end
	end
	return changed
end

-- Мойщик или портал: за шаг обрабатывает кусок кузова подряд
function Cars.autoWashStep(car: Car): boolean
	if car.state ~= "wash" then
		return false
	end
	local left = math.ceil(car.spotCount / car.class.Spots)
	for i = 1, car.spotCount do
		if left > 0 and (car.spotDone[i] or 0) < car.stage then
			car.spotDone[i] = car.stage
			left -= 1
		end
	end
	car.started = true
	if not checkStage(car, nil) then
		syncCells(car)
	end
	return true
end

-- ---------------- касса ----------------
function Cars.updatePay(plot: any)
	local st = stateOf(plot)
	local first = st.pay[1]
	local prompt = plot.payPrompt :: ProximityPrompt
	if first and (first.atRegister or not first.npc) then
		prompt.Enabled = true
		prompt.ActionText = ("%s  $%d"):format(Lang.t("Принять оплату", plot.owner), first.price)
	else
		prompt.Enabled = false
	end
	plot.folder:SetAttribute("PayWaiting", #st.pay)
end

local REVIEWS_GOOD = { "Отличная мойка, машина блестит!", "Быстро и чисто, приеду ещё!", "Очень приятное место 👍", "Лучшая мойка в городе!", "Персонал молодцы!" }
local REVIEWS_SLOW = { "Долго ждал, но помыли хорошо", "Очередь большая, а так норм" }
local REVIEWS_PRICE = { "Дороговато…", "Цены кусаются" }
local REVIEWS_DIRTY = { "Грязно вокруг, лужи и мусор", "Территорию бы убрать" }
local REVIEWS_CHEAP = { "Дёшево и сердито!", "Супер цена!" }

local function pick(t: { string }): string
	return t[math.random(1, #t)]
end

function Cars.pay(player: Player?, plot: any): boolean
	if player and not Plots.canWork(plot, player) then
		return false
	end
	local st = stateOf(plot)
	local car = st.pay[1]
	if not car or not (car.atRegister or not car.npc) then
		return false
	end
	table.remove(st.pay, 1)
	local owner = plot.owner
	if owner then
		Data.addMoney(owner, car.price, "pay")
	end
	if player then
		Data.addXP(player, Config.XP_PAY)
	end
	Notify.float(plot.register.Position + Vector3.new(0, 3, 0), "+$" .. car.price, Color3.fromRGB(120, 255, 140))
	-- отзыв
	local d = data(plot)
	local stars = 5
	local text = pick(REVIEWS_GOOD)
	local waitPen = math.clamp((car.waited - 25) / 40, 0, 1.5)
	local normal = Config.Services.wash.Normal + (car.wax and Config.Services.wax.Normal or 0)
	local paid = d and (d.prices.wash + (car.wax and d.prices.wax or 0)) or normal
	local ratio = paid / normal
	local pricePen = math.clamp((ratio - 1.15) * 2.2, 0, 2.5)
	local dirtPen = math.min(1.5, #plot.litter:GetChildren() * 0.25)
	stars -= waitPen + pricePen + dirtPen
	if ratio < 0.8 then
		stars += 0.3
		text = pick(REVIEWS_CHEAP)
	end
	if pricePen >= math.max(waitPen, dirtPen) and pricePen > 0.4 then
		text = pick(REVIEWS_PRICE)
	elseif dirtPen >= waitPen and dirtPen > 0.4 then
		text = pick(REVIEWS_DIRTY)
	elseif waitPen > 0.4 then
		text = pick(REVIEWS_SLOW)
	end
	stars = math.clamp(math.floor(stars * 2 + 0.5) / 2, 1, 5)
	Rating.review(plot, stars, text)
	if car.npc then
		Npc.say(car.npc, Lang.t(stars >= 4 and "Спасибо! 😊" or stars >= 3 and "Спасибо" or "Хм…", owner), 2.5)
	end
	if Cars.hooks.paid then
		Cars.hooks.paid(player, car)
	end
	-- остальные в очереди к кассе подходят ближе
	for i, c in ipairs(st.pay) do
		if c.npc then
			local p = Config.PAY_SPOT
			c.atRegister = false
			Npc.walk(c.npc, { W(plot, p.X + (i - 1) * 2.8, p.Z) }, 8, function()
				c.atRegister = true
				if c.npc then
					Npc.face(c.npc, W(plot, Config.REGISTER.X, Config.REGISTER.Z))
				end
				Cars.updatePay(plot)
			end)
		end
	end
	Cars.updatePay(plot)
	-- водитель идёт к машине и уезжает
	car.state = "leaving"
	local function go()
		car.model:SetAttribute("State", "leaving")
		task.wait(0.9) -- моргнул фарами, посигналил — и поехал
		freeBay(car)
		exitRoute(car)
	end
	if car.npc then
		local cf = car.model:GetPivot()
		local door = cf * CFrame.new(car.model:GetAttribute("DoorX") or -4, 0, car.model:GetAttribute("DoorZ") or 0)
		local route = fromLobby(plot, car.bay)
		table.insert(route, door.Position)
		Npc.walk(car.npc, route, 10, function()
			if car.npc then
				car.npc:Destroy()
				car.npc = nil
			end
			go()
		end)
	else
		go()
	end
	return true
end

-- ---------------- пенный пистолет ----------------
function Cars.foam(player: Player, id: string, hit: Vector3): boolean
	local car = cars[id]
	if not car or car.state ~= "runaway" then
		return false
	end
	local plot = car.plot
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cf = Cars.cframe(car)
	if not root or (root.Position - cf.Position).Magnitude > 170 or (hit - cf.Position).Magnitude > 16 then
		return false
	end
	car.state = "caught"
	car.model:SetAttribute("State", "caught")
	car.model:SetAttribute("Runaway", nil)
	car.model:SetAttribute("Caught", workspace:GetServerTimeNow())
	stopAt(car, cf)
	-- машину заносит: скользит вперёд и разворачивается
	task.spawn(function()
		local start = cf
		local t0 = os.clock()
		local dir = math.random() < 0.5 and 1 or -1
		while os.clock() - t0 < 0.9 and car.model.Parent do
			local k = (os.clock() - t0) / 0.9
			local e = 1 - (1 - k) * (1 - k)
			car.model:PivotTo(start * CFrame.new(0, 0, -7 * e) * CFrame.Angles(0, dir * math.rad(75) * e, 0))
			RunService.Heartbeat:Wait()
		end
	end)
	local owner = plot.owner
	if owner then
		Data.addMoney(owner, car.price, "caught")
		local d = data(plot)
		if d then
			d.stats.caught += 1
		end
	end
	Data.addXP(player, 6)
	Notify.float(cf.Position + Vector3.new(0, 7, 0), "💰 +$" .. car.price, Color3.fromRGB(255, 225, 90))
	Notify.send(player, ("🎯 Попал! Возвращено $%d"):format(car.price), "money")
	if Cars.hooks.caught then
		Cars.hooks.caught(player, car)
	end
	task.delay(5, function()
		despawn(car)
	end)
	return true
end

function Cars.payReady(plot: any): Car?
	local st = states[plot]
	local first = st and st.pay[1]
	if first and (first.atRegister or not first.npc) then
		return first
	end
	return nil
end

-- машина в боксе k (для мойщика)
function Cars.inBay(plot: any, k: number): Car?
	local st = states[plot]
	return st and st.bays[k]
end

function Cars.find(id: string): Car?
	return cars[id]
end

-- Убрать все машины участка (хозяин ушёл)
function Cars.clearPlot(plot: any)
	for _, car in pairs(cars) do
		if car.plot == plot then
			despawn(car)
		end
	end
	states[plot] = nil
end

-- ---------------- главный цикл ----------------
local function spawnInterval(plot: any): (number, boolean)
	local ready = 0
	for k = 1, plot.bayCount do
		if Plots.bayReady(plot, k) then
			ready += 1
		end
	end
	if ready == 0 then
		return math.huge, false
	end
	-- в очереди не больше машин, чем готовых боксов; пока кто-то ждёт у мойки, новых не торопим
	local queue = stateOf(plot).queue
	local room = #queue < math.min(ready, Config.QUEUE_MAX)
	if not room then
		for _, car in ipairs(queue) do
			if car.state == "queue" then
				return math.huge, false
			end
		end
	end
	-- больше боксов, работников и выше рейтинг — больше клиентов
	local staff = 0
	if Cars.hasStaff then
		for _, id in ipairs(Config.StaffOrder) do
			staff += Cars.hasStaff(plot, id)
		end
	end
	local rating = plot.folder:GetAttribute("Rating") or 3
	local f = (1 + Config.CLIENT_PER_BAY * (ready - 1)) * (1 + Config.CLIENT_PER_STAFF * staff) * (0.7 + rating * 0.1)
	if Cars.adBoost then
		f *= Cars.adBoost(plot)
	end
	-- дорогие цены отпугивают
	local d = data(plot)
	if d then
		local ratio = d.prices.wash / Config.Services.wash.Normal
		f *= math.clamp(1.6 - ratio * 0.6, 0.25, 1.3)
	end
	return (workspace:GetAttribute("Night") and Config.CLIENT_NIGHT or Config.CLIENT_DAY) / f, room
end

function Cars.start()
	Remotes.event("Wash").OnServerEvent:Connect(function(player, id, stage, list)
		if type(id) ~= "string" or type(stage) ~= "number" or type(list) ~= "table" then
			return
		end
		local car = cars[id]
		if car then
			Cars.clean(player, car, math.floor(stage), list)
		end
	end)
	Remotes.event("Foam").OnServerEvent:Connect(function(player, id, hit)
		if type(id) == "string" and typeof(hit) == "Vector3" then
			Cars.foam(player, id, hit)
		end
	end)
	for _, plot in ipairs(Plots.list) do
		plot.payPrompt.Triggered:Connect(function(player)
			Cars.pay(player, plot)
		end)
	end
	task.spawn(function()
		while true do
			local dt = task.wait(0.5)
			for _, plot in ipairs(Plots.list) do
				if plot.owner then
					local st = stateOf(plot)
					-- копим время до следующего клиента; день, боксы и работники меняют скорость сразу
					local iv, room = spawnInterval(plot)
					st.ready += dt / iv
					if room and st.ready >= st.need then
						st.ready = 0
						st.need = 0.85 + math.random() * 0.3
						spawn(plot)
					end
					assignBays(plot)
				end
			end
			-- терпение
			for _, car in pairs(cars) do
				if car.state == "queue" or car.state == "toBay" or (car.state == "bay") or (car.state == "wash" and not car.started) then
					local temp = Cars.tempOk and not Cars.tempOk(car.plot, car.bay) and 2.2 or 1
					car.pat -= dt * temp
					car.waited += dt
					setPat(car)
					if car.pat <= 0 then
						leaveAngry(car, "Слишком долго ждал")
					elseif car.state == "bay" then
						tryStart(car)
					end
				elseif car.state == "paying" and car.atRegister then
					car.payWait = (car.payWait or 0) + dt
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastSpot[p] = nil
		budget[p] = nil
	end)
end

return Cars
