-- Курорт — только от первого лица. Когда открыто окно (магазин, улучшения, победа),
-- курсор освобождается, чтобы нажимать кнопки. В кадре — рука с лопатой, как в превью.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local player = Players.LocalPlayer
local FirstPerson = {}

local freeReasons: { [string]: boolean } = {}
local cinematic = false
local modal: TextButton
local crosshair: Frame

-- едет на машине или летит на санях — тогда вид от третьего лица
local function driving(): boolean
	return cinematic or (player:GetAttribute("Driving") or 0) > 0 or player:GetAttribute("Flying") ~= nil
end

local function update()
	local free = next(freeReasons) ~= nil
	-- кнопка с Modal = true отпускает мышь в режиме первого лица
	modal.Modal = free
	crosshair.Visible = not free and not driving()
	if free then
		UserInputService.MouseIconEnabled = true
	end
end

-- Освободить (on = true) или снова захватить курсор по причине reason.
function FirstPerson.setFree(reason: string, on: boolean)
	freeReasons[reason] = on or nil
	update()
end

-- Пока окно видно — курсор свободен.
function FirstPerson.watch(window: GuiObject, reason: string)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		FirstPerson.setFree(reason, window.Visible)
	end)
	FirstPerson.setFree(reason, window.Visible)
end

local function makeViewModel()
	local cam = workspace.CurrentCamera
	local model = Instance.new("Model")
	model.Name = "ViewModel"
	local function piece(name: string, size: Vector3, color: Color3, material: Enum.Material?): BasePart
		return Util.part({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = model,
		})
	end
	local skin = Color3.fromRGB(234, 184, 146)
	local arm = piece("Arm", Vector3.new(0.9, 0.9, 2.6), skin)
	local sleeve = piece("Sleeve", Vector3.new(1, 1, 1.2), Color3.fromRGB(200, 40, 45), Enum.Material.Fabric)
	local handle = piece("Handle", Vector3.new(0.25, 0.25, 4.2), Color3.fromRGB(120, 80, 50), Enum.Material.Wood)
	local blade = piece("Blade", Vector3.new(1.6, 0.12, 1.4), Color3.fromRGB(160, 110, 65), Enum.Material.Wood)
	model.Parent = cam

	local function refreshShovel()
		local tier = Config.Shovels[player:GetAttribute("Shovel") or 1] or Config.Shovels[1]
		blade.Color = tier.Color
		blade.Material = tier.Material
		blade.Size = Vector3.new(0.6 + math.min(tier.Width, 7) * 0.32, 0.12, 1.3)
	end
	player:GetAttributeChangedSignal("Shovel"):Connect(refreshShovel)
	refreshShovel()

	-- цвет кожи как у аватара
	local function refreshSkin()
		local character = player.Character
		local colors = character and character:FindFirstChildOfClass("BodyColors")
		if colors then
			arm.Color = colors.RightArmColor3
		end
	end
	player.CharacterAdded:Connect(function()
		task.wait(1)
		refreshSkin()
	end)
	refreshSkin()

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		local holding = tool ~= nil and tool:GetAttribute("Shovel") ~= nil
		model.Parent = holding and not cinematic and workspace.CurrentCamera or nil
		if tool then
			-- настоящую лопату в руке персонажа прячем (видим только руку в кадре)
			for _, d in ipairs(tool:GetDescendants()) do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
				end
			end
		end
		if not holding then
			return
		end
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1
		t += dt * (moving and 9 or 2)
		local bob = moving and 0.08 or 0.02
		local c = workspace.CurrentCamera.CFrame
		local base = c * CFrame.new(1.3 + math.cos(t * 0.5) * bob, -1.45 + math.abs(math.sin(t * 0.5)) * bob, -1.3)
		local armCF = base * CFrame.Angles(math.rad(-12), math.rad(10), 0)
		arm.CFrame = armCF
		sleeve.CFrame = armCF * CFrame.new(0, 0, 1.4)
		local push = moving and math.sin(t) * 2 or 0
		local handleCF = armCF * CFrame.new(-0.2, 0.15, -2.6) * CFrame.Angles(math.rad(-28 + push), math.rad(-6), 0)
		handle.CFrame = handleCF
		blade.CFrame = handleCF * CFrame.new(0, -0.15, -2.6) * CFrame.Angles(math.rad(-20), 0, 0)
	end)
end

-- На машине — вид от третьего лица (камера сзади), пешком — от первого.
local function applyCamera()
	if driving() then
		local flying = player:GetAttribute("Flying") ~= nil
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMaxZoomDistance = flying and 90 or 60
		player.CameraMinZoomDistance = flying and 26 or 22
	else
		player.CameraMinZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	end
	if modal then
		update()
	end
end

-- Кат-сцена: камеру ведёт сюжет, вид от третьего лица, рука с лопатой спрятана.
function FirstPerson.setCinematic(on: boolean)
	cinematic = on
	applyCamera()
end

function FirstPerson.start()
	applyCamera()
	player:GetAttributeChangedSignal("Driving"):Connect(applyCamera)
	player:GetAttributeChangedSignal("Flying"):Connect(applyCamera)

	local gui = Util.new("ScreenGui", {
		Name = "FirstPersonUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = -1,
		Parent = player:WaitForChild("PlayerGui"),
	})
	modal = Util.new("TextButton", {
		Name = "CursorUnlock",
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Text = "",
		Modal = false,
		Parent = gui,
	})
	crosshair = Util.new("Frame", {
		Name = "Crosshair",
		Size = UDim2.fromOffset(6, 6),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.2,
		Parent = gui,
	})
	Util.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = crosshair })
	Util.new("UIStroke", { Color = Color3.fromRGB(20, 30, 60), Thickness = 1, Parent = crosshair })
	update()
	makeViewModel()
end

return FirstPerson
