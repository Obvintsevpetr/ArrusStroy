-- Клиент ИГРЫ: музыка, снегопад, интерфейс, магазин, копание, эффекты.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
require(Shared.Lang).start() -- английский для игроков не из России
require(Shared.Fonts).start() -- единый шрифт Nunito (как Gagalin)
local Music = require(Shared.Music)
local Snowfall = require(Shared.Snowfall)
local UIKit = require(Shared.UIKit)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local Hud = require(script.Hud)
local ShopUI = require(script.ShopUI)
local UpgradeUI = require(script.UpgradeUI)
local Plow = require(script.Plow)
local SnowView = require(script.SnowView)
local FirstPerson = require(script.FirstPerson)
local DonateUI = require(script.DonateUI)
local Effects = require(script.Effects)
local EggView = require(script.EggView)
local VehicleUI = require(script.VehicleUI)
local TrainView = require(script.TrainView)

Music.start()
Snowfall.start(320)
require(Shared.Aurora).start()
require(Shared.Aurora).start(180) -- сияние и с другой стороны неба

local gui = Hud.build()
ShopUI.build(gui)
UpgradeUI.build(gui)
FirstPerson.start()
FirstPerson.watch(gui:WaitForChild("Shop"), "shop")
FirstPerson.watch(gui:WaitForChild("Upgrades"), "upgrades")
FirstPerson.watch(DonateUI.build(gui), "donate")
FirstPerson.watch(VehicleUI.build(gui), "salon")
SnowView.start()
Plow.start()
Effects.startGuideBeam()
task.spawn(EggView.start)
task.spawn(TrainView.start)
require(script.SantaFlight).start()
require(script.SleighFlight).start(gui)
require(script.StoryView).start(gui)
require(script.Compass).start(gui)

Remotes.event("Notify").OnClientEvent:Connect(function(text)
	UIKit.toast(text)
end)

Remotes.event("PlowFx").OnClientEvent:Connect(function(pos, hw, big)
	Effects.puff(pos, big and 2.5 or math.clamp((hw or 1) / 4, 0.2, 1.2))
end)

Remotes.event("SquareCleared").OnClientEvent:Connect(function(gain, bonus, zoneName)
	Music.chime(true)
	local text = ("▦ Квадрат очищен! +%s ❄"):format(Util.format(gain))
	if bonus and bonus > 0 then
		text ..= (" и бонус +%s 💰"):format(Util.format(bonus))
	end
	UIKit.toast(text .. "  •  " .. zoneName, Color3.fromRGB(30, 110, 60))
end)


Remotes.event("Sold").OnClientEvent:Connect(function(snowballs, coins)
	Music.chime(false)
	UIKit.toast(("Продано %s снежков → +%s 💰"):format(Util.format(snowballs), Util.format(coins)), Color3.fromRGB(30, 90, 60))
end)

Remotes.event("Victory").OnClientEvent:Connect(function(elapsed, returnAfter, mode)
	Effects.victory(elapsed, returnAfter, mode)
	FirstPerson.setFree("victory", true)
	-- экран, который покажется при возвращении в лобби
	local LoadingScreen = require(Shared.LoadingScreen)
	local screen = LoadingScreen.create("🎄 Новогодний дом", "Возвращаемся в лобби", {})
	pcall(function()
		game:GetService("TeleportService"):SetTeleportGui(screen.gui)
	end)
end)
