-- Языки: игра написана по-русски, игрокам с другим языком Roblox тексты
-- автоматически подменяются на английские (интерфейс, вывески, подсказки, сообщения).
-- Словарь — в LangEN. Ключи — русские строки как в коде; %d / %s / %.1f — подстановки.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Lang = {}

local EN: { [string]: string } = require(script.Parent.LangEN)

-- ---------------- язык игрока ----------------
local RU_LOCALES = { ru = true, be = true, kk = true }

function Lang.isRu(player: Player?): boolean
	local p = player or Players.LocalPlayer
	local id = p and p.LocaleId or "ru-ru"
	return RU_LOCALES[string.lower(string.sub(id, 1, 2))] == true
end

-- ---------------- разбор шаблонов ----------------
local function hasCyrillic(s: string): boolean
	-- кириллица в UTF-8 начинается с байтов 0xD0 / 0xD1
	return string.find(s, "[\208\209]") ~= nil
end

local MAGIC = "([%^%$%(%)%.%[%]%*%+%-%?])"

type Entry = { pat: string, en: string, kinds: { string }, literal: number, endsWithText: boolean }

local exact: { [string]: string } = {}
local patterns: { Entry } = {}

-- ключ → шаблон Lua; kinds — тип каждой подстановки ("s" — текст, переводим тоже)
local function compile(key: string, en: string)
	local out, kinds, literal = {}, {}, 0
	local i = 1
	local lastWasCapture = false
	while i <= #key do
		local c = string.sub(key, i, i)
		if c == "%" then
			local spec = string.match(key, "^%%[%-%d%.]*[dsf%%]", i)
			if spec == "%%" then
				table.insert(out, "%%")
				literal += 1
				lastWasCapture = false
			elseif spec then
				local kind = string.sub(spec, -1)
				table.insert(kinds, kind)
				table.insert(out, kind == "s" and "(.-)" or kind == "d" and "(%-?%d+)" or "(%-?[%d%.]+)")
				lastWasCapture = kind == "s"
			end
			i += spec and #spec or 1
		else
			table.insert(out, (string.gsub(c, MAGIC, "%%%1")))
			literal += 1
			lastWasCapture = false
			i += 1
		end
	end
	if #kinds == 0 then
		exact[key] = en
	else
		table.insert(patterns, {
			pat = table.concat(out),
			en = en,
			kinds = kinds,
			literal = literal,
			endsWithText = lastWasCapture,
		})
	end
end

for key, en in pairs(EN) do
	compile(key, en)
end
-- сначала более длинные (конкретные) шаблоны
table.sort(patterns, function(a, b)
	return a.literal > b.literal
end)
local exactList = {}
for key in pairs(exact) do
	table.insert(exactList, key)
end
table.sort(exactList, function(a, b)
	return #a > #b
end)

local translate: (string, number?) -> string

-- подставить захваченные значения в английский шаблон
local function fill(en: string, caps: { string }, kinds: { string }, depth: number): string
	local n = 0
	return (
		string.gsub(en, "%%[%-%d%.]*[dsf%%]", function(spec)
			if spec == "%%" then
				return "%"
			end
			n += 1
			local v = caps[n] or ""
			if kinds[n] == "s" then
				v = translate(v, depth + 1)
			end
			return v
		end)
	)
end

translate = function(text: string, depth: number?): string
	local d = depth or 0
	if d > 4 or text == "" or not hasCyrillic(text) then
		return text
	end
	local hit = exact[text]
	if hit then
		return hit
	end
	-- целиком по шаблону
	for _, e in ipairs(patterns) do
		local caps = { string.match(text, "^" .. e.pat .. "$") }
		if #caps > 0 then
			return fill(e.en, caps, e.kinds, d)
		end
	end
	-- части строки: известные фразы внутри
	local out = text
	for _, e in ipairs(patterns) do
		if not hasCyrillic(out) then
			break
		end
		local onlyNumbers = not table.find(e.kinds, "s")
		if onlyNumbers then
			out = string.gsub(out, e.pat, function(...)
				return fill(e.en, { ... }, e.kinds, d)
			end)
		end
	end
	for _, key in ipairs(exactList) do
		if not hasCyrillic(out) then
			break
		end
		if #key >= 4 then
			out = string.gsub(out, (string.gsub(key, MAGIC, "%%%1")), (string.gsub(exact[key], "%%", "%%%%")))
		end
	end
	return out
end

-- Перевести строку для игрока (на клиенте — для себя).
function Lang.t(text: string, player: Player?): string
	if Lang.isRu(player) then
		return text
	end
	return translate(text)
end

-- ---------------- автоперевод интерфейса на клиенте ----------------
local watched = setmetatable({}, { __mode = "k" })

local function hookText(obj: Instance, prop: string)
	local function apply()
		local v = (obj :: any)[prop]
		if type(v) == "string" and hasCyrillic(v) then
			local tr = translate(v)
			if tr ~= v then
				(obj :: any)[prop] = tr
			end
		end
	end
	apply()
	obj:GetPropertyChangedSignal(prop):Connect(apply)
end

local function watch(obj: Instance)
	if watched[obj] then
		return
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then
		watched[obj] = true
		hookText(obj, "Text")
	elseif obj:IsA("ProximityPrompt") then
		watched[obj] = true
		hookText(obj, "ActionText")
		hookText(obj, "ObjectText")
	end
end

local started = false
function Lang.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	if Lang.isRu() then
		return
	end
	local function cover(root: Instance)
		for _, d in ipairs(root:GetDescendants()) do
			watch(d)
		end
		root.DescendantAdded:Connect(watch)
	end
	cover(Players.LocalPlayer:WaitForChild("PlayerGui"))
	cover(workspace)
end

return Lang
