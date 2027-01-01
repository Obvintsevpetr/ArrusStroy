-- Покупку видно и слышно: большая карточка с предметом, «минус деньги», конфетти,
-- а над коробкой у входа прыгает значок того, что в ней лежит.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)
local Art = require(script.Parent.Art)
local C = UI.C

local Bought = {}

local player = Players.LocalPlayer
-- отдельный слой поверх планшета
local gui = Instance.new("ScreenGui")
gui.Name = "BoughtUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local token = 0
local COLORS = { C.gold, C.aqua, C.green, Color3.fromRGB(255, 120, 170), C.orange, C.sky }

local function confetti()
	for i = 1, 34 do
		local p = UI.frame(gui, UDim2.fromOffset(math.random(8, 14), math.random(12, 20)), UDim2.fromScale(0.5, 0.42), COLORS[i % #COLORS + 1])
		UI.corner(p, 3)
		p.ZIndex = 3
		local a = math.random() * math.pi * 2
		local d = math.random(140, 420)
		UI.tween(p, 0.45, { Position = UDim2.new(0.5, math.cos(a) * d, 0.42, math.sin(a) * d * 0.7 - 60), Rotation = math.random(-200, 200) })
		task.delay(0.45, function()
			UI.tween(p, 0.9, { Position = p.Position + UDim2.fromOffset(math.random(-40, 40), 420), BackgroundTransparency = 1, Rotation = math.random(-500, 500) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.95)
			p:Destroy()
		end)
	end
end

-- id — предмет, работник или "bay"; price — сколько ушло денег
function Bought.show(id: string, price: number, extra: string?)
	token += 1
	local my = token
	for _, c in ipairs(gui:GetChildren()) do
		c:Destroy()
	end
	UI.play("coin")
	task.delay(0.12, UI.play, "ping")
	local card = UI.frame(gui, UDim2.fromOffset(300, 300), UDim2.fromScale(0.5, 0.42), C.white, 1)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	-- лучи за предметом
	local rays = UI.frame(card, UDim2.fromScale(1, 1), nil, C.white, 1)
	for i = 0, 5 do
		local r = UI.frame(rays, UDim2.fromOffset(34, 430), UDim2.fromScale(0.5, 0.5), C.gold, 0.45)
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Rotation = i * 30
		UI.corner(r, 17)
	end
	local disc = UI.frame(card, UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.07, 0.07), C.white)
	disc.ZIndex = 2
	UI.corner(disc, 200)
	UI.grad(disc, Color3.fromRGB(225, 248, 255), C.sky, 90)
	UI.stroke(disc, C.white, 8, 0)
	Art.item(disc, id, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.08))
	if extra then
		local e = UI.text(disc, extra, UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.25, 0.76), C.deep)
		e.ZIndex = 4
	end
	-- зелёная печать «готово»
	local ok = UI.frame(card, UDim2.fromOffset(92, 92), UDim2.new(1, -46, 0, 46), C.green)
	ok.AnchorPoint = Vector2.new(0.5, 0.5)
	ok.ZIndex = 4
	UI.corner(ok, 46)
	UI.stroke(ok, C.white, 6, 0)
	local mark = UI.text(ok, "✔", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.15), C.white)
	local lim = mark:FindFirstChildOfClass("UITextSizeConstraint")
	if lim then
		lim.MaxTextSize = 64
	end
	local os = Instance.new("UIScale")
	os.Scale = 0
	os.Parent = ok
	-- минус деньги
	local pay = UI.frame(card, UDim2.fromOffset(190, 62), UDim2.new(0.5, 0, 1, 4), C.red)
	pay.AnchorPoint = Vector2.new(0.5, 0.5)
	pay.ZIndex = 4
	UI.corner(pay, 31)
	UI.grad(pay, Color3.fromRGB(255, 120, 110), Color3.fromRGB(215, 50, 65), 90)
	UI.stroke(pay, C.white, 5, 0)
	UI.text(pay, "−" .. UI.money(price), UDim2.new(1, -24, 1, -18), UDim2.fromOffset(12, 9), C.white)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = card
	local k = math.min(1, workspace.CurrentCamera.ViewportSize.Y / 720)
	UI.tween(sc, 0.35, { Scale = k }, Enum.EasingStyle.Back)
	UI.tween(rays, 2.4, { Rotation = 80 }, Enum.EasingStyle.Linear)
	task.delay(0.28, function()
		UI.tween(os, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	confetti()
	task.delay(1.75, function()
		if token ~= my then
			return
		end
		UI.tween(card, 0.35, { Position = UDim2.new(0.5, 0, 1, 120) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		UI.tween(sc, 0.35, { Scale = 0.2 })
		task.wait(0.4)
		if token == my then
			card:Destroy()
		end
	end)
end

-- ---------------- значки над коробками ----------------
local marks: { [Model]: BillboardGui } = {}
local function mark(box: Model): BillboardGui
	local root = box.PrimaryPart :: BasePart
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(86, 108)
	b.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	b.AlwaysOnTop = true
	b.MaxDistance = 260
	b.Adornee = root
	b.Parent = gui
	local d = UI.frame(b, UDim2.fromOffset(72, 72), UDim2.fromOffset(7, 4), C.white)
	d.Name = "Disc"
	UI.corner(d, 36)
	UI.grad(d, C.aqua, C.sky, 90)
	UI.stroke(d, C.white, 4, 0)
	Art.item(d, box:GetAttribute("Item") or "", UDim2.fromScale(0.84, 0.84), UDim2.fromScale(0.08, 0.06))
	local a = UI.text(b, "▼", UDim2.fromOffset(36, 30), UDim2.fromOffset(25, 76), C.gold)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = C.deep
	st.Parent = a
	return b
end

function Bought.start()
	Remotes.event("Bought").OnClientEvent:Connect(function(id, _k, price)
		Bought.show(id, price)
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local bob = math.sin(os.clock() * 4) * 0.5
		for box, b in pairs(marks) do
			if not box.Parent or box:GetAttribute("Carrier") or box:GetAttribute("Placed") then
				b:Destroy()
				marks[box] = nil
			else
				b.StudsOffsetWorldSpace = Vector3.new(0, 3.6 + bob, 0)
			end
		end
		acc += dt
		if acc < 0.3 then
			return
		end
		acc = 0
		local i = player:GetAttribute("Plot")
		local plots = workspace:FindFirstChild("Plots")
		local plot = i and plots and plots:FindFirstChild("Plot" .. i)
		local boxes = plot and plot:FindFirstChild("Boxes")
		for _, box in ipairs(boxes and boxes:GetChildren() or {}) do
			if box:IsA("Model") and box.Name == "Box" and box.PrimaryPart and not marks[box] and not box:GetAttribute("Carrier") and not box:GetAttribute("Placed") then
				marks[box] = mark(box)
			end
		end
	end)
end

return Bought
