-- Машины: окно автосалона (купить / сесть) и панель бункера над кнопкой лопаты
-- (сколько снега в машине и кнопка «Сесть / Выйти», клавиша V).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Music = require(Shared.Music)
local Remotes = require(Shared.Remotes)

local vehicleFunc = Remotes.func("Vehicle")
local player = Players.LocalPlayer

local VehicleUI = {}

local function owns(id: number): boolean
	local s = player:GetAttribute("Vehicles")
	return type(s) == "string" and string.sub(s, id, id) == "1"
end

local function ownsAny(): boolean
	local s = player:GetAttribute("Vehicles")
	return type(s) == "string" and string.find(s, "1", 1, true) ~= nil
end

local busy = false
local function request(action: string, id: number?)
	if busy then
		return
	end
	busy = true
	local ok, okFlag, message = pcall(function()
		return vehicleFunc:InvokeServer(action, id)
	end)
	busy = false
	if ok and message and message ~= "" then
		UIKit.toast(message, okFlag and Color3.fromRGB(30, 100, 60) or Color3.fromRGB(110, 30, 40))
	end
	if ok and okFlag and action == "buy" then
		Music.chime(true)
	end
end

local function toggleDrive()
	if (player:GetAttribute("Driving") or 0) > 0 then
		request("exit")
	elseif ownsAny() then
		request("drive", player:GetAttribute("VehSel") or 0)
	end
end

-- ---------------- Окно автосалона ----------------
local function buildSalon(gui: ScreenGui): Frame
	local window = UIKit.panel({
		Name = "Salon",
		Size = UDim2.fromOffset(640, 470),
		Position = UDim2.fromScale(0.5, 0.52),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	local scale = Util.new("UIScale", { Parent = window })
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, vp.X / 680, vp.Y / 520)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	UIKit.label({
		Size = UDim2.new(1, -300, 0, 40),
		Position = UDim2.fromOffset(16, 10),
		Text = "🚜 Автосалон",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UIKit.GOLD,
		Parent = window,
	})
	local coinsLabel = UIKit.label({
		Size = UDim2.new(0, 200, 0, 30),
		Position = UDim2.new(1, -270, 0, 15),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = UIKit.GOLD,
		Parent = window,
	})
	UIKit.button({
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(1, -56, 0, 10),
		Text = "✖",
		Parent = window,
	}, function()
		window.Visible = false
	end)
	UIKit.label({
		Size = UDim2.new(1, -32, 0, 22),
		Position = UDim2.fromOffset(16, 54),
		Text = "Машина чистит широкую полосу и возит много снега. Выгружай его на оранжевой площадке рядом.",
		TextColor3 = Color3.fromRGB(190, 215, 255),
		Parent = window,
	})

	local list = Util.new("Frame", {
		Size = UDim2.new(1, -32, 1, -96),
		Position = UDim2.fromOffset(16, 84),
		BackgroundTransparency = 1,
		Parent = window,
	})
	Util.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local refreshers = {}
	for _, v in ipairs(Config.Vehicles) do
		local card = Util.new("Frame", {
			Size = UDim2.new(1, 0, 0, 70),
			BackgroundColor3 = Color3.fromRGB(35, 50, 90),
			BorderSizePixel = 0,
			LayoutOrder = v.Id,
			Parent = list,
		})
		UIKit.corner(card, 10)
		UIKit.label({
			Size = UDim2.new(1, -150, 0, 30),
			Position = UDim2.fromOffset(10, 5),
			Text = v.Icon .. " " .. v.Name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = card,
		})
		UIKit.label({
			Size = UDim2.new(1, -150, 0, 24),
			Position = UDim2.fromOffset(10, 39),
			Text = ("↔ %s м  •  ⚡ %s м/с  •  ❄ %s"):format(v.Width / 2, v.Speed / 2, Util.format(v.Capacity)),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(190, 215, 255),
			Parent = card,
		})
		local btn = UIKit.button({
			Size = UDim2.fromOffset(130, 52),
			Position = UDim2.new(1, -140, 0, 9),
			Text = "",
			Parent = card,
		}, function()
			if not owns(v.Id) then
				request("buy", v.Id)
			elseif (player:GetAttribute("Driving") or 0) == v.Id then
				request("exit")
			else
				request("drive", v.Id)
			end
		end)
		table.insert(refreshers, function()
			local coins = player:GetAttribute("Coins") or 0
			if (player:GetAttribute("Driving") or 0) == v.Id then
				btn.Text = "Выйти ✔"
				btn.BackgroundColor3 = Color3.fromRGB(60, 120, 80)
			elseif owns(v.Id) then
				btn.Text = "Сесть 🚜"
				btn.BackgroundColor3 = UIKit.GREEN
			else
				btn.Text = "💰 " .. Util.format(v.Price)
				btn.BackgroundColor3 = coins >= v.Price and UIKit.GREEN or Color3.fromRGB(120, 60, 60)
			end
		end)
	end

	local function refresh()
		coinsLabel.Text = "💰 " .. Util.format(player:GetAttribute("Coins") or 0)
		for _, fn in ipairs(refreshers) do
			fn()
		end
	end
	for _, attr in ipairs({ "Coins", "Vehicles", "Driving" }) do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "VehiclePrompt" then
			refresh()
			window.Visible = true
		end
	end)
	-- закрыть, если ушёл от салона
	local kiosk: BasePart? = nil
	RunService.Heartbeat:Connect(function()
		if not window.Visible then
			return
		end
		if not kiosk then
			local map = workspace:FindFirstChild("Map")
			local garage = map and map:FindFirstChild("Garage")
			kiosk = garage and garage:FindFirstChild("SalonKiosk") :: BasePart?
		end
		local root = Util.getRoot(player)
		if root and kiosk and (root.Position - kiosk.Position).Magnitude > 40 then
			window.Visible = false
		end
	end)
	return window
