-- Маленькие помощники, которые используют и сервер, и клиент.
local Players = game:GetService("Players")

local Util = {}

-- Создать объект с набором свойств: Util.new("Frame", { Size = ..., Parent = ... })
function Util.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst: any = Instance.new(className)
	local parent = nil
	if props then
		for key, value in pairs(props) do
			if key == "Parent" then
				parent = value
			else
				inst[key] = value
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

-- Закреплённая (Anchored) деталь с гладкими поверхностями.
function Util.part(props: { [string]: any }?): any
	local p: any = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local parent = nil
	if props then
		for key, value in pairs(props) do
			if key == "Parent" then
				parent = value
			else
				p[key] = value
			end
		end
	end
	if parent then
		p.Parent = parent
	end
	return p
end

-- 12345 -> "12 345"
function Util.format(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	formatted = formatted:gsub("^%s+", "")
	return formatted
end

function Util.round(x: number, digits: number?): number
	local m = 10 ^ (digits or 2)
	return math.floor(x * m + 0.5) / m
end

function Util.getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Игроки, которые стоят внутри круга (по горизонтали) и не выше maxHeight над центром.
function Util.playersInCircle(center: Vector3, radius: number, maxHeight: number): { Player }
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = Util.getRoot(player)
		if root then
			local offset = root.Position - center
			local flat = Vector2.new(offset.X, offset.Z).Magnitude
			if flat <= radius and offset.Y > -2 and offset.Y <= maxHeight then
				table.insert(result, player)
			end
		end
	end
	return result
end

return Util
