-- Логика ячеек в лобби.
-- Первый, кто встал в ячейку, — хозяин: он выбирает, сколько будет игроков (1..MAX_PARTY).
-- Если выбрано больше одного игрока — ячейка ждёт, пока зайдут все остальные.
-- Только когда набралось нужное число, идёт отсчёт и вся группа вместе
-- телепортируется на свой приватный сервер. Если кто-то вышел — отсчёт отменяется.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Remotes = require(Shared.Remotes)
local LobbyMap = require(script.Parent.LobbyMap)

local padStateEvent = Remotes.event("PadState")
local padActionEvent = Remotes.event("PadAction")
local notifyEvent = Remotes.event("Notify")

local Pads = {}

-- выбранная ячейка сохранения каждого игрока (задаёт init.server по кнопкам в лобби)
Pads.selectedSlot = {} :: { [Player]: number }

type Pad = {
	info: LobbyMap.PadInfo,
	members: { Player },
	owner: Player?,
	size: number?,
	countdownEnd: number?,
	lastShown: number?,
	teleporting: boolean,
}

local pads: { Pad } = {}
local playerPad: { [Player]: Pad } = {}

local function notify(player: Player, text: string)
	notifyEvent:FireClient(player, text)
end

local refresh: (Pad) -> ()
function Pads.refreshFor(player: Player)
	local pad = playerPad[player]
	if pad then
		refresh(pad)
	end
end

refresh = function(pad: Pad)
	-- надпись и цвет кольца
	local count = #pad.members
	local remaining = pad.countdownEnd and math.max(0, math.ceil(pad.countdownEnd - os.clock())) or nil
	if pad.teleporting then
		pad.info.label.Text = "Летим в горы! ✈"
		pad.info.ring.Color = LobbyMap.GO_COLOR
	elseif count == 0 then
		pad.info.label.Text = "Свободно"
		pad.info.ring.Color = LobbyMap.FREE_COLOR
	elseif remaining then
		pad.info.label.Text = ("Старт через %d…"):format(remaining)
		pad.info.ring.Color = LobbyMap.GO_COLOR
	elseif pad.size then
		pad.info.label.Text = ("Игроков: %d / %d"):format(count, pad.size)
		pad.info.ring.Color = LobbyMap.WAIT_COLOR
	else
		pad.info.label.Text = "Хозяин выбирает…"
		pad.info.ring.Color = LobbyMap.WAIT_COLOR
	end

	local names = {}
	for _, m in ipairs(pad.members) do
		table.insert(names, m.DisplayName)
	end
	for _, member in ipairs(pad.members) do
		padStateEvent:FireClient(member, {
			names = names,
			pad = pad.info.index,
			isOwner = member == pad.owner,
			size = pad.size,
			count = count,
			max = Config.MAX_PARTY,
			countdown = remaining,
			teleporting = pad.teleporting,
			slot = Pads.selectedSlot[pad.owner or member] or 1,
		})
	end
end

local function pushOut(player: Player, pad: Pad)
	local root = Util.getRoot(player)
	if root then
		local outside = pad.info.center + Vector3.new(0, 3, -(Config.PAD_RADIUS + 6))
		root.CFrame = CFrame.lookAt(outside, outside + Vector3.new(0, 0, -1))
	end
end

local function cancelCountdown(pad: Pad)
	pad.countdownEnd = nil
	pad.lastShown = nil
end

local function startCountdown(pad: Pad, seconds: number)
	pad.countdownEnd = os.clock() + seconds
end

local function checkFull(pad: Pad)
	if pad.size and #pad.members >= pad.size then
		if not pad.countdownEnd then
			startCountdown(pad, Config.COUNTDOWN_FULL)
		end
	elseif pad.countdownEnd then
		cancelCountdown(pad)
	end
end

local function removeMember(pad: Pad, player: Player, push: boolean)
	local idx = table.find(pad.members, player)
	if not idx then
		return
	end
	table.remove(pad.members, idx)
	playerPad[player] = nil
	if player.Parent then
		padStateEvent:FireClient(player, nil)
	end
	if push then
		pushOut(player, pad)
	end
	if pad.owner == player then
		pad.owner = pad.members[1]
		if pad.owner then
			notify(pad.owner, "Теперь ты хозяин ячейки 👑")
		end
	end
	if #pad.members == 0 then
		pad.owner = nil
		pad.size = nil
	end
	checkFull(pad)
	refresh(pad)
end

