-- Рамка ширины лопаты: голубой прямоугольник на снегу перед игроком.
-- Показывает, где лопата снимает снег. Краснеет, когда сумка полна.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local player = Players.LocalPlayer
local Plow = {}

local CYAN = Color3.fromRGB(34, 230, 255)
local RED = Color3.fromRGB(255, 64, 64)

function Plow.start()
	local folder = Instance.new("Folder")
	folder.Name = "PlowFrame"
	folder.Parent = workspace

	local function piece(name: string, transparency: number): BasePart
		return Util.part({
			Name = name,
			Material = Enum.Material.Neon,
			Color = CYAN,
			Transparency = transparency,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Size = Vector3.new(1, 0.06, 1),
			Parent = folder,
		})
	end
	local edges = { piece("Back", 0), piece("Front", 0), piece("Left", 0), piece("Right", 0) }
	local fill = piece("Fill", 0.8)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include

	local function shovelInHands(): boolean
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		return tool ~= nil and tool:GetAttribute("Shovel") ~= nil
	end

	RunService.RenderStepped:Connect(function()
		local root = Util.getRoot(player)
		if not root or not shovelInHands() or workspace:GetAttribute("Victory") then
			folder.Parent = nil
			return
		end
		folder.Parent = workspace

		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if look.Magnitude < 0.01 then
			return
		end
		look = look.Unit
		local right = Vector3.new(-look.Z, 0, look.X)
		local w = Config.plowWidth(player)
		local hw, L, t = w / 2, Config.PLOW_LENGTH, 0.2
		local center = root.Position * Vector3.new(1, 0, 1) + look * Config.PLOW_FORWARD

		-- высота: самый высокий снег (или пол) под рамкой
		local map = workspace:FindFirstChild("Map")
		local snow = map and map:FindFirstChild("Snow")
		local y = Config.FLOOR
		if snow then
			params.FilterDescendantsInstances = { snow }
			for _, u in ipairs({ -hw, 0, hw }) do
				for _, v in ipairs({ -L / 2, L / 2 }) do
					local p = center + right * u + look * v
					local hit = workspace:Raycast(Vector3.new(p.X, 10, p.Z), Vector3.new(0, -20, 0), params)
					if hit and hit.Position.Y > y then
						y = hit.Position.Y
					end
				end
			end
		end

		local full = (player:GetAttribute("Snowballs") or 0) >= Config.bagCapacity(player) - 0.01
		local pulse = 0.25 + 0.25 * math.sin(os.clock() * 6)
		local color = full and RED or CYAN
		local base = CFrame.lookAt(Vector3.new(center.X, y + 0.06, center.Z), Vector3.new(center.X, y + 0.06, center.Z) + look)

		edges[1].Size = Vector3.new(w + t, 0.06, t)
		edges[1].CFrame = base * CFrame.new(0, 0, L / 2)
		edges[2].Size = Vector3.new(w + t, 0.06, t)
		edges[2].CFrame = base * CFrame.new(0, 0, -L / 2)
		edges[3].Size = Vector3.new(t, 0.06, L)
		edges[3].CFrame = base * CFrame.new(-hw, 0, 0)
		edges[4].Size = Vector3.new(t, 0.06, L)
		edges[4].CFrame = base * CFrame.new(hw, 0, 0)
		for _, e in ipairs(edges) do
			e.Color = color
			e.Transparency = pulse * 0.6
		end
		fill.Size = Vector3.new(w, 0.03, L)
		fill.CFrame = base
		fill.Color = color
		fill.Transparency = 0.75 + pulse * 0.3
	end)
end

return Plow
