--!strict
-- Lets the lost dog bark out loud, at the same moments as its mouth opens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bark = require(Shared:WaitForChild("Config"):WaitForChild("LostDog")).bark
local Rules = Shared:WaitForChild("Island")
local CampLife = require(Rules:WaitForChild("CampLife"))
local DogFace = require(Rules:WaitForChild("DogFace"))

local DogVoice = {}

local random = Random.new()
local spot: Attachment? = nil
local sounds: { Sound } = {}
local wasBarking = false

local function makeSounds(): Attachment
	-- On the terrain, because that is always there.
	local place = Instance.new("Attachment")
	place.Name = "LostDogVoice"
	place.Parent = Workspace.Terrain
	for _, id in Bark.ids do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{id}`
		sound.Volume = Bark.volume
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = Bark.near
		sound.RollOffMaxDistance = Bark.reach
		sound.Parent = place
		table.insert(sounds, sound)
	end
	return place
end

-- Call this in every frame. `state` is nil while there is no lost dog.
function DogVoice.update(state: CampLife.State?, at: Vector3)
	local isBarking = state ~= nil and DogFace.isBarking(state)
	if isBarking and not wasBarking then
		local place = spot or makeSounds()
		spot = place
		place.WorldPosition = at
		local sound = sounds[random:NextInteger(1, #sounds)]
		sound.PlaybackSpeed = random:NextNumber(Bark.speed[1], Bark.speed[2])
		sound:Play()
	end
	wasBarking = isBarking
end

return DogVoice
