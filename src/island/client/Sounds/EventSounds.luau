--!strict
-- Short sounds for what happens on the island by itself: thunder, landslides, and animals that move.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))
local SoundLevels = require(Shared:WaitForChild("Sounds"):WaitForChild("SoundLevels"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local ClientFolder = script.Parent.Parent
local Lightning = require(ClientFolder:WaitForChild("Typhoon"):WaitForChild("Lightning"))
local Voices = require(script.Parent:WaitForChild("Voices"))

local EventSounds = {}

local LIFE_WAIT = 20
-- What Life/LifeEvents calls them, and which sound each one makes.
local LIFE = {
	birdsFled = "BirdsFlee",
	fishSplashed = "Splash",
	batsFled = "Bats",
	waveLanded = "WaveLands",
} :: { [string]: string }

local function followLife()
	local folder = ClientFolder:WaitForChild("Island"):WaitForChild("Life", LIFE_WAIT)
	local events = folder and folder:WaitForChild("LifeEvents", LIFE_WAIT)
	if events == nil then
		return
	end
	-- The type checker can't follow a file that may be missing.
	local signals = (require :: any)(events) :: { [string]: Signal.Signal<Vector3> }
	for name, sound in LIFE do
		signals[name]:connect(function(at)
			Voices.play(sound, at)
		end)
	end
end

local function followSlides()
	Remotes.get(Messages.landslide).OnClientEvent
		:Connect(function(middle: Vector3, _reach: number, seconds: number)
			-- First the rumble that warns, and then the slide itself.
			Voices.play("Rumble", middle)
			task.wait(seconds)
			Voices.play("Landslide", middle)
		end)
end

function EventSounds.start()
	Lightning.struck:connect(function(at)
		local camera = Workspace.CurrentCamera
		local distance = if camera then (camera.CFrame.Position - at).Magnitude else 0
		task.wait(SoundLevels.thunderDelay(distance))
		Voices.play("Thunder")
	end)
	task.spawn(followSlides)
	task.spawn(followLife)
end

return EventSounds
