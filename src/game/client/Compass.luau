-- Компас вверху экрана: полоска со сторонами света двигается вместе с камерой.
-- Север — в сторону логова Деда Мороза (+Z), восток — -X. На полоске есть маячок 🏠 —
-- направление на дом (шале), а над самим домом висит значок с расстоянием.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)

local player = Players.LocalPlayer

local Compass = {}

local WIDTH = 440
local PX_PER_DEG = 3 -- видно ±73°
local HALF = WIDTH / 2

local DIRS = { "С", "СВ", "В", "ЮВ", "Ю", "ЮЗ", "З", "СЗ" }

-- азимут направления (dx, dz): 0 — север (+Z), 90 — восток (-X)
local function bearing(dx: number, dz: number): number
	return math.deg(math.atan2(-dx, dz)) % 360
end

local function wrap(d: number): number
	return (d + 180) % 360 - 180
end

function Compass.start(_hud: ScreenGui)
	-- свой экран без отступа под верхнюю панель Roblox: компас в одной строке с её кнопками
	local gui = Util.new("ScreenGui", {
		Name = "CompassUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 1,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local strip = Util.new("Frame", {
		Name = "Compass",
		Size = UDim2.fromOffset(WIDTH, 40),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(10, 15, 30),
		BackgroundTransparency = 0.35,
		ClipsDescendants = true,
		Parent = gui,
	})
	UIKit.corner(strip, 10)
	UIKit.stroke(strip, Color3.fromRGB(180, 200, 255), 1)
	UIKit.autoScale(strip)
	-- края полоски плавно гаснут
	Util.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.15, 0),
			NumberSequenceKeypoint.new(0.85, 0),
			NumberSequenceKeypoint.new(1, 0.6),
		}),
		Parent = strip,
	})

	type Mark = { obj: GuiObject, deg: number }
	local marks: { Mark } = {}
	for deg = 0, 345, 15 do
		local isDir = deg % 45 == 0
		if isDir then
			local name = DIRS[deg // 45 + 1]
			local label = UIKit.label({
				Size = UDim2.fromOffset(40, 24),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromOffset(0, 2),
				Text = name,
				TextColor3 = deg == 0 and Color3.fromRGB(255, 90, 90) or (deg % 90 == 0 and Color3.new(1, 1, 1) or Color3.fromRGB(180, 195, 225)),
				Parent = strip,
			})
			label.TextScaled = true
			table.insert(marks, { obj = label, deg = deg })
		else
			local tick = Util.new("Frame", {
				Size = UDim2.fromOffset(2, 8),
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0, 0, 1, -4),
				BackgroundColor3 = Color3.fromRGB(180, 195, 225),
				BorderSizePixel = 0,
				Parent = strip,
			})
			table.insert(marks, { obj = tick, deg = deg })
		end
	end
	-- маячок дома
	local home = UIKit.label({
		Size = UDim2.fromOffset(30, 30),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Text = "🏠",
		ZIndex = 3,
		Parent = strip,
	})
	-- стрелка-центр
	Util.new("Frame", {
		Size = UDim2.fromOffset(2, 26),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		BackgroundColor3 = UIKit.GOLD,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = strip,
	})
	-- градусы — мелко внизу по центру полоски
	local headingLabel = UIKit.label({
		Size = UDim2.fromOffset(44, 12),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -1),
		Text = "",
		TextColor3 = UIKit.GOLD,
		ZIndex = 4,
		Parent = strip,
	})
	headingLabel.TextStrokeTransparency = 0.4

	-- значок над домом, видно издалека
	local anchor = Util.part({
		Name = "HomeBeacon",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(Config.HOUSE_POS + Vector3.new(0, 26, 0)),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = workspace,
	})
	local bb = Util.new("BillboardGui", {
		Size = UDim2.fromOffset(150, 56),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 5000,
		Parent = anchor,
	})
	local icon = UIKit.label({ Size = UDim2.new(1, 0, 0.62, 0), Text = "🏠", Parent = bb })
	local dist = UIKit.label({
		Size = UDim2.new(1, 0, 0.38, 0),
		Position = UDim2.fromScale(0, 0.62),
		Text = "",
		TextColor3 = UIKit.GOLD,
		Parent = bb,
	})
	dist.TextStrokeTransparency = 0.3
	icon.TextStrokeTransparency = 1

	local lastText = ""
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then
			flat = cam.CFrame.UpVector -- смотрит прямо вниз — берём «верх» камеры
		end
		local heading = bearing(flat.X, flat.Z)
		for _, m in ipairs(marks) do
			local off = wrap(m.deg - heading) * PX_PER_DEG
			m.obj.Visible = math.abs(off) < HALF - 6
			m.obj.Position = UDim2.new(0, HALF + off, m.obj.Position.Y.Scale, m.obj.Position.Y.Offset)
		end
		local root = Util.getRoot(player)
		local pos = root and root.Position or cam.CFrame.Position
		local dx, dz = Config.HOUSE_POS.X - pos.X, Config.HOUSE_POS.Z - pos.Z
		local d = math.sqrt(dx * dx + dz * dz)
		local hOff = wrap(bearing(dx, dz) - heading) * PX_PER_DEG
		-- дом за пределами полоски — прижимаем значок к краю
		home.Position = UDim2.new(0, HALF + math.clamp(hOff, -HALF + 14, HALF - 14), 0.5, 0)
		home.Visible = d > 12
		bb.Enabled = d > 40
		local text = ("%d°"):format(math.floor(heading + 0.5) % 360)
		if text ~= lastText then
			headingLabel.Text = text
			lastText = text
		end
		dist.Text = ("≈ %d м"):format(math.floor(d / Config.STUDS_PER_METER))
	end)
end

return Compass
