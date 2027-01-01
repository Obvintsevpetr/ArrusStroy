-- Погода и кондиционеры. Днём бывает жарко, ночью прохладно. Если в боксе или в очереди
-- слишком холодно или жарко (вне 18..28 °C), клиенты теряют терпение быстрее и уезжают.
-- Кондиционер меняет температуру вокруг себя до настроенной (в пределах своей мощности).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Plots = require(script.Parent.Plots)
local Data = require(script.Parent.Data)
local Notify = require(script.Parent.Notify)

local Climate = {}

-- погода дня: сдвиг и размах
local dayOffset = -3
local dayAmp = 8

function Climate.newDay(_day: number)
	dayOffset = math.random(-6, 4)
	dayAmp = math.random(6, 10)
	local t = Climate.outdoorAt(15)
	if t >= 31 then
		workspace:SetAttribute("Weather", "hot")
	elseif Climate.outdoorAt(9) <= 17 then
		workspace:SetAttribute("Weather", "cold")
	else
		workspace:SetAttribute("Weather", "mild")
	end
end

-- температура на улице в час clock (самая жаркая — в 15:00, холоднее всего — в 3:00)
function Climate.outdoorAt(clock: number): number
	return 24 + dayOffset + dayAmp * math.sin((clock - 9) / 24 * 2 * math.pi)
end

function Climate.outdoor(): number
	return Climate.outdoorAt(workspace:GetAttribute("Clock") or 12)
end

local function isAC(m: Instance): boolean
	local id = m:GetAttribute("Id")
	return type(id) == "string" and string.sub(id, 1, 3) == "ac_"
end

-- температура в точке участка
function Climate.at(plot: any, pos: Vector3): number
	local t = Climate.outdoor()
	if not plot then
		return t
	end
	local best = 0
	for _, m in ipairs(plot.items:GetChildren()) do
		if isAC(m) then
			local it = Config.Items[m:GetAttribute("Id")]
			local d = (m:GetPivot().Position - pos) * Vector3.new(1, 0, 1)
			local dist = d.Magnitude
			if it and dist <= it.Radius then
				-- полная сила в 70% радиуса, к краю слабее
				local w = dist <= it.Radius * 0.7 and 1 or 1 - (dist - it.Radius * 0.7) / (it.Radius * 0.3)
				local set = m:GetAttribute("Set") or 22
				local delta = math.clamp(set - t, -it.Power, it.Power) * w
				if math.abs(delta) > math.abs(best) then
					best = delta
				end
			end
		end
	end
	return t + best
end

function Climate.comfortable(t: number): boolean
	return t >= Config.TEMP_MIN_OK and t <= Config.TEMP_MAX_OK
end

-- место машины: бокс или очередь
local function carPos(plot: any, bay: number): Vector3
	return bay > 0 and Plots.toWorld(plot, Config.bayX(bay), Config.BAY_STOP_Z, Plots.FLOOR) or Plots.toWorld(plot, Config.ENTRY_X, 20, Plots.FLOOR)
end

-- для машин: место машины — бокс или очередь
function Climate.carOk(plot: any, bay: number): boolean
	local owner = plot.owner
	-- пока нет кондиционеров в магазине (уровень 1), погода не мешает
	if not owner or (owner:GetAttribute("Level") or 1) < 2 then
		return true
	end
	return Climate.comfortable(Climate.at(plot, carPos(plot, bay)))
end

-- кнопка «Настроить» на кондиционере
function Climate.attach(_plot: any, m: Model)
	if not isAC(m) or not m.PrimaryPart then
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "AcSetup"
	p.ActionText = "Настроить температуру"
	p.ObjectText = "Кондиционер"
	p.HoldDuration = 0
	p.KeyboardKeyCode = Enum.KeyCode.T
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.UIOffset = Vector2.new(0, 70)
	p.Parent = m.PrimaryPart
	if m:GetAttribute("Set") == nil then
		m:SetAttribute("Set", 22)
	end
