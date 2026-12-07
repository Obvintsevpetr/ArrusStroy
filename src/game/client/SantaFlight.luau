-- Дед Мороз на санях летает по небу над долиной и оставляет след из искр.
-- Только на клиенте; положение считается от времени сервера — у всех одинаково.
-- В финальной миссии сани разбиваются (StoryPath.crash) и в конце снова взлетают.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SleighModel = require(Shared.SleighModel)
local StoryPath = require(Shared.StoryPath)

local SantaFlight = {}

SantaFlight.model = nil :: Model?

-- Где сани Деда Мороза в момент t (время сервера). Нужен и для полёта игрока вместе с ним.
SantaFlight.cframeAt = StoryPath.santaAt

function SantaFlight.start()
	local m = SleighModel.build({ santa = true })
	m.Parent = workspace
	SantaFlight.model = m
	RunService.RenderStepped:Connect(function()
		local cf = StoryPath.santa(workspace:GetAttribute("Story"), workspace:GetAttribute("StoryT") or 0, workspace:GetServerTimeNow())
		if cf then
			m.Parent = workspace
			m:PivotTo(cf)
		else
			m.Parent = nil
		end
	end)
end

return SantaFlight
