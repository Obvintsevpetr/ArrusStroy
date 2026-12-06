-- Поезд едет по кругу вокруг долины. Положение считается от общего времени сервера,
-- поэтому у всех игроков поезд в одном и том же месте.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local TrainView = {}

function TrainView.start()
	local map = workspace:WaitForChild("Map")
	local folder = map:WaitForChild("Train", 60)
	if not folder then
		return
	end
	local c, R = Config.VALLEY_C, Config.TRACK_R
	RunService.RenderStepped:Connect(function()
		local base = workspace:GetServerTimeNow() * Config.TRAIN_SPEED / R
		for _, car in ipairs(folder:GetChildren()) do
			if car:IsA("Model") and car.PrimaryPart then
				local a = base - (car:GetAttribute("Order") or 0) * Config.TRAIN_GAP / R
				local pos = c + Vector3.new(math.cos(a) * R, Config.TRAIN_Y, math.sin(a) * R)
				car:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a))))
			end
		end
	end)
end

return TrainView
