-- Перенос коробок: коробка в руках у персонажа, внизу одна кнопка «Положить».
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)
local C = UI.C

local Carry = {}

local player = Players.LocalPlayer
local carryEvent = Remotes.event("Carry")

local dropBtn = UI.button(UI.gui, "📦 Положить [G]", UDim2.fromOffset(240, 56), UDim2.new(0.5, 70, 1, -104), C.gold, C.orange, function()
	carryEvent:FireServer("drop")
end)
dropBtn.Parent.Visible = false

local function updButton()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	dropBtn.Text = touch and "📦 Положить" or "📦 Положить [G]"
	dropBtn.Parent.Visible = player:GetAttribute("Carrying") ~= nil
end

-- ---------------- руки держат коробку ----------------
-- Поза ставится поверх анимации ходьбы каждый кадр: плечи вперёд, локти и кисти прямые.
local FORWARD = CFrame.Angles(math.rad(82), 0, 0)
local IDLE = CFrame.new()
local JOINTS: { [string]: CFrame } = {
	RightShoulder = FORWARD,
	LeftShoulder = FORWARD,
	RightElbow = IDLE,
	LeftElbow = IDLE,
	RightWrist = IDLE,
	LeftWrist = IDLE,
	-- персонажи R6: оси плеч повёрнуты
	["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(86)),
	["Left Shoulder"] = CFrame.Angles(0, 0, math.rad(-86)),
}
type Rig = { character: Model, joints: { { any } } }
local rigs: { [Player]: Rig } = {}

local function rigOf(p: Player): Rig?
	local ch = p.Character
	if not ch then
		return nil
	end
	local r = rigs[p]
	if r and r.character == ch and #r.joints > 0 then
		return r
	end
	local joints = {}
	for _, d in ipairs(ch:GetDescendants()) do
		if JOINTS[d.Name] and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then
			table.insert(joints, { d, JOINTS[d.Name] })
		end
	end
	local new: Rig = { character = ch, joints = joints }
	rigs[p] = new
	return new
end

function Carry.start()
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.G and player:GetAttribute("Carrying") then
			carryEvent:FireServer("drop")
		end
	end)
	player:GetAttributeChangedSignal("Carrying"):Connect(updButton)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updButton)
	updButton()
	Players.PlayerRemoving:Connect(function(p)
		rigs[p] = nil
	end)
	-- PreSimulation идёт сразу после анимаций, поэтому поза не мигает
	RunService.PreSimulation:Connect(function()
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("Carrying") then
				local rig = rigOf(p)
				if rig then
					for _, j in ipairs(rig.joints) do
						j[1].Transform = j[2]
					end
				end
			else
				rigs[p] = nil
			end
		end
	end)
end

return Carry
