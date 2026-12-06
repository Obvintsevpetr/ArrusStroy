-- Новогодняя музыка (только на клиенте).
-- 1) Если в Config.MUSIC_ID указан трек — играет он.
-- 2) Иначе (или если трек не загрузился) — «Jingle Bells» на колокольчиках,
--    собранная из одного встроенного звука с разной высотой тона.
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Config = require(script.Parent.Config)

local Music = {}

local BELL_SOUND = "rbxasset://sounds/electronicpingshort.wav"
local BEAT = 0.27 -- длительность одной доли (секунды)

local C, D, E, F, G = 0, 2, 4, 5, 7

-- {нота, длительность в долях}
local MELODY = {
	{ E, 1 }, { E, 1 }, { E, 2 },
	{ E, 1 }, { E, 1 }, { E, 2 },
	{ E, 1 }, { G, 1 }, { C, 1.5 }, { D, 0.5 },
	{ E, 4 },
	{ F, 1 }, { F, 1 }, { F, 1.5 }, { F, 0.5 },
	{ F, 1 }, { E, 1 }, { E, 1 }, { E, 0.5 }, { E, 0.5 },
	{ E, 1 }, { D, 1 }, { D, 1 }, { E, 1 },
	{ D, 2 }, { G, 2 },
	{ E, 1 }, { E, 1 }, { E, 2 },
	{ E, 1 }, { E, 1 }, { E, 2 },
	{ E, 1 }, { G, 1 }, { C, 1.5 }, { D, 0.5 },
	{ E, 4 },
	{ F, 1 }, { F, 1 }, { F, 1.5 }, { F, 0.5 },
	{ F, 1 }, { E, 1 }, { E, 1 }, { E, 0.5 }, { E, 0.5 },
	{ G, 1 }, { G, 1 }, { F, 1 }, { D, 1 },
	{ C, 4 },
}
-- бас: одна нота на каждый такт (4 доли)
local BASS = { C, C, C, C, F, C, G, G, C, C, C, C, F, C, G, C }

local group: SoundGroup? = nil
local bellTemplate: Sound? = nil
local muted = false
local started = false

local function playNote(semitone: number, volume: number)
	if not bellTemplate or not group then
		return
	end
	local s = bellTemplate:Clone()
	s.PlaybackSpeed = 2 ^ (semitone / 12)
	s.Volume = volume
	s.SoundGroup = group
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 4)
end

local function startBells()
	task.spawn(function()
		while true do
			local beat = 0
			local nextBar = 0
			for _, note in ipairs(MELODY) do
				if beat >= nextBar then
					local bar = math.floor(beat / 4) + 1
					local root = BASS[bar]
					if root then
						playNote(root - 12, 0.45)
						playNote(root - 5, 0.18) -- квинта для полноты звучания
					end
					nextBar += 4
				end
				playNote(note[1], 0.7)
				-- лёгкое «эхо» октавой выше на длинных нотах
				if note[2] >= 2 then
					task.delay(BEAT * 0.5, playNote, note[1] + 12, 0.15)
				end
				task.wait(note[2] * BEAT)
				beat += note[2]
			end
			task.wait(BEAT * 4)
		end
	end)
end

function Music.start()
	if started then
		return
	end
	started = true

	local g = Instance.new("SoundGroup")
	g.Name = "Music"
	g.Volume = Config.MUSIC_VOLUME
	g.Parent = SoundService
	group = g

	local reverb = Instance.new("ReverbSoundEffect")
	reverb.DecayTime = 2.2
	reverb.WetLevel = -4
	reverb.DryLevel = 0
	reverb.Parent = g

	local bell = Instance.new("Sound")
	bell.Name = "Bell"
	bell.SoundId = BELL_SOUND
	bell.Parent = script
	bellTemplate = bell

	if Config.MUSIC_ID ~= "" then
		local track = Instance.new("Sound")
		track.Name = "NewYearTrack"
		track.SoundId = Config.MUSIC_ID
		track.Looped = true
		track.Volume = 1
		track.SoundGroup = g
		track.Parent = SoundService
		track:Play()
		task.delay(8, function()
			if not track.IsLoaded or track.TimeLength == 0 then
				warn("[Music] Трек " .. Config.MUSIC_ID .. " не загрузился — включаю колокольчики")
				track:Destroy()
				startBells()
			end
		end)
	else
		startBells()
	end
end

function Music.setMuted(value: boolean)
	muted = value
	if group then
		group.Volume = muted and 0 or Config.MUSIC_VOLUME
	end
end

function Music.isMuted(): boolean
	return muted
end

-- Короткий радостный перезвон (продажа, покупка, победа).
function Music.chime(high: boolean?)
	local base = high and 12 or 7
	task.spawn(function()
		for _, n in ipairs({ 0, 4, 7, 12 }) do
			if bellTemplate then
				local s = bellTemplate:Clone()
				s.PlaybackSpeed = 2 ^ ((n + base) / 12)
				s.Volume = 0.5
				s.Parent = SoundService
				s:Play()
				Debris:AddItem(s, 3)
			end
			task.wait(0.07)
		end
	end)
end

return Music
