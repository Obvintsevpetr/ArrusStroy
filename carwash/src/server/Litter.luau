-- Лужи после мойки и мусор на территории. Грязь снижает рейтинг — убирай (или найми уборщика).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Parts = require(Shared.Parts)
local Lang = require(Shared.Lang)
local Plots = require(script.Parent.Plots)
local Data = require(script.Parent.Data)

local Litter = {}

Litter.onCleaned = nil :: ((Player, any) -> ())?
local FLOOR = Plots.FLOOR
local MAX = 10

local function addPrompt(part: BasePart, plot: any, text: string)
	local p = Instance.new("ProximityPrompt")
	p.Name = "Clean"
	p.ActionText = Lang.t(text, plot.owner)
	p.ObjectText = ""
	p.HoldDuration = 0.5
	p.MaxActivationDistance = 8
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.Parent = part
	p.Triggered:Connect(function(player)
		if not Plots.canWork(plot, player) or not part.Parent then
			return
		end
		Litter.clean(part, player)
	end)
end

function Litter.clean(part: Instance, player: Player?)
	local plot = Plots.at((part :: BasePart).Position)
	if part:IsA("BasePart") then
		-- пузырьки уборки
		local att = Instance.new("Attachment")
		att.Parent = workspace.Terrain
		att.WorldPosition = part.Position
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255))
		e.Size = NumberSequence.new(0.5, 0)
		e.Speed = NumberRange.new(3, 6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Lifetime = NumberRange.new(0.4, 0.7)
		e.Rate = 0
		e.Parent = att
		e:Emit(20)
		game:GetService("Debris"):AddItem(att, 1.5)
	end
	part:Destroy()
	if player then
		Data.addXP(player, 1)
		if Litter.onCleaned then
			Litter.onCleaned(player, plot)
		end
	end
end

-- Лужа в боксе после мойки
function Litter.puddle(plot: any, bay: number)
	if #plot.litter:GetChildren() >= MAX then
		return
	end
	local x = Config.bayX(bay) + math.random(-25, 25) / 10
	local z = Config.BAY_STOP_Z + math.random(-60, 60) / 10
	local d = math.random(36, 56) / 10
	local p = Parts.P(plot.litter, Vector3.new(0.06, d, d * 0.8), Plots.cfAt(plot, x, z, 0, FLOOR + 0.04) * CFrame.Angles(0, math.random() * 3, math.rad(90)), Color3.fromRGB(120, 180, 230), Enum.Material.Glass, {
		Name = "Puddle",
		Shape = Enum.PartType.Cylinder,
		Transparency = 0.35,
		Reflectance = 0.3,
		CanCollide = false,
	})
	addPrompt(p, plot, "Убрать лужу")
end

-- Мусор в случайном месте на площадке
local TRASH = {
	{ "Банка", Vector3.new(0.5, 0.9, 0.5), Color3.fromRGB(220, 60, 60), Enum.Material.Metal },
	{ "Бумажка", Vector3.new(0.9, 0.15, 0.8), Color3.fromRGB(240, 240, 235), Enum.Material.SmoothPlastic },
	{ "Стаканчик", Vector3.new(0.6, 0.8, 0.6), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic },
	{ "Пакет", Vector3.new(1.2, 0.5, 1), Color3.fromRGB(120, 200, 120), Enum.Material.Plastic },
}

function Litter.trash(plot: any)
	if #plot.litter:GetChildren() >= MAX then
		return
	end
	for _ = 1, 8 do
		local x = math.random(-50, math.floor(Config.rightX(plot.bayCount)) - 2)
		local z = math.random(3, 44)
		local ok = Plots.canPlace(plot, "plant", x, z, 0, nil)
		if ok then
			local t = TRASH[math.random(1, #TRASH)]
			local p = Parts.P(plot.litter, t[2], Plots.cfAt(plot, x, z, 0, FLOOR + t[2].Y / 2) * CFrame.Angles(0, math.random() * 6, t[1] == "Банка" and math.rad(90) or 0), t[3], t[4], {
				Name = "Trash",
				CanCollide = false,
			})
			addPrompt(p, plot, "Убрать мусор")
			return
		end
	end
end

function Litter.start()
	task.spawn(function()
		while true do
			task.wait(8)
			for _, plot in ipairs(Plots.list) do
				if plot.owner then
					local bins = 0
					for _, it in ipairs(plot.items:GetChildren()) do
						local c = Config.Items[it:GetAttribute("Id")]
						if c and c.Litter then
							bins += 1
						end
					end
					local chance = 0.22 / (1 + bins * 0.6)
					local d = Data.get(plot.owner)
					if d and d.stats.cars > 0 and math.random() < chance then
						Litter.trash(plot)
					end
				end
			end
		end
	end)
end

return Litter
