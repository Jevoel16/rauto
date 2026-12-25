local SoundService = game:GetService("SoundService")

-- Ships with every copy of Roblox. Played at different speeds, it makes short tunes.
local TICK = "rbxasset://sounds/volume_slider.ogg"

type Sound = { asset: string, volume: number, notes: { number } }

-- The numbered ones are from Pro Sound Effects, free for Roblox games.
local SOUNDS: { [string]: Sound } = {
	click = { asset = TICK, volume = 0.3, notes = { 1.4 } },
	good = { asset = TICK, volume = 0.6, notes = { 1, 1.26, 1.5 } },
	bad = { asset = TICK, volume = 0.6, notes = { 0.75, 0.56 } },
	plain = { asset = TICK, volume = 0.35, notes = { 1 } },
	announce = { asset = TICK, volume = 0.4, notes = { 1, 1.5 } },
	rare = { asset = TICK, volume = 0.7, notes = { 1, 1.26, 1.5, 2 } },
	pull = { asset = "rbxassetid://9114518070", volume = 0.5, notes = { 1.3 } },
	eat = { asset = "rbxassetid://9114518070", volume = 0.6, notes = { 2 } },
	poison = { asset = "rbxassetid://9117645587", volume = 0.7, notes = { 0.6 } },
	drink = { asset = "rbxassetid://9117645587", volume = 0.7, notes = { 1.1 } },
	brew = { asset = "rbxassetid://9120311134", volume = 0.8, notes = { 0.9 } },
	coins = { asset = "rbxassetid://9113760542", volume = 0.6, notes = { 1.5, 1.8 } },
}
local BIRDS = "rbxassetid://9112802617"
local NOTE_GAP = 0.11

local Sounds = {}

local output: AudioDeviceOutput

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

function Sounds.play(name: string)
	local sound = SOUNDS[name]
	if not sound then
		return
	end
	for index, speed in sound.notes do
		task.delay((index - 1) * NOTE_GAP, function()
			local player = newPlayer(sound.asset, sound.volume)
			player.PlaybackSpeed = speed
			player.Ended:Once(function()
				player:Destroy()
			end)
			player:Play()
			-- In case the file never loads and Ended never fires.
			task.delay(10, player.Destroy, player)
		end)
	end
end

function Sounds.setUp()
	output = Instance.new("AudioDeviceOutput")
	output.Parent = SoundService
	local birds = newPlayer(BIRDS, 0.18)
	birds.Looping = true
	birds:Play()
end

return Sounds
