-- Сетевые события между сервером и клиентом.
-- Сервер создаёт их, клиент ждёт, пока они появятся.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local isServer = RunService:IsServer()
local folder: Folder

if isServer then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

local function get(className: string, name: string): any
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing
	end
	if isServer then
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name)
end

function Remotes.event(name: string): RemoteEvent
	return get("RemoteEvent", name)
end

function Remotes.func(name: string): RemoteFunction
	return get("RemoteFunction", name)
end

return Remotes
