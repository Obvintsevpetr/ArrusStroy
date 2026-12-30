-- Сообщения игрокам: всплывашки, летящий текст в мире.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Remotes = require(Shared.Remotes)
local Lang = require(Shared.Lang)

local Notify = {}

local notifyEvent = Remotes.event("Notify")
local floatEvent = Remotes.event("Float")

-- kind: "good" | "bad" | "info" | "money"
function Notify.send(player: Player?, text: string, kind: string?)
	if player then
		notifyEvent:FireClient(player, Lang.t(text, player), kind or "info")
	end
end

-- Текст над точкой мира у всех игроков
function Notify.float(pos: Vector3, text: string, color: Color3?)
	floatEvent:FireAllClients(pos, text, color or Color3.fromRGB(120, 255, 140))
end

return Notify
