-- lune run tools/extract_bodies <файл.rbxl>: вынуть запечённые кузова в assets/CarBodies.rbxm
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local place = roblox.deserializePlace(fs.readFile(process.args[1]))
local f = place:GetService("ReplicatedStorage"):FindFirstChild("CarBodies")
assert(f, "CarBodies не найдены")
for _, c in f:GetChildren() do
	for _, u in c:GetChildren() do
		print(c.Name, u.ClassName, u.Name, u.Size)
	end
end
fs.writeFile("assets/CarBodies.rbxm", roblox.serializeModel({ f }))
