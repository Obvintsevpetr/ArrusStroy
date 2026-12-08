-- Снег у игрока: рисует детали снега по общей сетке и убирает снег под рамкой СРАЗУ,
-- не дожидаясь сервера. Сервер проверяет и, если что-то не принял, возвращает снег обратно.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local UIKit = require(Shared.UIKit)
local Remotes = require(Shared.Remotes)
local SnowGrid = require(Shared.SnowGrid)
local Effects = require(script.Parent.Effects)

local player = Players.LocalPlayer
local snowCellsEvent = Remotes.event("SnowCells")
local plowEvent = Remotes.event("Plow")
local snowStateFunc = Remotes.func("SnowState")

local SnowView = {}

local RES = Config.RES
local SNOW_COLOR = Color3.fromRGB(242, 247, 255)
local DUST_COLOR = Color3.fromRGB(196, 194, 188)

function SnowView.start()
	local grid = SnowGrid.new()
	SnowView.grid = grid
	local folder = Instance.new("Folder")
	folder.Name = "ClientSnow"
	folder.Parent = workspace
	SnowView.folder = folder

	local parts: { [number]: { BasePart } } = {}
	local dirty: { [any]: boolean } = {}

	local function rebuild(sq)
		local list = parts[sq.index]
		if not list then
			list = {}
			parts[sq.index] = list
		end
		local rects = grid:rects(sq)
		local cfg = Config.Zones[sq.zi]
		local y0 = Config.zoneY(cfg)
		local h = math.max(0.12, sq.depth * Config.VIS)
		for k, r in ipairs(rects) do
			local p = list[k]
			if not p then
				p = Util.part({
					Name = "Snow",
					Material = cfg.Moon and Enum.Material.Sand or Enum.Material.Snow,
					Color = cfg.Moon and DUST_COLOR or SNOW_COLOR,
					CanCollide = false,
					CanTouch = false,
					CastShadow = false,
					Parent = folder,
				})
				list[k] = p
			end
			local sx, sz = (r.i1 - r.i0 + 1) / RES, (r.j1 - r.j0 + 1) / RES
			p.Size = Vector3.new(sx, h, sz)
			p.CFrame = CFrame.new(sq.x0 + r.i0 / RES + sx / 2, y0 + h / 2, sq.z0 + r.j0 / RES + sz / 2)
		end
		for k = #list, #rects + 1, -1 do
			list[k]:Destroy()
			list[k] = nil
		end
	end

	local function melt(sq)
		dirty[sq] = nil
		local y0 = Config.zoneY(Config.Zones[sq.zi])
		for _, p in ipairs(parts[sq.index] or {}) do
			p.Material = Enum.Material.Glass
			TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
				Size = Vector3.new(p.Size.X, 0.02, p.Size.Z),
				CFrame = CFrame.new(p.Position.X, y0 + 0.01, p.Position.Z),
				Transparency = 1,
			}):Play()
			Debris:AddItem(p, 1)
		end
		parts[sq.index] = {}
	end

	for _, sq in ipairs(grid.squares) do
		rebuild(sq)
	end

	-- состояние сервера (если игра уже идёт или загружено сохранение)
	task.spawn(function()
		local ok, state = pcall(function()
			return snowStateFunc:InvokeServer()
		end)
		if ok and state then
			grid:decode(state, function(sq)
				if sq.done then
					melt(sq)
				else
					dirty[sq] = true
				end
			end)
		end
	end)

	local pending = 0 -- снежки, которые мы уже «взяли», а сервер ещё не подтвердил
	local function mark(cells: { number }, restore: boolean)
		for n = 1, #cells - 1, 2 do
			local zi, k = cells[n], cells[n + 1]
			if restore then
				local sq = grid:restoreCell(zi, k)
				if sq then
					dirty[sq] = true
					pending = math.max(0, pending - sq.depth * Config.SPC)
				end
			else
				local dv, sq = grid:clearCell(zi, k)
				if dv > 0 and sq then
					dirty[sq] = true
				end
			end
		end
	end

	snowCellsEvent.OnClientEvent:Connect(function(kind, data)
		if kind == "clear" and type(data) == "table" then
			mark(data, false)
		elseif kind == "restore" and type(data) == "table" then
			mark(data, true)
		elseif kind == "square" then
			local sq = grid.squares[data]
			if sq then
				if not sq.done then
					grid:clearSquare(sq)
				end
				melt(sq)
			end
		end
	end)

	-- снег копится в сумке (Snowballs) или в бункере машины (VSnow)
	for _, attr in ipairs({ "Snowballs", "VSnow", "MoonDust" }) do
		local last = player:GetAttribute(attr) or 0
		player:GetAttributeChangedSignal(attr):Connect(function()
			local now = player:GetAttribute(attr) or 0
			local delta = now - last
			last = now
			if delta > 0 then
				pending = math.max(0, pending - delta)
			else
				pending = 0
			end
		end)
	end
	player:GetAttributeChangedSignal("Driving"):Connect(function()
		pending = 0
	end)

	local queue: { number } = {}
	local lastPos: Vector3? = nil
	local sendT, fxT, fullT, gainAcc, gainT = 0, 0, 0, 0, 0
	local aheadFlag = false

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local root = Util.getRoot(player)
		if root and Config.canPlow(player) and not workspace:GetAttribute("Victory") then
			local pos = root.Position
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 0.01 then
				look = look.Unit
				local moved = lastPos and Vector3.new(pos.X - lastPos.X, 0, pos.Z - lastPos.Z).Magnitude or 0
				lastPos = pos
				local cap = Config.loadCapacity(player)
				local budget = math.max(0, cap - Config.load(player) - pending)
				local hw = Config.plowWidth(player) / 2
				local moon = Config.moonTool(player)
				local _, gained, touched, ahead, cells = grid:plow(pos, look, moved, hw, budget, moon)
				aheadFlag = aheadFlag or ahead
				if #cells > 0 then
					pending += gained
					gainAcc += gained
					for sq in pairs(touched) do
						dirty[sq] = true
					end
					table.move(cells, 1, #cells, #queue + 1, queue)
					local c = pos + look * Config.PLOW_FORWARD
					if now - fxT > 0.12 then
						fxT = now
						Effects.puff(Vector3.new(c.X, grid:heightAt(c.X, c.Z), c.Z), math.clamp(hw / 4, 0.2, 1.2))
					end
					if gainAcc >= 1 and now - gainT > 0.6 then
						gainT = now
						Effects.floatText(Vector3.new(c.X, grid:heightAt(c.X, c.Z) + 1, c.Z), "+" .. math.floor(gainAcc) .. (moon and " 🌙" or " ❄"), moon and Color3.fromRGB(230, 225, 200) or Color3.fromRGB(190, 235, 255))
						gainAcc -= math.floor(gainAcc)
					end
				elseif ahead and budget < 0.1 and now - fullT > 4 then
					fullT = now
					if moon then
						UIKit.toast("🧺 Контейнер полон! Неси лунную пыль на лунную базу к жёлтому кругу", Color3.fromRGB(110, 60, 20))
					elseif Config.driving(player) then
						UIKit.toast("🚜 Бункер полон! Вези снег на площадку выгрузки у гаража ⬇", Color3.fromRGB(110, 60, 20))
					else
						UIKit.toast("🎒 Сумка полна! Неси снежки на базу к синему кругу ❄", Color3.fromRGB(110, 60, 20))
					end
				end
				if #queue > 0 and now - sendT > 0.05 then
					sendT = now
					plowEvent:FireServer(queue, pos, aheadFlag)
					queue = {}
					aheadFlag = false
				end
			end
		else
			lastPos = nil
		end

		for sq in pairs(dirty) do
			if not sq.done then
				rebuild(sq)
			end
		end
		table.clear(dirty)
	end)
end

return SnowView
