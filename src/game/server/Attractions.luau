-- Развлечения возле базы: после прохождения финальной миссии хозяин ячейки ставит и убирает
-- карусели, горки, батуты и т. п. Они сохраняются в его ячейке (поле attr).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Lang = require(Shared.Lang)
local Remotes = require(Shared.Remotes)
local AttractionModels = require(Shared.AttractionModels)

local Attractions = {}

local folder: Folder
type Item = { k: string, x: number, z: number, r: number }
local items: { [Model]: Item } = {}
local loaded = false

local valid: { [string]: boolean } = {}
for _, a in ipairs(Config.Attractions) do
	valid[a.Key] = true
end

local function count(): number
	local n = 0
	for _ in pairs(items) do
		n += 1
	end
	return n
end

local function isOwner(player: Player): boolean
	return workspace:GetAttribute("OwnerId") == player.UserId
end

local function spawnItem(it: Item): Model?
	local m = AttractionModels.build(it.k)
	if not m then
		return nil
	end
	m:PivotTo(CFrame.new(it.x, 0, it.z) * CFrame.Angles(0, math.rad(it.r), 0))
	local base = m.PrimaryPart :: BasePart
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "RemoveAttraction"
	pr.ActionText = "Убрать"
	pr.ObjectText = "Развлечение"
	pr.HoldDuration = 1.2
	pr.MaxActivationDistance = 20
	pr.RequiresLineOfSight = false
	pr.Parent = base
	pr.Triggered:Connect(function(player)
		if not isOwner(player) then
			return
		end
		items[m] = nil
		m:Destroy()
		workspace:SetAttribute("AttrCount", count())
	end)
	m.Parent = folder
	items[m] = it
	workspace:SetAttribute("AttrCount", count())
	return m
end

local function onRequest(player: Player, action: any, key: any, x: any, z: any, rot: any): (boolean, string)
	if action ~= "place" then
		return false, ""
	end
	if not workspace:GetAttribute("StoryDone") then
		return false, Lang.t("🔒 Развлечения откроются после прохождения финальной миссии", player)
	end
	if not isOwner(player) then
		return false, Lang.t("Ставить развлечения может только хозяин курорта", player)
	end
	if type(key) ~= "string" or not valid[key] or type(x) ~= "number" or type(z) ~= "number" or type(rot) ~= "number" then
		return false, ""
	end
	if x ~= x or z ~= z or Vector3.new(x, 0, z).Magnitude > Config.ATTR_R then
		return false, Lang.t("Слишком далеко от базы", player)
	end
	if count() >= Config.ATTR_MAX then
		return false, Lang.t(("Больше %d развлечений не поместится"):format(Config.ATTR_MAX), player)
	end
	spawnItem({ k = key, x = math.floor(x * 2 + 0.5) / 2, z = math.floor(z * 2 + 0.5) / 2, r = math.floor(rot) % 360 })
	return true, Lang.t("🎉 Поставлено!", player)
end

-- из ячейки хозяина
function Attractions.load(list: any)
	if loaded or type(list) ~= "table" then
		return
	end
	loaded = true
	for _, it in ipairs(list) do
		if type(it) == "table" and valid[it.k] and type(it.x) == "number" and type(it.z) == "number" then
			spawnItem({ k = it.k, x = it.x, z = it.z, r = tonumber(it.r) or 0 })
		end
	end
end

function Attractions.save(): { Item }
	local out = {}
	for _, it in pairs(items) do
		table.insert(out, it)
	end
	return out
end

function Attractions.start(mapFolder: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Attractions"
	folder.Parent = mapFolder
	Remotes.func("Attraction").OnServerInvoke = onRequest
	workspace:SetAttribute("AttrCount", 0)
end

return Attractions
