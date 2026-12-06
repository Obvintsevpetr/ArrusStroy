-- Клиент ИГРЫ: музыка, снегопад, интерфейс, магазин, копание, эффекты.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Music = require(Shared.Music)
local Snowfall = require(Shared.Snowfall)
local UIKit = require(Shared.UIKit)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local Hud = require(script.Hud)
local ShopUI = require(script.ShopUI)
local Digging = require(script.Digging)
local Effects = require(script.Effects)

Music.start()
Snowfall.start(320)

local gui = Hud.build()
ShopUI.build(gui)
Digging.start()
Effects.startGuideBeam()

Remotes.event("Notify").OnClientEvent:Connect(function(text)
	UIKit.toast(text)
end)

Remotes.event("DigFx").OnClientEvent:Connect(function(pos, radius)
	Effects.puff(pos, radius or 0)
end)

Remotes.event("Gain").OnClientEvent:Connect(function(amount, pos)
	Effects.floatText(pos, "+" .. tostring(amount) .. " ❄", Color3.fromRGB(190, 235, 255))
end)

Remotes.event("Sold").OnClientEvent:Connect(function(snowballs, coins)
	Music.chime(false)
	UIKit.toast(("Продано %s снежков → +%s 💰"):format(Util.format(snowballs), Util.format(coins)), Color3.fromRGB(30, 90, 60))
end)

Remotes.event("Victory").OnClientEvent:Connect(function(elapsed, returnAfter)
	Effects.victory(elapsed, returnAfter)
end)
