-- Траектории сюжетных сцен. Считаются от времени сервера, поэтому у всех игроков одинаковые:
-- полёт Деда Мороза по кругу, крушение саней, полёты в логово и обратно, взлёт в финале.
local Config = require(script.Parent.Config)

local StoryPath = {}

local LIFT = Vector3.new(0, Config.SLEIGH_LIFT, 0)

-- Дед Мороз летит по кругу над долиной (t — время сервера)
function StoryPath.santaAt(t: number): CFrame
	local c, R = Config.VALLEY_C, Config.SANTA_R
	local a = -t * Config.SANTA_SPEED / R
	local y = Config.SANTA_H + math.sin(t * 0.5) * 12
	local pos = c + Vector3.new(math.cos(a) * R, y, math.sin(a) * R)
	local dir = Vector3.new(math.sin(a), math.cos(t * 0.5) * 0.12, -math.cos(a))
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.rad(-12))
end

local function bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: number): Vector3
	local v = 1 - u
	return a * (v * v * v) + b * (3 * v * v * u) + c * (3 * v * u * u) + d * (u * u * u)
end

-- CFrame на кривой: смотрит вдоль движения
local function along(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: number, roll: number): CFrame
	local p = bez(a, b, c, d, u)
	local q = bez(a, b, c, d, math.min(1, u + 0.004))
	if u >= 0.996 then
		q = p + (p - bez(a, b, c, d, u - 0.004))
	end
	local dir = q - p
	if dir.Magnitude < 1e-3 then
		dir = Vector3.new(0, 0, -1)
	end
	-- не задирать нос слишком круто
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(0, 0, -1)
	end
	local pitch = math.clamp(math.atan2(dir.Y, flat.Magnitude), -0.6, 0.6)
	local look = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	return CFrame.lookAt(p, p + look) * CFrame.Angles(0, 0, roll)
end

-- Разбитые сани лежат у шале
function StoryPath.wreckCFrame(): CFrame
	return CFrame.new(Config.CRASH_POS + LIFT - Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, Config.CRASH_YAW, math.rad(14)) * CFrame.Angles(math.rad(-6), 0, 0)
end

-- Крушение: качаются → взрыв → плавно спускаются → падают у шале.
-- Возвращает CFrame и стадию: "shake", "fall" или "down" (уже упали).
function StoryPath.crash(t0: number, now: number): (CFrame, string)
	local dt = now - t0
	if dt < Config.CRASH_SHAKE then
		local k = math.clamp(dt / Config.CRASH_SHAKE, 0, 1)
		local amp = 0.04 + k * k * 0.3
		local cf = StoryPath.santaAt(now)
		return cf * CFrame.Angles(math.sin(now * 31) * amp, math.sin(now * 23) * amp * 0.5, math.sin(now * 27) * amp * 1.5), "shake"
	end
	local s0 = t0 + Config.CRASH_SHAKE
	local start = StoryPath.santaAt(s0)
	local a = start.Position
	local d = Config.CRASH_POS + LIFT
	local away = Vector3.new(a.X - d.X, 0, a.Z - d.Z)
	away = away.Magnitude > 1 and away.Unit or Vector3.new(1, 0, 0)
	local b = a + start.LookVector * 110 + Vector3.new(0, -15, 0)
	local c = d + Vector3.new(0, 45, 0) + away * 70
	local u = math.clamp((now - s0) / Config.CRASH_FALL, 0, 1)
	if u >= 1 then
		return StoryPath.wreckCFrame(), "down"
	end
	local e = 1 - (1 - u) * (1 - u) -- быстро после взрыва, плавно у земли
	return along(a, b, c, d, e, math.sin(now * 2.6) * 0.45), "fall"
end

-- Полёт на починенных санях: kind = "out" (в логово) или "back" (к Деду Морозу).
-- Возвращает CFrame корня саней и долю пути 0..1.
-- Полёт по дуге из a в d за dur секунд (общий для сюжета и полётов в логово)
function StoryPath.path(a: Vector3, d: Vector3, t0: number, now: number, dur: number): (CFrame, number)
	local span = d - a
	local b = a + Vector3.new(0, 150, 0) + span * 0.15
	local c = d + Vector3.new(0, 150, 0) - span * 0.15
	local u = math.clamp((now - t0) / dur, 0, 1)
	local e = u * u * (3 - 2 * u)
	return along(a, b, c, d, e, math.sin(now * 0.9) * 0.12), u
end

-- Полёт в логово с базы ("trip") и обратно ("triphome")
function StoryPath.trip(kind: string, t0: number, now: number): (CFrame, number)
	if kind == "trip" then
		return StoryPath.path(Config.TRIP_POS + LIFT, Config.TRIP_LAIR + LIFT, t0, now, Config.FLIGHT_T)
	end
	return StoryPath.path(Config.TRIP_LAIR + LIFT, Config.TRIP_POS + LIFT, t0, now, Config.FLIGHT_T)
end

function StoryPath.flight(kind: string, t0: number, now: number): (CFrame, number)
	local a, d
	if kind == "out" then
		a, d = Config.CRASH_POS + LIFT, Config.LAIR_LAND + LIFT
	else
		a, d = Config.LAIR_LAND + LIFT, Config.PARK_POS + LIFT
	end
	local span = d - a
	local b = a + Vector3.new(0, 150, 0) + span * 0.15
	local c = d + Vector3.new(0, 150, 0) - span * 0.15
	local u = math.clamp((now - t0) / Config.FLIGHT_T, 0, 1)
	local e = u * u * (3 - 2 * u)
	return along(a, b, c, d, e, math.sin(now * 0.9) * 0.12), u
end

-- Финал: Дед Мороз садится в сани (2 с), взлетает и возвращается на свой круг.
function StoryPath.finale(t0: number, now: number): CFrame
	local dt = now - t0
	local a = Config.PARK_POS + LIFT
	if dt < 2 then
		return CFrame.new(a) * CFrame.Angles(0, math.rad(180), 0)
	end
	local tEnd = t0 + Config.FINALE_T
	if now >= tEnd then
		return StoryPath.santaAt(now)
	end
	local goal = StoryPath.santaAt(tEnd)
	local d = goal.Position
	local b = a + Vector3.new(0, 70, 0)
	local c = d - goal.LookVector * 90
	local u = math.clamp((dt - 2) / (Config.FINALE_T - 2), 0, 1)
	local e = u ^ 1.4
	return along(a, b, c, d, e, math.sin(now * 2) * 0.15)
end

-- Где летит Дед Мороз сейчас (nil — его не видно: разбился и лежит у шале).
function StoryPath.santa(story: string?, t0: number, now: number): CFrame?
	if story == nil or story == "gohome" or story == "done" then
		return StoryPath.santaAt(now)
	elseif story == "crash" then
		local cf, stage = StoryPath.crash(t0, now)
		return stage ~= "down" and cf or nil
	elseif story == "finale" then
		return StoryPath.finale(t0, now)
	end
	return nil
end

-- Место игрока в санях по номеру (0 — за вожжами)
function StoryPath.seat(index: number): CFrame
	local SEAT = CFrame.new(0, 3.6, 3.6)
	local PASSENGER = CFrame.new(-1.4, 3.4, 6.2)
	local k = index % 4
	if k == 0 then
		return SEAT
	elseif k == 1 then
		return PASSENGER
	elseif k == 2 then
		return PASSENGER * CFrame.new(2.8, 0, 0)
	end
	return SEAT * CFrame.new(1.8, 0, 0)
end

return StoryPath
