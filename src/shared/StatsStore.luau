-- Сохранение статистики игрока между сессиями (победы и сколько снега убрал за всё время).
-- Работает только на сервере. В Studio нужно включить
-- Game Settings → Security → «Enable Studio Access to API Services».
local DataStoreService = game:GetService("DataStoreService")

local StatsStore = {}

local store: DataStore? = nil
local ok = pcall(function()
	store = DataStoreService:GetDataStore("NewYearSnow_v1")
end)
if not ok then
	warn("[StatsStore] DataStore недоступен — статистика не будет сохраняться")
end

export type Stats = { Wins: number, Snow: number }

local function key(userId: number): string
	return "u_" .. tostring(userId)
end

function StatsStore.load(userId: number): Stats
	local result: Stats = { Wins = 0, Snow = 0 }
	if not store then
		return result
	end
	local success, data = pcall(function()
		return (store :: DataStore):GetAsync(key(userId))
	end)
	if success and type(data) == "table" then
		result.Wins = tonumber(data.Wins) or 0
		result.Snow = tonumber(data.Snow) or 0
	end
	return result
end

function StatsStore.add(userId: number, wins: number, snow: number)
	if not store then
		return
	end
	local success, err = pcall(function()
		(store :: DataStore):UpdateAsync(key(userId), function(old)
			local data = type(old) == "table" and old or { Wins = 0, Snow = 0 }
			data.Wins = (tonumber(data.Wins) or 0) + wins
			data.Snow = math.floor(((tonumber(data.Snow) or 0) + snow) * 10 + 0.5) / 10
			return data
		end)
	end)
	if not success then
		warn("[StatsStore] Не удалось сохранить:", err)
	end
end

return StatsStore
