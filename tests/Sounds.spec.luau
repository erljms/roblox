--!strict
-- Tests for which sounds are heard where and when.

local Config = require("../src/shared/Config/Sounds")
local Resources = require("../src/shared/Config/Resources")
local SoundLevels = require("../src/shared/Sounds/SoundLevels")
local Typhoon = require("../src/shared/Config/Typhoon")

local function at(changes: { [string]: any }): SoundLevels.Levels
	local here: { [string]: any } = {
		inland = 300,
		y = 10,
		hour = 12,
		storm = 0,
		rain = 0,
		isOutside = true,
		isInCave = false,
	}
	for name, value in changes do
		here[name] = value
	end
	return SoundLevels.at(here :: any)
end

return {
	["birds by day and insects at night"] = function()
		assert(at({}).Birds == 1 and at({}).Night == 0)
		assert(at({ hour = 0 }).Birds == 0 and at({ hour = 0 }).Night == 1)
	end,

	["animals are silent at the first signs of a typhoon"] = function()
		local storm = Typhoon.look.storm.Signs
		assert(at({ storm = storm }).Birds == 0)
		assert(at({ storm = storm, hour = 0 }).Night == 0)
	end,

	["waves are for the beach"] = function()
		assert(at({ inland = 300 }).Waves == 0)
		assert(at({ inland = 5 }).Waves > at({ inland = 100 }).Waves)
		assert(at({ inland = -50 }).Waves > 0 and at({ inland = -50 }).Birds == 0)
		assert(at({ inland = 5, storm = 1 }).Waves > at({ inland = 5 }).Waves)
	end,

	["rain drums on a roof and is softer inside"] = function()
		local outside = at({ rain = 1 })
		local inside = at({ rain = 1, isOutside = false })
		assert(outside.Rain == 1 and outside.RainOnRoof == 0)
		assert(inside.Rain < outside.Rain and inside.RainOnRoof == 1)
		assert(at({ isOutside = false }).RainOnRoof == 0)
	end,

	["the cave shuts everything else out"] = function()
		local cave = at({ isInCave = true, isOutside = false, inland = 5, rain = 1 })
		assert(cave.Cave == 1 and cave.Waves == 0 and cave.Birds == 0 and cave.RainOnRoof == 0)
		assert(cave.Rain < 0.2)
	end,

	["levels stay between 0 and 1, and change without jumps"] = function()
		for inland = -100, 400, 50 do
			for hour = 0, 24, 3 do
				for storm = 0, 1, 0.25 do
					local levels = at({ inland = inland, hour = hour, storm = storm, y = inland })
					for name, level in levels :: any do
						assert(level >= 0 and level <= 1, name)
					end
				end
			end
		end
		assert(SoundLevels.ease(0, 1, 0.1) < 0.1)
		assert(SoundLevels.ease(0, 1, 100) == 1 and SoundLevels.ease(1, 0, 100) == 0)
	end,

	["thunder comes after the flash"] = function()
		local near, far = Typhoon.look.boltDistance[1], Typhoon.look.boltDistance[2]
		assert(SoundLevels.thunderDelay(near) > 0.5)
		assert(SoundLevels.thunderDelay(far) < 3)
	end,

	["every sound can be played"] = function()
		for name in at({}) :: any do
			assert(Config.clips[name], `no sound for {name}`)
		end
		local used =
			{ "River", "Waterfall", "Fire", "Pickup", "Build", "Break", "Thunder", "Rumble" }
		for _, name in { "Landslide", "BirdsFlee", "Splash", "Bats", "WaveLands", "Bell" } do
			table.insert(used, name)
		end
		for kind in Resources.spots do
			assert(Config.hits[kind], `{kind} is silent`)
			table.insert(used, Config.hits[kind])
		end
		for _, name in used do
			assert(Config.clips[name], `no sound for {name}`)
		end
		for name, clip in Config.clips do
			assert(#clip.ids > 0, `{name} has no id`)
			assert(clip.volume > 0 and clip.volume <= 2, name)
			assert(clip.speed[1] > 0 and clip.speed[1] <= clip.speed[2], name)
		end
	end,
}
