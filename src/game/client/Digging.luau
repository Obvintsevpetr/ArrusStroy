-- Копание: держи кнопку мыши (или палец на экране) с лопатой в руках.
-- Клетка под курсором подсвечивается; если курсор не на снегу — копаем перед собой.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)

local digEvent = Remotes.event("Dig")
local player = Players.LocalPlayer
local mouse = player:GetMouse()

local Digging = {}

function Digging.start()
	local selection = Instance.new("SelectionBox")
	selection.Name = "SnowHover"
	selection.LineThickness = 0.06
	selection.Color3 = Color3.fromRGB(120, 210, 255)
	selection.SurfaceColor3 = Color3.fromRGB(120, 210, 255)
	selection.SurfaceTransparency = 0.8
	selection.Parent = player:WaitForChild("PlayerGui")

	local hooked: { [Tool]: boolean } = {}
	local holding = false
	local loopRunning = false

	local function hoveredSnow(): BasePart?
		local target = mouse.Target
		if target and target:GetAttribute("IsSnow") then
			local root = Util.getRoot(player)
			if root and (target.Position - root.Position).Magnitude <= Config.DIG_RANGE then
				return target
			end
		end
		return nil
	end

	local function equippedShovel(): Tool?
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if tool and tool:GetAttribute("Shovel") then
			return tool
		end
		return nil
	end

	local function hook(tool: Tool)
		if hooked[tool] then
			return
		end
		hooked[tool] = true
		tool.Activated:Connect(function()
			holding = true
			if loopRunning then
				return
			end
			loopRunning = true
			task.spawn(function()
				-- пока кнопка зажата — копаем без остановки
				while holding and tool.Parent == player.Character do
					digEvent:FireServer(hoveredSnow())
					task.wait(Config.DIG_COOLDOWN + 0.02)
				end
				loopRunning = false
			end)
		end)
		tool.Deactivated:Connect(function()
			holding = false
		end)
		tool.Unequipped:Connect(function()
			holding = false
		end)
		tool.Destroying:Connect(function()
			hooked[tool] = nil
		end)
	end

	RunService.RenderStepped:Connect(function()
		local tool = equippedShovel()
		if tool then
			hook(tool)
			selection.Adornee = hoveredSnow()
		else
			selection.Adornee = nil
		end
	end)
end

return Digging
