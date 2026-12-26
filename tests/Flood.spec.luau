-- Tests for src/shared/Typhoon/Flood.luau: the depths in the design's table.

local Building = require("../src/shared/Config/Building")
local Cave = require("../src/shared/Island/Cave")
local Config = require("../src/shared/Config/Typhoon")
local Flood = require("../src/shared/Typhoon/Flood")
local Island = require("../src/shared/Config/Island")

local GROUND = 6
local DEPTHS = { Ankle = 0.7, Knee = 2.2, Waist = 3, Chest = 4, OverHead = 7, Roof = 14 }
local TABLE = {
	{ Short = "Ankle", Normal = "Knee", Long = "Chest" },
	{ Short = "Knee", Normal = "Waist", Long = "Chest" },
	{ Short = "Knee", Normal = "Chest", Long = "OverHead" },
	{ Short = "Waist", Normal = "OverHead", Long = "Roof" },
	{ Short = "Chest", Normal = "OverHead", Long = "Roof" },
}

local function typhoon(signal: number, rain: string): any
	return {
		number = 1,
		signal = signal,
		rain = rain,
		startsAt = 100,
		endsAt = 100 + Config.rainSeconds[rain :: any],
	}
end

return {
	["every signal and rain length gives the depth in the design"] = function()
		for signal, row in TABLE do
			for rain, name in row do
				local storm = typhoon(signal, rain)
				local depth = Flood.depth(Flood.levelAt(storm, storm.endsAt), GROUND)
				assert(math.abs(depth - DEPTHS[name]) < 0.001, `{signal} {rain} is {depth}`)
			end
		end
	end,

	["it only rises while it rains, then goes down, and never jumps"] = function()
		for signal = 1, 5 do
			for _, rain in { "Short", "Normal", "Long" } do
				local storm = typhoon(signal, rain)
				local last = Island.seaLevel
				for seconds = storm.startsAt, storm.endsAt + 119 do
					local level = Flood.levelAt(storm, seconds)
					assert(level, "no water")
					assert(level.y <= Island.maxFloodY, "higher than the hills allow")
					assert(math.abs(level.y - last) < 0.5, "it jumps")
					assert(level.speed > 0 == (seconds < storm.endsAt), "wrong direction")
					last = level.y
				end
				assert(last < 1, "the water doesn't reach the sea")
				assert(Flood.levelAt(storm, storm.endsAt + 120) == nil, "it stays")
				assert(Flood.levelAt(storm, storm.startsAt - 1) == nil, "it comes too early")
			end
		end
	end,

	["the speed leads to the next height"] = function()
		local storm = typhoon(3, "Long")
		for _, seconds in { 101, 150, 300, 470, 560 } do
			local now = Flood.levelAt(storm, seconds)
			local later = Flood.levelAt(storm, seconds + 1)
			assert(now and later and math.abs(now.y + now.speed - later.y) < 0.001, "wrong speed")
		end
	end,

	["a low house is covered, and the tallest posts stay dry"] = function()
		local storm = typhoon(5, "Long")
		local level = Flood.levelAt(storm, storm.endsAt)
		local lowRoof = GROUND + Building.wallHeight + Building.floorThickness + Building.roofRise
		assert(level and level.y >= lowRoof, "the roof sticks out")
		local lifted = GROUND + Building.lifts[#Building.lifts]
		assert(Flood.depth(level, lifted) == 0, "the highest floor is wet")
	end,

	["water reaches every part of the cave, from floor to ceiling"] = function()
		local storm = typhoon(1, "Short")
		local full = Flood.caveLevelAt(storm, storm.startsAt + Config.cave.fillSeconds)
		local empty = Flood.caveLevelAt(storm, storm.startsAt)
		assert(full and empty, "no water in the cave")
		local found = 0
		for x = -300, -60, 6 do
			for z = -320, -200, 6 do
				for y = 90, 150, 2 do
					if Cave.contains(x, y, z) then
						found += 1
						assert(Flood.depth(full, y) > 0, `dry at {x}, {y}, {z}`)
						assert(Flood.depth(empty, y) == 0, `wet too early at {x}, {y}, {z}`)
					end
				end
			end
		end
		assert(found > 1000, "didn't look at the cave")
		assert(Flood.caveLevelAt(storm, storm.endsAt + 120) == nil, "the cave stays full")
	end,
}
