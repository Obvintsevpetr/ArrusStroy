-- Золотые снежинки-пасхалки: крутятся и покачиваются, найденные игроком — исчезают (только у него).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Music = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Music"))

local player = Players.LocalPlayer
local EggView = {}

function EggView.start()
	local map = workspace:WaitForChild("Map")
	local folder = map:WaitForChild("Eggs", 30)
	if not folder then
		return
	end

	type Flake = { model: Model, base: { [BasePart]: CFrame }, center: Vector3, id: number }
	local flakes: { Flake } = {}
	local function add(m: Instance)
		if not m:IsA("Model") or m.Name ~= "EggFlake" then
			return
		end
		local core = m:WaitForChild("Core", 10) :: BasePart?
		if not core then
			return
		end
		local base = {}
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				base[d] = d.CFrame
			end
		end
		table.insert(flakes, { model = m, base = base, center = core.Position, id = m:GetAttribute("EggId") or 0 })
	end
	for _, m in ipairs(folder:GetChildren()) do
		task.spawn(add, m)
	end
	folder.ChildAdded:Connect(add)

	local function isFound(id: number): boolean
		local mask = player:GetAttribute("Eggs")
		return type(mask) == "string" and string.sub(mask, id, id) == "1"
	end

	local function refresh()
		for _, f in ipairs(flakes) do
			local hide = isFound(f.id)
			for part in pairs(f.base) do
				part.LocalTransparencyModifier = hide and 1 or 0
				for _, c in ipairs(part:GetChildren()) do
					if c:IsA("Light") or c:IsA("Sparkles") then
						c.Enabled = not hide
					end
				end
			end
		end
	end
	local lastCount = -1
	player:GetAttributeChangedSignal("Eggs"):Connect(function()
		local mask = player:GetAttribute("Eggs") or ""
		local _, count = string.gsub(mask, "1", "")
		if lastCount >= 0 and count > lastCount then
			Music.chime(true)
		end
		lastCount = count
		refresh()
	end)
	task.delay(1, refresh)

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local spin = CFrame.Angles(0, t * 1.5, 0)
		local bob = Vector3.new(0, math.sin(t * 2) * 0.6, 0)
		for _, f in ipairs(flakes) do
			if not isFound(f.id) then
				local pivot = CFrame.new(f.center + bob) * spin
				for part, cf in pairs(f.base) do
					part.CFrame = pivot * (CFrame.new(f.center):ToObjectSpace(cf))
				end
			end
		end
	end)
end

return EggView
