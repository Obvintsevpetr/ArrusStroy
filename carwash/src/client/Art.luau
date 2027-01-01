-- Картинки без слов: вращающаяся 3D-модель предмета, значок в кружке, клавиша.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ItemModels = require(Shared.ItemModels)
local UI = require(script.Parent.UI)
local C = UI.C

local Art = {}

Art.ICONS = {
	water = "💦", foam = "🧼", rags = "🧽", wax = "✨",
	bench = "🪑", plant = "🌱", palm = "🌴", bin = "🗑️", lamp = "💡", coffee = "☕", vending = "🥤", neon = "🌟", fountain = "⛲",
	water_box = "💧", shampoo_box = "🧴", wax_box = "🕯️", manager_desk = "📋",
	ac_small = "❄️", ac_big = "🌬️", ac_pro = "🧊",
	washer = "🧽", cashier = "💰", cleaner = "🧹", guard = "🛡️", manager = "📋", bay = "🏗️",
}

-- клавиатура под рукой? тогда рядом со значком рисуем клавишу
function Art.keys(): boolean
	return not UI.mobile
end

local spinning: { [ViewportFrame]: { any } } = {}
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for vf, v in pairs(spinning) do
		if not vf:IsDescendantOf(Players.LocalPlayer) then
			spinning[vf] = nil
		elseif vf.Visible then
			local a = t * 0.9
			local cam, center, r = v[1] :: Camera, v[2] :: Vector3, v[3] :: number
			cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(a) * r, r * 0.42, math.cos(a) * r), center)
		end
	end
end)

-- 3D-модель предмета в рамке; если модели нет (запасы, бокс) — крупный значок
function Art.item(parent: Instance, id: string, size: UDim2, pos: UDim2?): GuiObject
	local it = Config.Items[id]
	if not it or it.Supply then
		local l = UI.text(parent, Art.ICONS[id] or "📦", size, pos, C.white)
		local lim = l:FindFirstChildOfClass("UITextSizeConstraint")
		if lim then
			lim:Destroy()
		end
		return l
	end
	local vf = Instance.new("ViewportFrame")
	vf.BackgroundTransparency = 1
	vf.Size = size
	vf.Position = pos or UDim2.new()
	vf.Ambient = Color3.fromRGB(190, 195, 205)
	vf.LightColor = Color3.fromRGB(255, 250, 240)
	vf.LightDirection = Vector3.new(-1, -1.4, -0.6)
	local m = ItemModels.build(id)
	m.Parent = vf
	local cf, box = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf.Parent = parent
	spinning[vf] = { cam, cf.Position, box.Magnitude * 1.85 }
	return vf
end

-- клавиша клавиатуры
function Art.key(parent: Instance, key: string, size: number, pos: UDim2): Frame
	local f = UI.frame(parent, UDim2.fromOffset(size, size), pos, Color3.fromRGB(190, 205, 220))
	UI.corner(f, math.floor(size * 0.25))
	local top = UI.frame(f, UDim2.new(1, -4, 1, -6), UDim2.fromOffset(2, 1), C.white)
	UI.corner(top, math.floor(size * 0.22))
	UI.text(top, key, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.1), C.ink)
	return f
end

-- подпрыгивающая рука-указатель: показывает, куда нажать
function Art.hand(parent: Instance, pos: UDim2): TextLabel
	local h = UI.text(parent, "👆", UDim2.fromOffset(54, 54), pos, C.white)
	h.ZIndex = 40
	local lim = h:FindFirstChildOfClass("UITextSizeConstraint")
	if lim then
		lim.MaxTextSize = 50
	end
	task.spawn(function()
		while h.Parent do
			h.Position = pos + UDim2.fromOffset(0, math.abs(math.sin(os.clock() * 4)) * 14)
			task.wait()
		end
	end)
	return h
end

return Art
