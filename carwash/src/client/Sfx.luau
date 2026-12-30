-- Звуки игры: инструменты мойки, моторы и двери машин, коробки, фон города днём и ночью.
-- Все записи — из открытой библиотеки Roblox (Pro Sound Effects), мотор — SpartanXGeneral.
-- Громкость всего сразу — группа UI.master (кнопка «Звуки» в настройках).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local UI = require(script.Parent.UI)

local Sfx = {}

local player = Players.LocalPlayer

local function id(n: number): string
	return "rbxassetid://" .. n
end

local ID = {
	engine = id(100103543982989),
	door = id(9113204879),
	horn = id(9113013987),
	screech = id(9113661510),
	splat = id(9120572784),
	box = id(9113720692),
	day = id(9112742473),
	night = id(9112764040),
}

-- ---------------- инструменты в руках ----------------
local function loop(soundId: string, pitch: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Looped = true
	s.Volume = 0
	s.PlaybackSpeed = pitch
	s.SoundGroup = UI.master
	s.Parent = SoundService
	return s
end

local TOOLS: { [string]: { sound: Sound, vol: number } } = {
	hose = { sound = loop(id(9120592369), 1), vol = 0.9 },
	foam = { sound = loop(id(9120667697), 0.85), vol = 0.9 },
	brush = { sound = loop(id(9125408756), 1.15), vol = 0.18 },
	rag = { sound = loop(id(9113781869), 1.1), vol = 8 },
	wax = { sound = loop(id(9113781869), 0.85), vol = 7 },
}
local currentTool: string? = nil

-- включить звук инструмента (nil — выключить); можно звать каждый кадр
function Sfx.tool(kind: string?)
	if kind == currentTool then
		return
	end
	local old = currentTool and TOOLS[currentTool]
	currentTool = kind
	if old then
		UI.tween(old.sound, 0.15, { Volume = 0 })
		task.delay(0.2, function()
			if not currentTool or TOOLS[currentTool] ~= old then
				old.sound:Stop()
			end
		end)
	end
	local new = kind and TOOLS[kind]
	if new then
		if not new.sound.IsPlaying then
			new.sound:Play()
		end
		UI.tween(new.sound, 0.08, { Volume = new.vol })
	end
end

-- ---------------- одиночный звук в точке мира ----------------
-- length — сколько секунд играть (для длинных записей)
function Sfx.at(parent: Instance, name: string, vol: number, pitch: number?, length: number?)
	local soundId = (ID :: any)[name]
	if not soundId or not parent.Parent then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = vol
	s.PlaybackSpeed = (pitch or 1) * (0.95 + math.random() * 0.1)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 130
	s.SoundGroup = UI.master
	s.Parent = parent
	s:Play()
	if length then
		task.delay(length, function()
			if s.Parent then
				UI.tween(s, 0.25, { Volume = 0 })
			end
		end)
	end
	Debris:AddItem(s, (length or 7) + 0.5)
end

-- ---------------- мотор машины ----------------
local PITCH = { hatch = 1.15, sedan = 1, suv = 0.82, sport = 1.3, limo = 0.75 }

export type Engine = { sound: Sound, base: number, mode: string }

function Sfx.engine(root: BasePart, class: string?): Engine
	local s = Instance.new("Sound")
	s.Name = "Engine"
	s.SoundId = ID.engine
	s.Looped = true
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 9
	s.RollOffMaxDistance = 95
	s.SoundGroup = UI.master
	s.Parent = root
	local base = PITCH[class or ""] or 1
	s.PlaybackSpeed = base
	return { sound = s, base = base, mode = "off" }
end

-- mode: "off" — заглушен, "idle" — стоит, "drive" — едет, "fast" — удирает
function Sfx.setEngine(e: Engine, mode: string)
	if e.mode == mode then
		return
	end
	e.mode = mode
	if mode == "off" then
		UI.tween(e.sound, 0.5, { Volume = 0, PlaybackSpeed = e.base * 0.7 })
		task.delay(0.55, function()
			if e.mode == "off" then
				e.sound:Stop()
			end
		end)
		return
	end
	if not e.sound.IsPlaying then
		e.sound:Play()
	end
	local vol = mode == "idle" and 0.14 or mode == "drive" and 0.3 or 0.6
	local k = mode == "idle" and 1 or mode == "drive" and 1.45 or 2.1
	UI.tween(e.sound, 0.6, { Volume = vol, PlaybackSpeed = e.base * k })
end

-- ---------------- запуск: коробки и фон города ----------------
function Sfx.start()
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local up = player:GetAttribute("Carrying") ~= nil
			Sfx.at(root, "box", up and 0.5 or 0.7, up and 1.2 or 0.9, 0.7)
		end
	end)
	local day, night = loop(ID.day, 1), loop(ID.night, 1)
	day:Play()
	night:Play()
	local function mix(t: number)
		local dark = workspace:GetAttribute("Night") == true
		UI.tween(day, t, { Volume = dark and 0 or 0.16 })
		UI.tween(night, t, { Volume = dark and 0.16 or 0 })
	end
	mix(2)
	workspace:GetAttributeChangedSignal("Night"):Connect(function()
		mix(8)
	end)
end

return Sfx
