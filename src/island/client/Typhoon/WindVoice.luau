--!strict
-- The sound of the wind. It swells before a typhoon until the siren, roars during it, and is quieter indoors.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Beach"))
local WindSound = require(Shared:WaitForChild("Typhoon"):WaitForChild("WindSound"))
local Outside = require(script.Parent:WaitForChild("Outside"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local WindVoice = {}

-- Comes with every Roblox client: the air that rushes past someone who falls. Free for every game to use.
local SOUND = "rbxasset://sounds/action_falling.ogg"
-- Two copies play half a round apart, so nobody hears where the sound starts again.
local VOICES = 2
-- How quickly it changes at a door, per second.
local DOOR_SPEED = 3

local rule = Config.wind

local function makeVoice(index: number): Sound
	local voice = Instance.new("Sound")
	voice.Name = `Wind{index}`
	voice.SoundId = SOUND
	voice.Looped = true
	voice.Volume = 0
	-- Takes away the sharp hiss, so it sounds further away and bigger.
	local softer = Instance.new("EqualizerSoundEffect")
	softer.HighGain = -10
	softer.MidGain = -2
	softer.LowGain = 4
	softer.Parent = voice
	voice.Parent = SoundService
	return voice
end

function WindVoice.start()
	local voices: { Sound } = {}
	for index = 1, VOICES do
		voices[index] = makeVoice(index)
	end
	local loudness, open = 0, 1
	RunService.Heartbeat:Connect(function(delta)
		loudness = WindSound.next(loudness, Weather.state(), Weather.signal(), delta)
		if loudness <= 0 then
			for _, voice in voices do
				if voice.IsPlaying then
					voice:Stop()
				end
			end
			return
		end
		local goal = if Outside.isCamera() then 1 else rule.indoors
		open += (goal - open) * (1 - math.exp(-delta * DOOR_SPEED))
		local gust = WindSound.gust(Workspace:GetServerTimeNow())
		for index, voice in voices do
			voice.Volume = rule.volume * loudness * open * gust / VOICES
			voice.PlaybackSpeed = WindSound.pitch(loudness)
			-- Not before it has loaded, because its length is 0 until then.
			if voice.IsLoaded and not voice.IsPlaying then
				voice:Play()
				voice.TimePosition = voice.TimeLength * (index - 1) / VOICES
			end
		end
	end)
end

return WindVoice
