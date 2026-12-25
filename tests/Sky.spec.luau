-- Tests for src/shared/Survival/Sky.luau.

local Sky = require("../src/shared/Survival/Sky")

return {
	["a match starts in the morning, with 6 minutes of day and 4 of night"] = function()
		assert(Sky.hourAt(0) == 6 and not Sky.isNight(0), "not morning")
		assert(Sky.hourAt(180) == 12, `noon is {Sky.hourAt(180)}`)
		assert(not Sky.isNight(359.9) and Sky.isNight(360.1), "night starts at another time")
		assert(math.abs(Sky.hourAt(480) % 24) < 0.001, `midnight is {Sky.hourAt(480)}`)
		assert(Sky.isNight(599.9) and not Sky.isNight(600.1), "night ends at another time")
	end,

	["night is from 18:00 to 6:00"] = function()
		for second = 0, 1800, 7 do
			local hour = Sky.hourAt(second)
			assert(hour >= 0 and hour < 24, `hour {hour}`)
			assert(Sky.isNight(second) == (hour >= 18 or hour < 6), `wrong at {hour}`)
		end
	end,

	["it gets dark and light slowly"] = function()
		assert(Sky.daylight(12) == 1 and Sky.daylight(0) == 0, "wrong at noon or midnight")
		local before = Sky.daylight(Sky.hourAt(0))
		for second = 1, 600 do
			local now = Sky.daylight(Sky.hourAt(second))
			assert(now >= 0 and now <= 1, `daylight {now}`)
			assert(math.abs(now - before) < 0.1, `jumps at {second}`)
			before = now
		end
	end,
}
