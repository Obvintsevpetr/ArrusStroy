-- Дед Мороз на санях летает по небу над долиной и оставляет след из искр.
-- Только на клиенте; положение считается от времени сервера — у всех одинаково.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local SleighModel = require(Shared.SleighModel)

local SantaFlight = {}

-- Где сани Деда Мороза в момент t (время сервера). Нужен и для полёта игрока вместе с ним.
function SantaFlight.cframeAt(t: number): CFrame
	local c, R = Config.VALLEY_C, Config.SANTA_R
	-- летит по кругу против часовой и покачивается по высоте
	local a = -t * Config.SANTA_SPEED / R
	local y = Config.SANTA_H + math.sin(t * 0.5) * 12
	local pos = c + Vector3.new(math.cos(a) * R, y, math.sin(a) * R)
	local dir = Vector3.new(math.sin(a), math.cos(t * 0.5) * 0.12, -math.cos(a))
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.rad(-12))
end

function SantaFlight.start()
	local m = SleighModel.build({ santa = true })
	m.Parent = workspace
	RunService.RenderStepped:Connect(function()
		m:PivotTo(SantaFlight.cframeAt(workspace:GetServerTimeNow()))
	end)
end

return SantaFlight
