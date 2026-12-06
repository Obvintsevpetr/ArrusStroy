-- Единый шрифт игры: жирный округлый Nunito (похож на Gagalin и умеет русские буквы,
-- поэтому кириллица не «прыгает» и не вылезает за рамки).
-- Ставится автоматически всем надписям в интерфейсе и на вывесках карты.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fonts = {}

local FAMILY = "rbxasset://fonts/families/Nunito.json"
Fonts.HEAVY = Font.new(FAMILY, Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
Fonts.BODY = Font.new(FAMILY, Enum.FontWeight.Bold, Enum.FontStyle.Normal)

-- шрифты, которыми в коде набраны описания — им достаётся начертание потоньше
local BODY_FAMILIES = {
	"Gotham", "SourceSans", "Arial", "Roboto", "BuilderSans", "Montserrat",
}

local function pick(current: Font): Font
	local family = current.Family
	for _, name in ipairs(BODY_FAMILIES) do
		if string.find(family, name, 1, true) and current.Weight.Value < Enum.FontWeight.Bold.Value then
			return Fonts.BODY
		end
	end
	return Fonts.HEAVY
end

local done = setmetatable({}, { __mode = "k" })

local function apply(obj: Instance)
	if done[obj] or not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
		return
	end
	done[obj] = true
	local function set()
		local o = obj :: TextLabel
		if o.FontFace.Family ~= FAMILY then
			o.FontFace = pick(o.FontFace)
		end
	end
	set()
	-- свойства иногда задаются уже после добавления в игру
	task.defer(set)
	obj:GetPropertyChangedSignal("FontFace"):Connect(set)
end

local started = false
function Fonts.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	local function cover(root: Instance)
		for _, d in ipairs(root:GetDescendants()) do
			apply(d)
		end
		root.DescendantAdded:Connect(apply)
	end
	cover(Players.LocalPlayer:WaitForChild("PlayerGui"))
	cover(workspace)
end

return Fonts
