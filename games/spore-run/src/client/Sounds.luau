local SoundService = game:GetService("SoundService")

-- Ships with every copy of Roblox. Played at different speeds, it makes short tunes.
local TICK = "rbxasset://sounds/volume_slider.ogg"

type Sound = { asset: string, volume: number, notes: { number } }

-- The numbered ones are from Pro Sound Effects, free for Roblox games.
-- Made for this game with games/toxic-or-tasty/audio/jingle.py. 0 until uploaded, which keeps them silent.
local QUIZ_JINGLE = 0
local QUIZ_LOOP = 0
-- Made with games/toxic-or-tasty/audio/dance.py. Until it is uploaded, the tick plays the same melody.
local DANCE = 0
local DANCE_BEAT = 0.5
-- Each note as steps above the lowest one and beats. -1 is a rest.
local MELODY = {
	{ 5, 0.5 },
	{ 5, 0.5 },
	{ 9, 1 },
	{ 7, 0.5 },
	{ 7, 0.5 },
	{ 12, 1 },
	{ 10, 0.5 },
	{ 9, 0.5 },
	{ 7, 0.5 },
	{ 5, 0.5 },
	{ 4, 1 },
	{ 0, 1 },
	{ 5, 0.5 },
	{ 5, 0.5 },
	{ 9, 1 },
	{ 12, 0.5 },
	{ 12, 0.5 },
	{ 17, 1 },
	{ 16, 0.5 },
	{ 14, 0.5 },
	{ 12, 0.5 },
	{ 10, 0.5 },
	{ 12, 2 },
	{ 14, 0.5 },
	{ -1, 0.5 },
	{ 14, 0.5 },
	{ 17, 0.5 },
	{ 12, 0.5 },
	{ -1, 0.5 },
	{ 12, 0.5 },
	{ 9, 0.5 },
	{ 10, 0.5 },
	{ -1, 0.5 },
	{ 10, 0.5 },
	{ 14, 0.5 },
	{ 9, 1 },
	{ 5, 1 },
	{ 7, 0.5 },
	{ 9, 0.5 },
	{ 10, 0.5 },
	{ 11, 0.5 },
	{ 12, 1 },
	{ 4, 1 },
	{ 5, 1 },
	{ 12, 1 },
	{ 5, 1 },
}

local SOUNDS: { [string]: Sound } = {
	click = { asset = TICK, volume = 0.3, notes = { 1.4 } },
	good = { asset = TICK, volume = 0.6, notes = { 1, 1.26, 1.5 } },
	bad = { asset = TICK, volume = 0.6, notes = { 0.75, 0.56 } },
	plain = { asset = TICK, volume = 0.35, notes = { 1 } },
	announce = { asset = TICK, volume = 0.4, notes = { 1, 1.5 } },
	rare = { asset = TICK, volume = 0.7, notes = { 1, 1.26, 1.5, 2 } },
	secret = { asset = TICK, volume = 0.8, notes = { 2, 1.5, 1.26, 1, 1.26, 1.5, 2, 2.5 } },
	pull = { asset = "rbxassetid://9114518070", volume = 0.5, notes = { 1.3 } },
	run = { asset = TICK, volume = 0.9, notes = { 2, 1.5, 2, 1.5, 2, 1.5 } },
	poison = { asset = "rbxassetid://9117645587", volume = 0.7, notes = { 0.6 } },
	drink = { asset = "rbxassetid://9117645587", volume = 0.7, notes = { 1.1 } },
	brew = { asset = "rbxassetid://9120311134", volume = 0.8, notes = { 0.9 } },
	coins = { asset = "rbxassetid://9113760542", volume = 0.6, notes = { 1.5, 1.8 } },
	quizJingle = { asset = `rbxassetid://{QUIZ_JINGLE}`, volume = 0.6, notes = { 1 } },
}
local BIRDS = "rbxassetid://9112802617"
local NOTE_GAP = 0.11
local SILENT = "rbxassetid://0"
-- Longer than the longest sound, the 22-second jingle.
local MOST_SECONDS = 30

local Sounds = {}

local output: AudioDeviceOutput
local quizLoop: AudioPlayer? = nil

local function newPlayer(asset: string, volume: number): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Volume = volume
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	player.Parent = SoundService
	return player
end

local function playOnce(asset: string, volume: number, speed: number)
	local player = newPlayer(asset, volume)
	player.PlaybackSpeed = speed
	player.Ended:Once(function()
		player:Destroy()
	end)
	player:Play()
	-- In case the file never loads and Ended never fires.
	task.delay(MOST_SECONDS, player.Destroy, player)
end

function Sounds.playDance()
	if DANCE ~= 0 then
		playOnce(`rbxassetid://{DANCE}`, 0.5, 1)
		return
	end
	local at = 0
	for _, note in MELODY do
		if note[1] >= 0 then
			task.delay(at * DANCE_BEAT, playOnce, TICK, 0.5, 0.8 * 2 ^ (note[1] / 12))
		end
		at += note[2]
	end
end

function Sounds.play(name: string)
	local sound = SOUNDS[name]
	if not sound or sound.asset == SILENT then
		return
	end
	for index, speed in sound.notes do
		task.delay((index - 1) * NOTE_GAP, function()
			playOnce(sound.asset, sound.volume, speed)
		end)
	end
end

function Sounds.playQuizMusic(isOn: boolean)
	if quizLoop and quizLoop.IsPlaying ~= isOn then
		if isOn then
			quizLoop:Play()
		else
			quizLoop:Stop()
		end
	end
end

function Sounds.setUp()
	output = Instance.new("AudioDeviceOutput")
	output.Parent = SoundService
	local birds = newPlayer(BIRDS, 0.18)
	birds.Looping = true
	birds:Play()
	if QUIZ_LOOP ~= 0 then
		quizLoop = newPlayer(`rbxassetid://{QUIZ_LOOP}`, 0.35)
		quizLoop.Looping = true
	end
end

return Sounds
