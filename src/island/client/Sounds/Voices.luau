--!strict
-- Makes and plays the sounds from Config/Sounds. Everything that makes a noise in this folder goes through here.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Sounds"))

local Voices = {}

-- In case a sound never loads, and so never ends.
local LONGEST = 30

local random = Random.new()
local playing = 0

local function make(clip: Config.Clip): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{clip.ids[random:NextInteger(1, #clip.ids)]}`
	sound.Volume = clip.volume
	sound.PlaybackSpeed = random:NextNumber(clip.speed[1], clip.speed[2])
	if clip.reach then
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = clip.reach * Config.fullShare
		sound.RollOffMaxDistance = clip.reach
	end
	return sound
end

-- A place in the world. On the terrain, because that is always there and parts far away may not be.
function Voices.spot(name: string, at: Vector3): Attachment
	local spot = Instance.new("Attachment")
	spot.Name = name
	spot.Parent = Workspace.Terrain
	spot.WorldPosition = at
	return spot
end

-- A silent sound that repeats. Without a spot it is heard everywhere.
function Voices.loop(name: string, spot: Attachment?): Sound
	local sound = make(Config.clips[name])
	sound.Name = name
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = spot or SoundService
	return sound
end

-- `level` goes from 0 to 1. A sound that nobody hears stops, so it costs nothing.
function Voices.setLevel(sound: Sound, level: number)
	sound.Volume = Config.clips[sound.Name].volume * level
	if level <= 0 then
		if sound.IsPlaying then
			sound:Stop()
		end
	elseif not sound.IsPlaying then
		sound:Play()
	end
end

-- Plays once, at a place or everywhere.
function Voices.play(name: string, at: Vector3?)
	local clip = Config.clips[name]
	if playing >= Config.mostAtOnce then
		return
	end
	local spot: Attachment? = nil
	if at then
		local camera = Workspace.CurrentCamera
		local reach = clip.reach or math.huge
		if camera == nil or (camera.CFrame.Position - at).Magnitude > reach then
			return
		end
		spot = Voices.spot(name, at)
	end
	local sound = make(clip)
	sound.Name = name
	sound.Parent = spot or SoundService
	playing += 1
	-- Also when Debris removes it.
	sound.Destroying:Once(function()
		playing -= 1
	end)
	local whole: Instance = spot or sound
	sound.Ended:Once(function()
		whole:Destroy()
	end)
	Debris:AddItem(whole, LONGEST)
	sound:Play()
end

return Voices
