-- Финал: Деда Мороза спасли → приезжает автобус с гостями, салют, сохранение побед,
-- затем всех возвращает в лобби.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Builder = require(Shared.Builder)
local Remotes = require(Shared.Remotes)
local StatsStore = require(Shared.StatsStore)

local victoryEvent = Remotes.event("Victory")

local Victory = {}
local done = false

local function buildBus(parent: Instance): Model
	local bus = Builder.model("GuestBus", parent)
	local body = Util.part({
		Name = "Body",
		Size = Vector3.new(10, 9, 30),
		CFrame = CFrame.new(0, 5.5, 0),
		Color = Color3.fromRGB(200, 40, 45),
		Parent = bus,
	})
	bus.PrimaryPart = body
	-- окна с тёплым светом
	for _, x in ipairs({ -5.05, 5.05 }) do
		for k = 0, 5 do
			Util.part({
				Name = "Window",
				Size = Vector3.new(0.2, 3, 3.4),
				CFrame = CFrame.new(x, 7, -11 + k * 4.4),
				Color = Color3.fromRGB(255, 220, 150),
				Material = Enum.Material.Neon,
				Parent = bus,
			})
		end
	end
	Util.part({
		Name = "Windshield",
		Size = Vector3.new(9, 4, 0.2),
		CFrame = CFrame.new(0, 7, -15.05),
		Color = Color3.fromRGB(150, 200, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
		Parent = bus,
	})
	for _, x in ipairs({ -3.5, 3.5 }) do
		local headlight = Util.part({
			Name = "Headlight",
			Size = Vector3.new(1.6, 1, 0.2),
			CFrame = CFrame.new(x, 2.8, -15.1),
			Color = Color3.fromRGB(255, 255, 220),
			Material = Enum.Material.Neon,
			Parent = bus,
		})
		Util.new("SpotLight", { Face = Enum.NormalId.Front, Range = 40, Brightness = 3, Angle = 50, Parent = headlight })
	end
	for _, x in ipairs({ -5, 5 }) do
		for _, z in ipairs({ -9, 9 }) do
			Util.part({
				Name = "Wheel",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(1.2, 3.4, 3.4),
				CFrame = CFrame.new(x, 1.7, z),
				Color = Color3.fromRGB(25, 25, 25),
				Parent = bus,
			})
		end
	end
	-- снег на крыше и гирлянда
	Util.part({
		Name = "RoofSnow",
		Size = Vector3.new(10.2, 0.6, 30.2),
		CFrame = CFrame.new(0, 10.3, 0),
		Color = Builder.SNOW,
		Material = Enum.Material.Snow,
		Parent = bus,
	})
	local bulbs = Builder.garland(bus, Vector3.new(-5.2, 9.5, -15), Vector3.new(-5.2, 9.5, 15), 14, 0.3)
	for _, b in ipairs(Builder.garland(bus, Vector3.new(5.2, 9.5, -15), Vector3.new(5.2, 9.5, 15), 14, 0.3)) do
		table.insert(bulbs, b)
	end
	Builder.animateBulbs(bulbs)
	Builder.billboard(body, "🎉 ГОСТИ ПРИЕХАЛИ! 🎉", UDim2.fromOffset(360, 70), Vector3.new(0, 10, 0), Color3.fromRGB(255, 220, 90))
	return bus
end

local function driveBus(parent: Instance)
	local bus = buildBus(parent)
	-- едет из-за гор по дороге к парковке
	local from = CFrame.new(0, 5.7, 470) -- 5.7 = половина высоты кузова + пол
	local to = CFrame.new(0, 5.7, 238)
	local value = Instance.new("CFrameValue")
	value.Value = from
	bus:PivotTo(from)
	value.Changed:Connect(function(cf)
		bus:PivotTo(cf)
	end)
	local tween = TweenService:Create(value, TweenInfo.new(14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = to })
	tween:Play()
end

local function returnToLobby()
	local players = Players:GetPlayers()
	if #players == 0 then
		return
	end
	if RunService:IsStudio() or Config.LOBBY_PLACE_ID == 0 then
		warn("[Victory] В Studio возврат в лобби пропущен (LOBBY_PLACE_ID не задан или это Studio)")
		return
	end
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(Config.LOBBY_PLACE_ID, players)
	end)
	if not ok then
		warn("[Victory] Не удалось вернуть в лобби:", err)
	end
end

function Victory.trigger(mapFolder: Instance)
	if done then
		return
	end
	done = true
	local started = workspace:GetAttribute("StartTime") or workspace:GetServerTimeNow()
	local elapsed = workspace:GetServerTimeNow() - started
	workspace:SetAttribute("Victory", true)
	victoryEvent:FireAllClients(elapsed, Config.RETURN_TO_LOBBY_AFTER, "saved")

	driveBus(mapFolder)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(StatsStore.add, player.UserId, 1, player:GetAttribute("Cleared") or 0)
	end

	task.delay(Config.RETURN_TO_LOBBY_AFTER, returnToLobby)
end

-- Грустный конец: игрок остался, праздника не будет. Без автобуса и без победы в статистике.
function Victory.tragic()
	if done then
		return
	end
	done = true
	local started = workspace:GetAttribute("StartTime") or workspace:GetServerTimeNow()
	workspace:SetAttribute("Victory", true)
	victoryEvent:FireAllClients(workspace:GetServerTimeNow() - started, Config.RETURN_TO_LOBBY_AFTER, "tragic")
	task.delay(Config.RETURN_TO_LOBBY_AFTER, returnToLobby)
end

function Victory.isDone(): boolean
	return done
end

return Victory