end

local function updateLook(m: Model, outdoor: number)
	local set = m:GetAttribute("Set") or 22
	local cooling = set < outdoor - 0.5
	local heating = set > outdoor + 0.5
	local air = m:FindFirstChild("Air", true) :: ParticleEmitter?
	if air then
		air.Enabled = cooling or heating
		air.Color = ColorSequence.new(cooling and Color3.fromRGB(160, 215, 255) or Color3.fromRGB(255, 170, 110))
	end
	local disp = m:FindFirstChild("DisplayText", true) :: TextLabel?
	if disp then
		disp.Text = ("%d°"):format(set)
		disp.TextColor3 = cooling and Color3.fromRGB(120, 220, 255) or heating and Color3.fromRGB(255, 170, 90) or Color3.fromRGB(140, 255, 150)
	end
end

local warned: { [Player]: number } = {}

function Climate.start()
	Climate.newDay(1)
	workspace:SetAttribute("Weather", "mild")
	Remotes.event("AcSet").OnServerEvent:Connect(function(player, m, value)
		if typeof(m) ~= "Instance" or not m:IsA("Model") or type(value) ~= "number" or not isAC(m) then
			return
		end
		local plot = Plots.byOwner[player]
		if not plot or m.Parent ~= plot.items then
			return
		end
		local v = math.clamp(math.floor(value + 0.5), Config.AC_MIN, Config.AC_MAX)
		m:SetAttribute("Set", v)
		local d = Data.get(player)
		for _, rec in ipairs(d.items) do
			if rec.i == m:GetAttribute("Id") and rec.x == m:GetAttribute("X") and rec.z == m:GetAttribute("Z") then
				rec.s = v
			end
		end
		updateLook(m, Climate.outdoor())
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local outdoor = Climate.outdoor()
			workspace:SetAttribute("Temp", math.floor(outdoor * 10 + 0.5) / 10)
			for _, plot in ipairs(Plots.list) do
				for _, m in ipairs(plot.items:GetChildren()) do
					if isAC(m) then
						updateLook(m, outdoor)
					end
				end
			end
			-- термометр игрока показывает температуру там, где он стоит
			for _, p in ipairs(Players:GetPlayers()) do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local plot = Plots.at(root.Position)
					local t = Climate.at(plot, root.Position)
					p:SetAttribute("Temp", math.floor(t * 10 + 0.5) / 10)
				end
				-- предупреждение хозяину, если в боксах некомфортно
				local own = Plots.byOwner[p]
				if own and (p:GetAttribute("Level") or 1) >= 2 and own.bayCount > 0 then
					local t = Climate.at(own, Plots.toWorld(own, Config.bayX(1), Config.BAY_STOP_Z, Plots.FLOOR))
					local feel = not Climate.comfortable(t) and (t > Config.TEMP_MAX_OK and "hot" or "cold") or nil
					p:SetAttribute("ClimateBad", feel)
					-- лица клиентов показывают, что им жарко или холодно; градусы — только прибором
					for _, c in ipairs(own.cars:GetChildren()) do
						local st = c:GetAttribute("State")
						local f: string? = nil
						if st == "queue" or st == "bay" or st == "wash" then
							local ct = Climate.at(own, carPos(own, c:GetAttribute("Bay") or 0))
							f = not Climate.comfortable(ct) and (ct > Config.TEMP_MAX_OK and "hot" or "cold") or nil
						end
						if c:GetAttribute("Feel") ~= f then
							c:SetAttribute("Feel", f)
						end
					end
					if feel and os.clock() - (warned[p] or -999) > 90 then
						warned[p] = os.clock()
						Notify.send(p, feel == "hot" and "🥵 Клиентам жарко! Измерь температуру 🌡️" or "🥶 Клиентам холодно! Измерь температуру 🌡️", "bad")
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		warned[p] = nil
	end)
end

return Climate
