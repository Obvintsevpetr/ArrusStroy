-- Перенос коробок: пока несёшь — внизу кнопка «Поставить», а на земле видно, куда встанет предмет.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)
local C = UI.C

local Carry = {}

local player = Players.LocalPlayer
local carryEvent = Remotes.event("Carry")

local dropBtn = UI.button(UI.gui, "📦 Поставить [G]", UDim2.fromOffset(240, 56), UDim2.new(0.5, 70, 1, -104), C.gold, C.orange, function()
	carryEvent:FireServer("drop")
end)
dropBtn.Parent.Visible = false

-- рамка на земле: где встанет предмет
local ghost = Instance.new("Part")
ghost.Anchored = true
ghost.CanCollide = false
ghost.CanQuery = false
ghost.Material = Enum.Material.Neon
ghost.Transparency = 0.6
ghost.Color = C.aqua
ghost.Size = Vector3.new(3, 0.15, 3)
local sel = Instance.new("SelectionBox")
sel.Adornee = ghost
sel.Color3 = C.white
sel.LineThickness = 0.06
sel.Parent = ghost

local function plotAt(pos: Vector3): (Instance?, CFrame?)
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return nil, nil
	end
	for _, plot in ipairs(plots:GetChildren()) do
		local i = plot:GetAttribute("Index")
		if i then
			local cf = Config.plotCF(i)
			local l = cf:PointToObjectSpace(pos)
			if math.abs(l.X) < Config.PLOT_W / 2 and l.Z > -2 and l.Z < Config.PLOT_D then
				return plot, cf
			end
		end
	end
	return nil, nil
end

function Carry.start()
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.G and player:GetAttribute("Carrying") then
			carryEvent:FireServer("drop")
		end
	end)
	RunService.RenderStepped:Connect(function()
		local id = player:GetAttribute("Carrying")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		dropBtn.Parent.Visible = id ~= nil
		if not id or not root then
			ghost.Parent = nil
			return
		end
		local look = root.CFrame.LookVector
		local pos = root.Position + Vector3.new(look.X, 0, look.Z).Unit * 3.6
		local plot, cf = plotAt(pos)
		if not plot or not cf then
			ghost.Parent = nil
			return
		end
		local l = cf:PointToObjectSpace(pos)
		local x = math.floor(l.X * 2 + 0.5) / 2
		local z = math.floor(l.Z * 2 + 0.5) / 2
		local ll = cf:VectorToObjectSpace(look)
		local yaw = math.atan2(-ll.X, -ll.Z) + math.pi
		local rot = math.floor(yaw / (math.pi / 2) + 0.5) % 4
		local it = Config.Items[id]
		local size = it and it.Size or Vector2.new(2.6, 2.6)
		local sx, sz = size.X, size.Y
		if rot % 2 == 1 then
			sx, sz = sz, sx
		end
		ghost.Size = Vector3.new(sx, 0.15, sz)
		ghost.CFrame = cf * CFrame.new(x, 0.6, z)
		-- в бокс или нет: оборудованию нужен бокс
		local inBay = false
		for k = 1, Config.BAYS do
			if math.abs(x - Config.bayX(k)) < Config.BAY_W / 2 and z > Config.BAY_Z0 and z < Config.BAY_Z1 and math.abs(x - Config.bayX(k)) > Config.CAR_HALF_W then
				inBay = true
			end
		end
		local ok = it == nil or it.Supply ~= nil or not it.Bay or inBay
		ghost.Color = ok and C.aqua or C.red
		ghost.Parent = workspace
	end)
end

return Carry
