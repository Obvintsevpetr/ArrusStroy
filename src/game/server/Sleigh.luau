-- Полёты на санях. Атрибут игрока Flying: "santa" — летит вместе с Дедом Морозом (один круг за монеты),
-- "own" — свои сани (Game Pass PassSleigh), летает сам. Персонажа двигает клиент игрока (SleighFlight),
-- сервер только разрешает полёт и приделывает к игроку модель саней (её видят все).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Lang = require(Shared.Lang)
local Remotes = require(Shared.Remotes)
local SleighModel = require(Shared.SleighModel)

local Sleigh = {}

-- задаёт сервер игры
Sleigh.onCoins = nil :: ((Player) -> ())? -- обновить таблицу лидеров
Sleigh.exitVehicle = nil :: ((Player) -> ())?
Sleigh.kiosk = nil :: BasePart?
Sleigh.tripKiosk = nil :: BasePart? -- сани на базе: полёт в логово
Sleigh.tripHome = nil :: BasePart? -- сани в логове: полёт обратно

local folder: Folder
local models: { [Player]: Model } = {}
local rideToken: { [Player]: number } = {}

local function unmount(player: Player)
	local m = models[player]
	models[player] = nil
	if m then
		m:Destroy()
	end
end

-- свои сани: модель приваривается к игроку, игрок сидит на месте Деда Мороза
local function mount(player: Player)
	unmount(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local m = SleighModel.build({ santa = false, name = "Sleigh_" .. player.UserId })
	local root = m.PrimaryPart :: BasePart
	m:PivotTo(hrp.CFrame * SleighModel.SEAT:Inverse())
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Massless = true
			if d ~= root then
				Util.new("WeldConstraint", { Part0 = root, Part1 = d, Parent = d })
			end
		end
	end
	Util.new("WeldConstraint", { Part0 = hrp, Part1 = root, Parent = root })
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	m.Parent = folder
	models[player] = m
end

-- места пассажиров: в санях Деда Мороза и в своих санях игроков
local santaSeats: { [number]: Player } = {}
local passengers: { [Player]: { [number]: Player } } = {} -- хозяин саней → места

local function freeSeat(seats: { [number]: Player }): number?
	for i = 1, #SleighModel.SEATS do
		local p = seats[i]
		if p and (not p.Parent) then
			seats[i] = nil
		end
		if not seats[i] then
			return i
		end
	end
	return nil
end

local function updateSantaFree()
	local n = 0
	for i = 1, #SleighModel.SEATS do
		if not santaSeats[i] or not santaSeats[i].Parent then
			n += 1
		end
	end
	workspace:SetAttribute("SantaFree", n)
end

local function releaseSeats(player: Player)
	for i, p in pairs(santaSeats) do
		if p == player then
			santaSeats[i] = nil
		end
	end
	updateSantaFree()
	for _, seats in pairs(passengers) do
		for i, p in pairs(seats) do
			if p == player then
				seats[i] = nil
			end
		end
	end
end

-- пассажир своих саней приваривается к саням на сервере: тогда он летит вместе с ними
-- без отставания у всех игроков (саней и друзей двигает клиент хозяина)
local function detachPassenger(player: Player)
	local hrp = Util.getRoot(player)
	local w = hrp and hrp:FindFirstChild("PassengerWeld")
	if hrp and w then
		w:Destroy()
		hrp.RootPriority = hrp:GetAttribute("OldRootPriority") or 0
		pcall(function()
			hrp:SetNetworkOwner(player)
		end)
	end
end

local function attachPassenger(owner: Player, player: Player, idx: number)
	for _ = 1, 20 do
		if player:GetAttribute("Flying") ~= "passenger" or player:GetAttribute("RideWith") ~= owner.UserId then
			return
		end
		local m = models[owner]
		local root = m and m.PrimaryPart
		local hrp = Util.getRoot(player)
		local ownerRoot = Util.getRoot(owner)
		if m and root and hrp and ownerRoot then
			detachPassenger(player)
			if hrp:GetAttribute("OldRootPriority") == nil then
				hrp:SetAttribute("OldRootPriority", hrp.RootPriority)
			end
			hrp.RootPriority = -127 -- главным в связке остаётся хозяин саней
			local seat = SleighModel.SEATS[idx] or SleighModel.PASSENGER
			hrp.CFrame = m:GetPivot() * seat
			local w = Instance.new("Weld")
			w.Name = "PassengerWeld"
			w.Part0 = root
			w.Part1 = hrp
			w.C0 = root.CFrame:Inverse() * m:GetPivot() * seat
			w.C1 = CFrame.new()
			w.Parent = hrp
			pcall(function()
				ownerRoot:SetNetworkOwner(owner)
			end)
			return
		end
		task.wait(0.1)
	end
end

local function setFlying(player: Player, mode: string?)
	if player:GetAttribute("Flying") == mode then
		return
	end
	player:SetAttribute("Flying", mode)
end

local function onFlyingChanged(player: Player)
	local mode = player:GetAttribute("Flying")
	if mode ~= "passenger" then
		detachPassenger(player)
	end
	if mode ~= "santa" and mode ~= "passenger" then
		releaseSeats(player)
		player:SetAttribute("RideWith", nil)
	end
	if mode ~= "own" then
		-- хозяин приземлился: пассажиры тоже выходят
		local seats = passengers[player]
		passengers[player] = nil
		if seats then
			for _, p in pairs(seats) do
				if p.Parent and p:GetAttribute("Flying") == "passenger" then
					setFlying(p, nil)
				end
			end
		end
	end
	if mode then
		if Sleigh.exitVehicle then
			Sleigh.exitVehicle(player)
		end
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:UnequipTools()
		end
	end
	if mode == "own" or mode == "trip" or mode == "triphome" then
		-- клиент сначала поднимет персонажа, модель приделаем чуть позже
		task.delay(0.15, function()
			if player:GetAttribute("Flying") == mode then
				mount(player)
			end
		end)
	else
		unmount(player)
	end
end

local function onRequest(player: Player, action: any, arg: any): (boolean, string)
	if workspace:GetAttribute("Victory") then
		return false, ""
	end
	local story = workspace:GetAttribute("Story")
	if workspace:GetAttribute("StoryLock") or (story and story ~= "done" and action ~= "triphome") then
		return false, Lang.t("Сейчас не до полётов — Деду Морозу нужна помощь!", player)
	end
	local flying = player:GetAttribute("Flying")
	if action == "leave" then
		if flying == "passenger" then
			setFlying(player, nil)
		end
		return true, ""
	end
	if action == "board" then
		-- запрыгнул в чужие сани
		local owner = type(arg) == "number" and Players:GetPlayerByUserId(arg) or nil
		if flying or not owner or owner == player or owner:GetAttribute("Flying") ~= "own" then
			return false, ""
		end
		local a, b = Util.getRoot(player), Util.getRoot(owner)
		if not a or not b or (a.Position - b.Position).Magnitude > 16 then
			return false, ""
		end
		passengers[owner] = passengers[owner] or {}
		local idx = freeSeat(passengers[owner])
		if not idx then
			return false, Lang.t("В этих санях все места заняты", player)
		end
		passengers[owner][idx] = player
		player:SetAttribute("Seat", idx)
		player:SetAttribute("RideWith", owner.UserId)
		setFlying(player, "passenger")
		task.spawn(attachPassenger, owner, player, idx)
		return true, Lang.t("🛷 Ты в санях! Пробел — выпрыгнуть", player)
	end
	if action == "trip" or action == "triphome" then
		local toLair = action == "trip"
		if toLair and not (player:GetAttribute("StoryDone") or workspace:GetAttribute("StoryDone")) then
			return false, Lang.t("🔒 Пока недоступно — сначала пройди финальную миссию и спаси Деда Мороза", player)
		end
		if flying then
			return false, Lang.t("Ты уже в полёте", player)
		end
		local root = Util.getRoot(player)
		local spot = toLair and Sleigh.tripKiosk or Sleigh.tripHome
		if not root or not spot or (root.Position - spot.Position).Magnitude > 22 then
			return false, Lang.t("Подойди к саням", player)
		end
		player:SetAttribute("FlyT", workspace:GetServerTimeNow())
		setFlying(player, action)
		local token = (rideToken[player] or 0) + 1
		rideToken[player] = token
		task.delay(Config.FLIGHT_T, function()
			if rideToken[player] == token and player:GetAttribute("Flying") == action then
				setFlying(player, nil)
				local character = player.Character
				if character then
					local dest = toLair and Config.TRIP_LAIR or Config.TRIP_POS
					character:PivotTo(CFrame.new(dest + Vector3.new(9, 4, 0)))
				end
			end
		end)
		return true, toLair and Lang.t("🛷 Летим в логово Деда Мороза!", player) or Lang.t("🛷 Летим домой, на курорт!", player)
	end
	if action == "ride" then
		if flying then
			return false, Lang.t("Ты уже в полёте", player)
		end
		local root = Util.getRoot(player)
		if not root or not Sleigh.kiosk or (root.Position - Sleigh.kiosk.Position).Magnitude > 20 then
			return false, Lang.t("Подойди к киоску Деда Мороза на базе", player)
		end
		local idx = freeSeat(santaSeats)
		if not idx then
			return false, Lang.t("🎅 Все места в санях заняты — подожди, скоро освободятся", player)
		end
		local coins = player:GetAttribute("Coins") or 0
		if coins < Config.SANTA_RIDE_PRICE then
			return false, Lang.t(("Не хватает %s монет"):format(Util.format(Config.SANTA_RIDE_PRICE - coins)), player)
		end
		player:SetAttribute("Coins", coins - Config.SANTA_RIDE_PRICE)
		if Sleigh.onCoins then
			Sleigh.onCoins(player)
		end
		santaSeats[idx] = player
		player:SetAttribute("Seat", idx)
		updateSantaFree()
		setFlying(player, "santa")
		local token = (rideToken[player] or 0) + 1
		rideToken[player] = token
		task.delay(Config.SANTA_LAP, function()
			if rideToken[player] == token and player:GetAttribute("Flying") == "santa" then
				setFlying(player, nil)
			end
		end)
		return true, Lang.t("🎅 Хо-хо-хо! Летим вокруг долины!", player)
	elseif action == "fly" then
		if not player:GetAttribute("PassSleigh") then
			return false, Lang.t("Свои сани продаются в магазине доната 🛷", player)
		end
		if flying and flying ~= "own" then
			return false, Lang.t("Сейчас ты летишь пассажиром", player)
		end
		setFlying(player, if flying == "own" then nil else "own")
		return true, ""
	end
	return false, ""
end

function Sleigh.stopAll()
	for _, p in ipairs(Players:GetPlayers()) do
		setFlying(p, nil)
	end
end

function Sleigh.start(mapFolder: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Sleighs"
	folder.Parent = mapFolder
	Remotes.func("Sleigh").OnServerInvoke = onRequest
	updateSantaFree()

	local function setup(player: Player)
		player:GetAttributeChangedSignal("Flying"):Connect(function()
			onFlyingChanged(player)
		end)
		player.CharacterAdded:Connect(function()
			rideToken[player] = (rideToken[player] or 0) + 1
			setFlying(player, nil)
			unmount(player)
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, p in ipairs(Players:GetPlayers()) do
		setup(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		releaseSeats(p)
		local seats = passengers[p]
		passengers[p] = nil
		if seats then
			for _, q in pairs(seats) do
				if q.Parent then
					setFlying(q, nil)
				end
			end
		end
		unmount(p)
		rideToken[p] = nil
	end)
end

return Sleigh
