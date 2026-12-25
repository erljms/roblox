-- Tests for src/shared/Survival/Falls.luau.

local Falls = require("../src/shared/Survival/Falls")

local TICK = 0.1
local GRAVITY = 196.2

-- Drops from `height` like in the game, and looks at it 10 times a second. `offset` is how long after the
-- start of the fall the first look is.
local function drop(height: number, offset: number, isWater: boolean?): number
	local fall = Falls.new(height)
	local taken = Falls.step(fall, height, TICK, false)
	local time = offset
	for _ = 1, 100 do
		local y = math.max(height - GRAVITY * time * time / 2, 0)
		taken += Falls.step(fall, y, TICK, y == 0 and isWater == true)
		time += TICK
	end
	return taken
end

return {
	["the first 16 studs are free"] = function()
		for offset = 0, 0.09, 0.01 do
			assert(drop(16, offset) == 0, `offset {offset} takes {drop(16, offset)}`)
		end
	end,

	["higher falls hurt more"] = function()
		for offset = 0, 0.09, 0.01 do
			-- The server looks only now and then, which may take up to 2 studs off.
			local taken = drop(36, offset)
			assert(taken > 44 and taken <= 50.01, `36 studs take {taken}`)
			assert(drop(60, offset) >= 100, `60 studs take {drop(60, offset)}`)
		end
	end,

	["the height counts from where the fall began"] = function()
		local fall = Falls.new(36)
		-- As fast as gravity pulls, seen every 0.2 seconds.
		for _, y in { 36, 32, 20, 0 } do
			assert(Falls.step(fall, y, 0.2, false) == 0, "hurt in the air")
		end
		assert(Falls.step(fall, 0, 0.2, false) == 0, "hurt before it's sure")
		assert(Falls.step(fall, 0, 0.2, false) == 50, "wrong damage")
		assert(Falls.step(fall, 0, 0.2, false) == 0, "hurt twice")
	end,

	["walking down a long slope or a ladder is no fall"] = function()
		local fall = Falls.new(100)
		local y = 100
		while y > 0 do
			y -= 16 * TICK
			assert(Falls.step(fall, y, TICK, false) == 0, "hurt on the way")
		end
		-- A small hop at the bottom doesn't count the whole slope.
		Falls.step(fall, y - 4, TICK, false)
		assert(Falls.step(fall, y - 4, TICK, false) == 0, "the slope counted")
	end,

	["water catches a fall"] = function()
		assert(drop(80, 0, true) == 0, "hurt by water")
	end,

	["being moved by the game is no fall"] = function()
		local fall = Falls.new(100)
		Falls.step(fall, 80, TICK, false)
		Falls.reset(fall, 3)
		assert(Falls.step(fall, 3, TICK, false) == 0, "hurt by a move")
	end,

	["jumping far down in an instant isn't a fall either"] = function()
		-- The buttons for testing move players this way, and the server isn't told.
		local fall = Falls.new(240)
		Falls.step(fall, 240, TICK, false)
		assert(Falls.step(fall, 6, TICK, false) == 0, "hurt at once")
		assert(Falls.step(fall, 6, TICK, false) == 0, "hurt by a move")
	end,

	["being moved down over a few looks isn't a fall"] = function()
		-- The server sees a jump to another place as a very fast slide. The jump ends a bit above the ground, and
		-- the player may then slide down a slope.
		-- A shorter jump in many looks is as slow as a real fall, and can't be told apart.
		for _, case in { { 30, 2 }, { 67, 4 }, { 230, 4 } } do
			local height, mostLooks = case[1], case[2]
			for looks = 1, mostLooks do
				local fall = Falls.new(height)
				local taken = Falls.step(fall, height, TICK, false)
				for look = 1, looks do
					taken += Falls.step(fall, height * (1 - look / looks), TICK, false)
				end
				for _, y in { -1, -4, -6, -8, -10, -12, -12 } do
					taken += Falls.step(fall, y, TICK, false)
				end
				assert(taken == 0, `{height} studs in {looks} looks take {taken}`)
			end
		end
	end,

	["a real fall counts when the server sees two parts of it at once"] = function()
		for stuck = 0.2, 0.6, TICK do
			local fall = Falls.new(60)
			local taken, seen = Falls.step(fall, 60, TICK, false), 60
			for time = TICK, 2, TICK do
				-- Nothing arrives at this moment, and the next look shows it all.
				if math.abs(time - stuck) > 0.01 then
					seen = math.max(60 - GRAVITY * time * time / 2, 0)
				end
				taken += Falls.step(fall, seen, TICK, false)
			end
			assert(taken > 60, `stuck at {stuck} takes {taken}`)
		end
	end,

	["a real fall still counts when the server sees part of it late"] = function()
		for _, height in { 20, 36, 60 } do
			local fall = Falls.new(height)
			local taken = Falls.step(fall, height, TICK, false)
			-- The first 0.15 seconds are missing.
			for time = 0.15, 2, TICK do
				local y = math.max(height - GRAVITY * time * time / 2, 0)
				taken += Falls.step(fall, y, TICK, false)
			end
			assert(taken > 0, `{height} studs take nothing`)
		end
	end,
}