end

-- ---------------- Панель бункера (над кнопкой лопаты) ----------------
local function buildHopper(gui: ScreenGui)
	local panel = UIKit.panel({
		Name = "Hopper",
		Size = UDim2.fromOffset(380, 50),
		Position = UDim2.new(0.5, 0, 1, -84),
		AnchorPoint = Vector2.new(0.5, 1),
		Visible = false,
		Parent = gui,
	})
	UIKit.autoScale(panel)
	local back = Util.new("Frame", {
		Size = UDim2.new(1, -140, 0, 34),
		Position = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Color3.fromRGB(10, 15, 30),
		BorderSizePixel = 0,
		Parent = panel,
	})
	UIKit.corner(back, 8)
	local fill = Util.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 170, 60),
		BorderSizePixel = 0,
		Parent = back,
	})
	UIKit.corner(fill, 8)
	local text = UIKit.label({
		Size = UDim2.new(1, -12, 1, -8),
		Position = UDim2.fromOffset(6, 4),
		ZIndex = 2,
		Text = "",
		Parent = back,
	})
	local btn = UIKit.button({
		Size = UDim2.fromOffset(120, 34),
		Position = UDim2.new(1, -128, 0, 8),
		Text = "",
		BackgroundColor3 = UIKit.GREEN,
		Parent = panel,
	}, toggleDrive)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

	local function update()
		local driving = player:GetAttribute("Driving") or 0
		panel.Visible = ownsAny() and not workspace:GetAttribute("Victory")
		local id = driving > 0 and driving or (player:GetAttribute("VehSel") or 0)
		local v = Config.Vehicles[id]
		local load = math.floor(player:GetAttribute("VSnow") or 0)
		local cap = v and v.Capacity or 1
		local ratio = math.clamp(load / cap, 0, 1)
		TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(ratio, 1) }):Play()
		fill.BackgroundColor3 = ratio >= 1 and UIKit.ACCENT or Color3.fromRGB(255, 170, 60)
		text.Text = ("%s %s / %s"):format(v and v.Icon or "🚜", Util.format(load), Util.format(cap))
		if driving > 0 then
			btn.Text = touch and "Выйти" or "Выйти [V]"
			btn.BackgroundColor3 = Color3.fromRGB(170, 70, 60)
		else
			btn.Text = touch and "Сесть 🚜" or "Сесть [V]"
			btn.BackgroundColor3 = UIKit.GREEN
		end
	end
	for _, attr in ipairs({ "Driving", "VSnow", "VehSel", "Vehicles" }) do
		player:GetAttributeChangedSignal(attr):Connect(update)
	end
	workspace:GetAttributeChangedSignal("Victory"):Connect(update)
	update()

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.V and ownsAny() then
			toggleDrive()
		end
	end)
end

function VehicleUI.build(gui: ScreenGui): Frame
	buildHopper(gui)
	return buildSalon(gui)
end

return VehicleUI
