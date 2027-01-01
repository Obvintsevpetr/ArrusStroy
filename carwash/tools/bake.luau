-- «Запекание» кузовов. Выполнить в Studio (режим Edit), сохранить файл, затем на компьютере сборки:
--   python3 tools/extract_bodies.py <сохранённый.rbxl> /tmp/clean.rbxl && lune run tools/extract_bodies /tmp/clean.rbxl
-- Занимает около минуты на машину.
local RS = game:GetService("ReplicatedStorage")
local CarBody = require(RS.Shared.CarBody)
local root = RS:FindFirstChild("CarBodies") or Instance.new("Folder")
root.Name = "CarBodies"
root:ClearAllChildren()
for id in CarBody.SPECS do
	CarBody.make(id, 44, 12).Parent = root
	task.wait()
end
root.Parent = RS
