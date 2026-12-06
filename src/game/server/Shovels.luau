-- Выдаёт игроку лопату (инструмент) текущего уровня.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Lang = require(Shared.Lang)

local Shovels = {}

local GRIP = CFrame.new(0, 0, -1.3) * CFrame.Angles(math.rad(-20), 0, 0)
local SWING = CFrame.new(0, 0, -1.3) * CFrame.Angles(math.rad(-75), 0, 0)

local function makeTool(tier, player: Player): Tool
	local tool = Instance.new("Tool")
	-- инструмент виден только своему игроку — называем на его языке
	tool.Name = Lang.t(tier.Name, player)
	tool.ToolTip = Lang.t(("Чистит полосу %.1f м"):format(tier.Width / 2), player)
	tool.CanBeDropped = false
	tool.Grip = GRIP
	tool:SetAttribute("Shovel", tier.Id)

	local scale = math.min(tier.Width, 6.6) / 2.4
	local handle = Util.part({
		Name = "Handle",
		Anchored = false,
		CanCollide = false,
		Massless = true,
		Size = Vector3.new(0.3, 0.3, 4.2),
		Color = Color3.fromRGB(120, 80, 50),
		Material = Enum.Material.Wood,
	})
	handle.Parent = tool

	local blade = Util.part({
		Name = "Blade",
		Anchored = false,
		CanCollide = false,
		Massless = true,
		Size = Vector3.new(1.6 * scale, 0.15, 1.5 + scale * 0.2),
		Color = tier.Color,
		Material = tier.Material,
	})
	blade.Parent = tool
	local weld = Instance.new("Weld")
	weld.Part0 = handle
	weld.Part1 = blade
	weld.C0 = CFrame.new(0, -0.1, 2.1 + 0.75 + scale * 0.1) * CFrame.Angles(math.rad(-15), 0, 0)
	weld.Parent = handle

	if tier.Id >= 5 then
		local sparkle = Instance.new("Sparkles")
		sparkle.SparkleColor = tier.Color
		sparkle.Parent = blade
	end
	return tool
end

function Shovels.give(player: Player, equip: boolean?)
	local tier = Config.Shovels[player:GetAttribute("Shovel") or 1]
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	if not backpack then
		return
	end

	local wasEquipped = false
	for _, container in ipairs({ backpack, character }) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") and child:GetAttribute("Shovel") then
					if container == character then
						wasEquipped = true
					end
					child:Destroy()
				end
			end
		end
	end

	local tool = makeTool(tier, player)
	tool.Parent = backpack
	if (wasEquipped or equip) and character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:EquipTool(tool)
		end
	end
end

-- Анимация взмаха: наклоняем лопату и возвращаем обратно.
function Shovels.swing(player: Player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("Shovel") then
		tool.Grip = SWING
		task.delay(0.12, function()
			if tool.Parent then
				tool.Grip = GRIP
			end
		end)
	end
end

return Shovels
