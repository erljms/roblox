--!strict
-- Starts all sounds on this player's device. The wind is in Typhoon/WindVoice, and the siren and the shop's bell are
-- in the Island folder.

local ActionSounds = require(script.Parent:WaitForChild("ActionSounds"))
local EventSounds = require(script.Parent:WaitForChild("EventSounds"))
local FireSounds = require(script.Parent:WaitForChild("FireSounds"))
local Surroundings = require(script.Parent:WaitForChild("Surroundings"))

Surroundings.start()
FireSounds.start()
ActionSounds.start()
EventSounds.start()
