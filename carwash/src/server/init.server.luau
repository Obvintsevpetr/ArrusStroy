-- My car wash tycoon — сервер. Связывает все системы.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Lang = require(Shared.Lang)

local World = require(script.World)
local Data = require(script.Data)
local Plots = require(script.Plots)
local Npc = require(script.Npc)
local Notify = require(script.Notify)
local Rating = require(script.Rating)
local Cars = require(script.Cars)
local Shop = require(script.Shop)
local Litter = require(script.Litter)
local Progress = require(script.Progress)
local Business = require(script.Business)
local Climate = require(script.Climate)

Npc.setupGroups()
World.start()
Plots.start()
Data.start()

-- сеть
Remotes.event("Notify")
Remotes.event("Float")
Remotes.event("Home").OnServerEvent:Connect(function(player)
	Plots.home(player)
end)

-- ---------------- участок ----------------
Plots.onClaim = function(player, plot)
	Shop.restore(player, plot)
	Rating.update(plot)
	Plots.home(player)
	Progress.onClaim(player)
	Progress.check(player)
	Business.onClaim(player, plot)
	Notify.send(player, "🏁 Это твоя мойка! Открой планшет, чтобы купить оборудование", "good")
end

Shop.onBays = function(plot)
	Rating.update(plot)
	Business.restoreWalls(plot)
	if plot.owner then
		Progress.check(plot.owner)
	end
end

-- ---------------- события для обучения и квестов ----------------
Shop.hooks.bought = Progress.onBought
Shop.hooks.picked = Progress.onPicked
Shop.hooks.dropped = Progress.onDropped
Shop.hooks.unpacked = Progress.onUnpacked
Shop.hooks.moved = Progress.onMoved
Shop.hooks.bay = function(player)
	Progress.check(player)
end

Cars.hooks.washed = function(player, car)
	Progress.onWashed(player, car)
	-- после мойки в боксе остаётся лужа
	if math.random() < 0.6 then
		Litter.puddle(car.plot, car.bay)
	end
end
Cars.hooks.paid = Progress.onPaid
Cars.hooks.caught = function(player, car)
	Progress.event(car.plot.owner, "caught")
	if player ~= car.plot.owner then
		Progress.event(player, "caught")
	end
end
Litter.onCleaned = function(player, plot)
	Progress.event(plot and plot.owner or player, "clean")
	if plot then
		Rating.update(plot)
	end
end

Data.onMoney = function(player, amount, reason)
	Progress.onMoney(player, amount, reason)
end
Data.onLevelUp = function(player, lv)
	Notify.send(player, ("⭐ Новый уровень %d! Открылись новые товары"):format(lv), "good")
	Progress.check(player)
end

-- ---------------- игроки ----------------
-- слот выбран — подключаем все системы к его данным
local function begin(player: Player)
	Progress.ensureDaily(player)
	Progress.sync(player)
	Shop.sync(player)
	Business.onJoin(player)
	if player.Character then
		Business.applyUniform(player, player.Character)
	end
end

-- меню при входе: сохранения, потом участок
local picking: { [Player]: boolean } = {}
Remotes.func("Menu").OnServerInvoke = function(player, action, n)
	if action == "slots" then
		return Data.list(player)
	elseif action == "plots" then
		local out = {}
		for i, plot in ipairs(Plots.list) do
			out[i] = plot.owner and plot.owner.DisplayName or false
		end
		return out
	end
	if type(n) ~= "number" or n % 1 ~= 0 or picking[player] then
		return false
	end
	picking[player] = true
	local ok = false
	if action == "play" and n >= 1 and n <= Data.SLOTS then
		if Data.load(player, n) then
			begin(player)
			ok = true
		end
	elseif action == "delete" and n >= 1 and n <= Data.SLOTS then
		ok = Data.delete(player, n)
	elseif action == "claim" and Plots.list[n] and Data.get(player) then
		ok = Plots.claimFor(player, Plots.list[n])
	end
	picking[player] = nil
	return ok
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		Shop.dropToDelivery(player)
		local hum = character:WaitForChild("Humanoid", 5) :: Humanoid?
		if hum then
			hum.Died:Connect(function()
				Shop.dropToDelivery(player)
			end)
		end
		task.wait(0.2)
		if Plots.byOwner[player] then
			Plots.home(player)
		end
	end)
	-- одежда работника мойки
	player.CharacterAppearanceLoaded:Connect(function(character)
		Business.applyUniform(player, character)
	end)
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, p)
end

Players.PlayerRemoving:Connect(function(player)
	local plot = Plots.byOwner[player]
	if plot then
		Cars.clearPlot(plot)
	end
	Business.onLeave(player)
	Plots.release(player)
	Data.release(player)
end)

Lang.start()
Cars.start()
Shop.start()
Rating.start()
Litter.start()
Progress.start()
Business.start()
Climate.start()
Cars.tempOk = Climate.carOk

World.onNewDay = function(day)
	Climate.newDay(day)
	Business.newDay(day)
	for _, p in ipairs(Players:GetPlayers()) do
		Progress.ensureDaily(p)
	end
end

local _ = { Config, HttpService }
print("[CarWash] server ready")
