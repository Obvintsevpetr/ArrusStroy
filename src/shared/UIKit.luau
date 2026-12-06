-- Общие элементы интерфейса: всплывающие сообщения, кнопки, кнопка музыки.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Util = require(script.Parent.Util)
local Music = require(script.Parent.Music)

local UIKit = {}

UIKit.FONT = Enum.Font.FredokaOne
UIKit.DARK = Color3.fromRGB(18, 28, 52)
UIKit.ACCENT = Color3.fromRGB(220, 50, 60)
UIKit.GOLD = Color3.fromRGB(255, 205, 70)
UIKit.ICE = Color3.fromRGB(120, 200, 255)
UIKit.GREEN = Color3.fromRGB(60, 190, 100)

function UIKit.screen(name: string, order: number?): ScreenGui
	local player = Players.LocalPlayer
	return Util.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		DisplayOrder = order or 0,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
end

function UIKit.corner(parent: Instance, radius: number?)
	return Util.new("UICorner", { CornerRadius = UDim.new(0, radius or 12), Parent = parent })
end

function UIKit.stroke(parent: Instance, color: Color3?, thickness: number?)
	return Util.new("UIStroke", {
		Color = color or Color3.fromRGB(255, 255, 255),
		Thickness = thickness or 2,
		Transparency = 0.3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function UIKit.panel(props: { [string]: any }): Frame
	local defaults = {
		BackgroundColor3 = UIKit.DARK,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}
	for k, v in pairs(props) do
		defaults[k] = v
	end
	local frame = Util.new("Frame", defaults)
	UIKit.corner(frame, 14)
	UIKit.stroke(frame, Color3.fromRGB(180, 210, 255), 2)
	return frame
end

function UIKit.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = UIKit.FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	}
	for k, v in pairs(props) do
		defaults[k] = v
	end
	return Util.new("TextLabel", defaults)
end

function UIKit.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local defaults = {
		BackgroundColor3 = UIKit.ACCENT,
		Font = UIKit.FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		AutoButtonColor = true,
		BorderSizePixel = 0,
	}
	for k, v in pairs(props) do
		defaults[k] = v
	end
	local btn = Util.new("TextButton", defaults)
	UIKit.corner(btn, 10)
	Util.new("UIPadding", {
		PaddingTop = UDim.new(0.15, 0),
		PaddingBottom = UDim.new(0.15, 0),
		PaddingLeft = UDim.new(0.06, 0),
		PaddingRight = UDim.new(0.06, 0),
		Parent = btn,
	})
	btn.Activated:Connect(onClick)
	return btn
end

-- ---------------- Масштаб под экран ----------------
-- На телефоне экран маленький: панели уменьшаются пропорционально (ПК 1280×760 и больше — 1).
function UIKit.screenScale(): number
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 760)
	return math.clamp(math.min(vp.X / 1280, vp.Y / 760), 0.5, 1)
end

-- Добавить объекту UIScale, который следит за размером экрана. mult — дополнительный множитель.
function UIKit.autoScale(obj: GuiObject, mult: number?): UIScale
	local scale = Util.new("UIScale", { Parent = obj }) :: UIScale
	local function fit()
		scale.Scale = UIKit.screenScale() * (mult or 1)
	end
	fit()
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	return scale
end

-- ---------------- Всплывающие сообщения ----------------
local toastHolder: Frame? = nil

local function getHolder(): Frame
	if toastHolder then
		return toastHolder
	end
	local gui = UIKit.screen("Toasts", 50)
	local holder = Util.new("Frame", {
		Size = UDim2.new(0, 520, 0, 300),
		Position = UDim2.new(0.5, 0, 0, 110),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	Util.new("UIListLayout", {
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	UIKit.autoScale(holder)
	toastHolder = holder
	return holder
end

local toastCount = 0
function UIKit.toast(text: string, color: Color3?, duration: number?)
	local holder = getHolder()
	toastCount += 1
	local frame = UIKit.panel({
		Size = UDim2.new(0, 480, 0, 44),
		BackgroundColor3 = color or UIKit.DARK,
		LayoutOrder = toastCount,
		Parent = holder,
	})
	local label = UIKit.label({
		Size = UDim2.new(1, -20, 1, -12),
		Position = UDim2.fromOffset(10, 6),
		Text = text,
		Parent = frame,
	})
	task.delay(duration or 3.5, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(frame, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, info, { TextTransparency = 1 }):Play()
		task.wait(0.45)
		frame:Destroy()
	end)
end

-- Кнопка вкл/выкл музыки в правом верхнем углу.
function UIKit.musicButton(parent: Instance)
	local btn: TextButton
	btn = UIKit.button({
		Name = "MusicToggle",
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.new(1, -66, 0, 12),
		BackgroundColor3 = UIKit.DARK,
		Text = "🔊",
		Parent = parent,
	}, function()
		Music.setMuted(not Music.isMuted())
		btn.Text = Music.isMuted() and "🔇" or "🔊"
	end)
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = UDim2.new(1, -12, 0, 12)
	UIKit.autoScale(btn)
	return btn
end

return UIKit
