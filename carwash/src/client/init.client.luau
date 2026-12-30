-- My car wash tycoon — клиент.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = 60

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local Menu = require(script.Menu)
local Hud = require(script.Hud)
local Tablet = require(script.Tablet)
local CarView = require(script.CarView)
local WashView = require(script.WashView)
local FoamGun = require(script.FoamGun)
local Carry = require(script.Carry)
local Grime = require(script.Grime)
local Build = require(script.Build)
local Thermo = require(script.Thermo)
local NightLights = require(script.NightLights)
local Sfx = require(script.Sfx)

Menu.start()
Hud.start()
Tablet.start()
CarView.start()
WashView.start()
FoamGun.start()
Carry.start()
Grime.start()
Build.start()
Thermo.start()
NightLights.start()
Sfx.start()
