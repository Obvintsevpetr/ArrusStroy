-- Машины для уборки снега: покупка в салоне у гаража, посадка/выход, модель на игроке.
-- Атрибуты игрока: Vehicles ("01001" — какие куплены), VehSel (выбранная), Driving (на какой едет, 0 — пешком),
-- VSnow (снег в бункере машины).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Lang = require(Shared.Lang)
local Remotes = require(Shared.Remotes)
local VehicleModels = require(Shared.VehicleModels)

local Vehicles = {}

-- Задаёт сервер игры
Vehicles.onChanged = nil :: ((Player) -> ())? -- скорость/таблица лидеров
Vehicles.salonPos = Vector3.zero

local folder: Folder
local models: { [Player]: Model } = {}

local function mask(player: Player): string
	local s = player:GetAttribute("Vehicles")
	if type(s) ~= "string" or #s ~= #Config.Vehicles then
		s = string.rep("0", #Config.Vehicles)
	end
	return s
end

function Vehicles.owns(player: Player, id: number): boolean
	return string.sub(mask(player), id, id) == "1"
end

local function unmount(player: Player)
	local m = models[player]
	models[player] = nil
	if m then
		m:Destroy()
	end
end

local function mount(player: Player, id: number)
	unmount(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local m = VehicleModels.build(id, true)
	m:PivotTo(hrp.CFrame)
	local root = m.PrimaryPart :: BasePart
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			Util.new("WeldConstraint", { Part0 = root, Part1 = d, Parent = d })
		end
	end
	Util.new("WeldConstraint", { Part0 = hrp, Part1 = root, Parent = root })
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	m.Name = "Vehicle_" .. player.UserId
	m.Parent = folder
	models[player] = m
end

local function apply(player: Player)
	local id = player:GetAttribute("Driving") or 0
	if id > 0 then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:UnequipTools()
		end
		mount(player, id)
	else
		unmount(player)
	end
	if Vehicles.onChanged then
		Vehicles.onChanged(player)
	end
end

function Vehicles.setDriving(player: Player, id: number)
	if (player:GetAttribute("Driving") or 0) ~= id then
		player:SetAttribute("Driving", id)
	end
end

-- из сохранения
function Vehicles.load(player: Player, saved: any, sel: any)
	local n = #Config.Vehicles
	local s = type(saved) == "string" and saved or ""
	s = string.sub(s .. string.rep("0", n), 1, n)
	player:SetAttribute("Vehicles", s)
	local id = tonumber(sel) or 0
	player:SetAttribute("VehSel", (id >= 1 and id <= n and string.sub(s, id, id) == "1") and id or 0)
end

function Vehicles.save(player: Player): (string, number)
	return mask(player), player:GetAttribute("VehSel") or 0
end

local function nearSalon(player: Player): boolean
	local root = Util.getRoot(player)
	if not root then
		return false
	end
	local r = Config.SALON_RECT
	local p = root.Position
	return p.X > r[1] - 12 and p.X < r[3] + 12 and p.Z > r[2] - 12 and p.Z < r[4] + 12
end

local function onRequest(player: Player, action: any, id: any): (boolean, string)
	if action == "exit" then
		Vehicles.setDriving(player, 0)
		return true, ""
	end
	if type(id) ~= "number" or id % 1 ~= 0 or not Config.Vehicles[id] then
		id = player:GetAttribute("VehSel") or 0
	end
	local v = Config.Vehicles[id]
	if not v then
		return false, Lang.t("Сначала купи машину в автосалоне у гаража", player)
	end
	if action == "buy" then
		if Vehicles.owns(player, id) then
			return false, Lang.t("Эта машина уже твоя", player)
		end
		if not nearSalon(player) then
			return false, Lang.t("Подойди к автосалону у гаража", player)
		end
		local coins = player:GetAttribute("Coins") or 0
		if coins < v.Price then
			return false, Lang.t(("Не хватает %s монет"):format(Util.format(v.Price - coins)), player)
		end
		player:SetAttribute("Coins", coins - v.Price)
		local s = mask(player)
		player:SetAttribute("Vehicles", string.sub(s, 1, id - 1) .. "1" .. string.sub(s, id + 1))
		player:SetAttribute("VehSel", id)
		if not player:GetAttribute("Flying") then
			Vehicles.setDriving(player, id)
		end
		if Vehicles.onChanged then
			Vehicles.onChanged(player)
		end
		return true, Lang.t(("Куплено: %s 🎁"):format(v.Name), player)
	elseif action == "drive" then
		if player:GetAttribute("Flying") then
			return false, Lang.t("Сначала приземлись", player)
		end
		if not Vehicles.owns(player, id) then
			return false, Lang.t("Сначала купи машину в автосалоне у гаража", player)
		end
		if workspace:GetAttribute("Victory") or workspace:GetAttribute("StoryLock") then
			return false, ""
		end
		player:SetAttribute("VehSel", id)
		Vehicles.setDriving(player, id)
		return true, ""
	end
	return false, ""
end

function Vehicles.start(mapFolder: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Vehicles"
	folder.Parent = mapFolder

	Remotes.func("Vehicle").OnServerInvoke = onRequest

	local function setup(player: Player)
		player:SetAttribute("Driving", 0)
		player:SetAttribute("VSnow", 0)
		if player:GetAttribute("Vehicles") == nil then
			player:SetAttribute("Vehicles", string.rep("0", #Config.Vehicles))
			player:SetAttribute("VehSel", 0)
		end
		player:GetAttributeChangedSignal("Driving"):Connect(function()
			apply(player)
		end)
		player.CharacterAdded:Connect(function(character)
			player:SetAttribute("Driving", 0)
			unmount(player)
			-- взял лопату в руки — вышел из машины
			character.ChildAdded:Connect(function(child)
				if child:IsA("Tool") and (player:GetAttribute("Driving") or 0) > 0 then
					Vehicles.setDriving(player, 0)
				end
			end)
		end)
		if player.Character then
			player.Character.ChildAdded:Connect(function(child)
				if child:IsA("Tool") and (player:GetAttribute("Driving") or 0) > 0 then
					Vehicles.setDriving(player, 0)
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, p in ipairs(Players:GetPlayers()) do
		setup(p)
	end
	Players.PlayerRemoving:Connect(unmount)
end

return Vehicles
