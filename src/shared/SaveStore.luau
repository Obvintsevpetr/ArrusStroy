-- Ячейки сохранения (3 на игрока): монеты, лопата, сумка, улучшения, убранные квадраты, победы.
-- Только на сервере. Лобби и игра читают одни и те же данные из DataStore.
-- В Studio нужно включить Game Settings → Security → «Enable Studio Access to API Services»,
-- иначе сохранение живёт только до конца теста (в памяти сервера).
local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)

local SaveStore = {}

SaveStore.SLOTS = 3

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("NewYearSnow_Slots_v1")
end)

local memory: { [number]: any } = {} -- запасной вариант без DataStore

export type Slot = {
	coins: number,
	shovel: number,
	bag: number,
	up: { [string]: number },
	done: { number },
	cleared: number,
	wins: number,
	play: number,
	t: number,
}

local function key(userId: number): string
	return "slots_" .. tostring(userId)
end

local function clean(data: any): { [number]: Slot? }
	local out = {}
	if type(data) == "table" then
		for i = 1, SaveStore.SLOTS do
			local s = data[i] or data[tostring(i)]
			if type(s) == "table" then
				out[i] = s
			end
		end
	end
	return out
end

-- Все ячейки игрока: { [1] = Slot | nil, [2] = ..., [3] = ... }
function SaveStore.loadAll(userId: number): { [number]: Slot? }
	if store then
		local ok, data = pcall(function()
			return (store :: DataStore):GetAsync(key(userId))
		end)
		if ok then
			local slots = clean(data)
			memory[userId] = slots
			return slots
		end
		warn("[SaveStore] Не удалось прочитать сохранения:", data)
	end
	return clean(memory[userId])
end

function SaveStore.load(userId: number, slot: number): Slot?
	return SaveStore.loadAll(userId)[slot]
end

-- Изменить одну ячейку. fn получает старую ячейку (или nil) и возвращает новую (nil = удалить).
function SaveStore.update(userId: number, slot: number, fn: (Slot?) -> Slot?)
	if slot < 1 or slot > SaveStore.SLOTS then
		return
	end
	local function apply(old)
		local slots = clean(old)
		local saved = {}
		slots[slot] = fn(slots[slot])
		for i = 1, SaveStore.SLOTS do
			saved[tostring(i)] = slots[i]
		end
		memory[userId] = slots
		return saved
	end
	if store then
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(key(userId), apply)
		end)
		if ok then
			return
		end
		warn("[SaveStore] Не удалось сохранить:", err)
	end
	apply(memory[userId])
end

-- Короткое описание ячеек для экрана в лобби.
function SaveStore.summaries(userId: number): { any }
	local slots = SaveStore.loadAll(userId)
	local out = {}
	for i = 1, SaveStore.SLOTS do
		local s = slots[i]
		if s then
			local done, ups = 0, 0
			for k, v in ipairs(s.doneV == Config.LAYOUT_VERSION and s.done or {}) do
				if k <= Config.TOTAL_SQUARES then
					done += v
				end
			end
			if tonumber(s.story) == 1 then
				done = Config.TOTAL_SQUARES
			end
			for _, v in pairs(s.up or {}) do
				ups += tonumber(v) or 0
			end
			out[i] = {
				empty = false,
				coins = s.coins or 0,
				shovel = s.shovel or 1,
				done = done,
				ups = ups,
				wins = s.wins or 0,
				eggs = type(s.eggs) == "string" and select(2, string.gsub(s.eggs, "1", "")) or 0,
				t = s.t or 0,
			}
		else
			out[i] = { empty = true }
		end
	end
	return out
end

return SaveStore