local function tryJoin(pad: Pad, player: Player)
	if #pad.members == 0 then
		pad.owner = player
		pad.size = nil
		table.insert(pad.members, player)
		playerPad[player] = pad
		refresh(pad)
		return
	end
	if pad.size == nil then
		notify(player, "Подожди: хозяин ячейки ещё выбирает число игроков")
		pushOut(player, pad)
		return
	end
	if #pad.members >= pad.size or pad.countdownEnd then
		notify(player, "Эта ячейка заполнена — выбери другую ❄")
		pushOut(player, pad)
		return
	end
	table.insert(pad.members, player)
	playerPad[player] = pad
	notify(player, "Ты в команде! Ждём остальных")
	checkFull(pad)
	refresh(pad)
end

local function resetPad(pad: Pad)
	pad.teleporting = false
	cancelCountdown(pad)
	for i = #pad.members, 1, -1 do
		removeMember(pad, pad.members[i], true)
	end
	refresh(pad)
end

local function teleport(pad: Pad)
	cancelCountdown(pad)
	local group = table.clone(pad.members)
	if #group == 0 then
		return
	end

	pad.teleporting = true
	refresh(pad)

	if RunService:IsStudio() or Config.GAME_PLACE_ID == 0 then
		-- в Studio телепорт не работает: показываем экран перехода и возвращаем ячейку
		task.delay(5, function()
			for _, p in ipairs(group) do
				if p.Parent then
					notify(p, "В Studio телепорт не работает — открой Game.rbxl и нажми Play. После публикации всё заработает")
				end
			end
			resetPad(pad)
		end)
		return
	end

	local ok, err = pcall(function()
		local accessCode = TeleportService:ReserveServer(Config.GAME_PLACE_ID)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = accessCode
		local owner = pad.owner or group[1]
		local names = {}
		for _, p in ipairs(group) do
			table.insert(names, p.DisplayName)
		end
		options:SetTeleportData({
			partySize = #group,
			slot = Pads.selectedSlot[owner] or 1,
			owner = owner.UserId,
			names = names,
		})
		TeleportService:TeleportAsync(Config.GAME_PLACE_ID, group, options)
	end)
	if not ok then
		warn("[Pads] Ошибка телепорта:", err)
		for _, p in ipairs(group) do
			notify(p, "Не получилось запустить игру, попробуй ещё раз")
		end
		resetPad(pad)
		return
	end

	-- если через 20 секунд кто-то всё ещё здесь (телепорт сорвался) — освобождаем ячейку
	task.delay(20, function()
		if pad.teleporting then
			resetPad(pad)
		end
	end)
end

function Pads.start(infos: { LobbyMap.PadInfo })
	for _, info in ipairs(infos) do
		table.insert(pads, { info = info, members = {}, teleporting = false })
	end

	padActionEvent.OnServerEvent:Connect(function(player, action, value)
		local pad = playerPad[player]
		if not pad or pad.teleporting then
			return
		end
		if action == "leave" then
			removeMember(pad, player, true)
		elseif action == "size" and player == pad.owner then
			local n = tonumber(value)
			if not n or n % 1 ~= 0 or n < 1 or n > Config.MAX_PARTY then
				return
			end
			if n < #pad.members then
				notify(player, "В ячейке уже больше игроков")
				return
			end
			pad.size = n
			checkFull(pad)
			refresh(pad)
		end
	end)

	TeleportService.TeleportInitFailed:Connect(function(player, _result, message)
		warn("[Pads] Телепорт не удался:", player.Name, message)
		notify(player, "Телепорт не удался, попробуй ещё раз")
		local pad = playerPad[player]
		if pad then
			pad.teleporting = false
			removeMember(pad, player, true)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		Pads.selectedSlot[player] = nil
		local pad = playerPad[player]
		if pad then
			removeMember(pad, player, false)
		end
	end)

	-- главный цикл: кто вошёл/вышел из ячеек, обратный отсчёт
	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, pad in ipairs(pads) do
				if not pad.teleporting then
					local inside = Util.playersInCircle(pad.info.center, Config.PAD_RADIUS, 10)
					local insideSet = {}
					for _, p in ipairs(inside) do
						insideSet[p] = true
					end
					for i = #pad.members, 1, -1 do
						local m = pad.members[i]
						if not insideSet[m] then
							removeMember(pad, m, false)
						end
					end
					for _, p in ipairs(inside) do
						if not playerPad[p] then
							tryJoin(pad, p)
						end
					end

					if pad.countdownEnd then
						local remaining = math.ceil(pad.countdownEnd - os.clock())
						if remaining <= 0 then
							teleport(pad)
						elseif remaining ~= pad.lastShown then
							pad.lastShown = remaining
							refresh(pad)
						end
					end
				end
			end
		end
	end)
end

return Pads
