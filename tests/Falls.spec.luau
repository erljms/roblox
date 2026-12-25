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
		Falls.step(fall, 36, TICK, false)
		assert(Falls.step(fall, 20, TICK, false) == 0, "hurt in the air")
		assert(Falls.step(fall, 0, TICK, false) == 0, "hurt in the air")
		assert(Falls.step(fall, 0, TICK, false) == 50, "wrong damage")
		assert(Falls.step(fall, 0, TICK, false) == 0, "hurt twice")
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
}
