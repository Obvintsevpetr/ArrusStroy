-- My car wash tycoon — клиент.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = 60

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local Hud = require(script.Hud)
local Tablet = require(script.Tablet)
local CarView = require(script.CarView)
local WashView = require(script.WashView)
local FoamGun = require(script.FoamGun)
local Carry = require(script.Carry)
local Thermo = require(script.Thermo)
local NightLights = require(script.NightLights)
local Sfx = require(script.Sfx)

Hud.start()
Tablet.start()
CarView.start()
WashView.start()
FoamGun.start()
Carry.start()
Thermo.start()
NightLights.start()
Sfx.start()
