-- Ночной свет города: окна домов, неон вывесок, фонари и фары машин.
-- Сервер только меняет workspace.Night, а красоту плавно делает каждый клиент у себя.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local NightLights = {}

local M = Enum.Material
local WINDOW_ON = Color3.fromRGB(214, 158, 84)
local items: { [Instance]: () -> () } = {}

local function isNight(): boolean
	return workspace:GetAttribute("Night") == true
end

-- неон ↔ обычный пластик
local function neon(part: BasePart, onColor: Color3?)
	local dayColor, dayMat = part.Color, part.Material
	if onColor == nil then
		dayMat = M.SmoothPlastic
	end
	return function()
		if isNight() then
			part.Material = M.Neon
			part.Color = onColor or dayColor
		else
			part.Material = dayMat
			part.Color = dayColor
		end
	end
end

local function headlight(part: BasePart)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range = 28
	light.Angle = 60
	light.Brightness = 1.6
	light.Color = Color3.fromRGB(255, 246, 220)
	light.Shadows = false
	light.Enabled = false
	light.Parent = part
	return function()
		light.Enabled = isNight()
	end
end

local function add(d: Instance)
	if items[d] then
		return
	end
	local apply: (() -> ())? = nil
	if d:IsA("BasePart") then
		if d.Name == "NightWindow" then
			apply = neon(d, WINDOW_ON)
		elseif d.Name == "NightGlow" or d.Name == "Bulb" then
			apply = neon(d, nil)
		elseif d.Name == "Headlight" and d:FindFirstAncestor("Cars") then
			apply = headlight(d)
		end
	elseif d:IsA("Light") and d.Name == "NightLight" then
		apply = function()
			d.Enabled = isNight()
		end
	end
	if apply then
		items[d] = apply
		apply()
	end
end

local function watch(root: Instance)
	root.DescendantAdded:Connect(add)
	root.DescendantRemoving:Connect(function(d)
		items[d] = nil
	end)
	for _, d in ipairs(root:GetDescendants()) do
		add(d)
	end
end

local function sky(instant: boolean)
	local night = isNight()
	TweenService:Create(Lighting, TweenInfo.new(instant and 0 or 8, Enum.EasingStyle.Sine), {
		Brightness = night and 1.5 or 2.2,
		OutdoorAmbient = night and Color3.fromRGB(92, 102, 145) or Color3.fromRGB(150, 150, 160),
	}):Play()
end

function NightLights.start()
	sky(true)
	task.spawn(function()
		watch(workspace:WaitForChild("City"))
	end)
	task.spawn(function()
		watch(workspace:WaitForChild("Plots"))
	end)
	workspace:GetAttributeChangedSignal("Night"):Connect(function()
		sky(false)
		-- огни загораются не разом, а вразнобой, как в настоящем городе
		for _, apply in pairs(items) do
			task.delay(math.random() * 6, apply)
		end
	end)
end

return NightLights
