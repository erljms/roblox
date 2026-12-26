-- Tests for src/shared/Survival/Sky.luau.

local Calendar = require("../src/shared/Typhoon/Calendar")
local NightFire = require("../src/shared/Island/NightFire")
local Sky = require("../src/shared/Survival/Sky")

local STEP = 0.001

return {
	["a day starts at sunrise, and is light for 60% of it"] = function()
		assert(Sky.hourAt(0) == 6 and not Sky.isNight(0), "not morning")
		assert(math.abs(Sky.hourAt(0.3) - 12) < 0.001, `noon is {Sky.hourAt(0.3)}`)
		assert(not Sky.isNight(0.599) and Sky.isNight(0.6), "night starts at another time")
		assert(math.abs(Sky.hourAt(0.8001) % 24) < 0.01, `midnight is {Sky.hourAt(0.8001)}`)
		assert(Sky.isNight(0.999) and Sky.hourAt(1) == 6, "night ends at another time")
	end,

	["night is from 18:00 to 6:00, also for campfires"] = function()
		for share = 0, 3, STEP do
			local hour = Sky.hourAt(share)
			assert(hour >= 0 and hour < 24, `hour {hour}`)
			assert(Sky.isNight(share) == (hour >= 18 or hour < 6), `wrong at {hour}`)
			assert(Sky.isNight(share) == NightFire.isNight(hour), `fires are wrong at {hour}`)
		end
	end,

	["it gets dark and light slowly"] = function()
		assert(Sky.daylight(12) == 1 and Sky.daylight(0) == 0, "wrong at noon or midnight")
		local before = Sky.daylight(Sky.hourAt(0))
		for share = STEP, 2, STEP do
			local now = Sky.daylight(Sky.hourAt(share))
			assert(now >= 0 and now <= 1, `daylight {now}`)
			assert(math.abs(now - before) < 0.1, `jumps at {share}`)
			before = now
		end
	end,

	["screens that only hear about a new speed show the server's hour"] = function()
		local rains =
			{ "Short", "Long", "Normal", "Short", "Long", "Normal", "Short", "Normal", "Long" }
		local plan = Calendar.plan(rains :: any)
		local sent, sentAt = Calendar.dayTimeAt(plan, 0), 0
		for second = 0, plan.endsAt + 100 do
			local time = Calendar.dayTimeAt(plan, second)
			if math.abs(time.speed - sent.speed) > 0.0001 then
				sent, sentAt = time, second
			end
			local shown = Sky.hourAt(sent.share + sent.speed * (second - sentAt))
			local apart = math.abs(shown - Sky.hourAt(time.share))
			-- Just before and just after midnight are close together.
			assert(math.min(apart, 24 - apart) < 0.001, `{apart} hours apart at {second}`)
		end
	end,

	["the test button goes to the next night or morning"] = function()
		for share = 0, 2, 0.01 do
			local later = share + Sky.untilChange(share)
			assert(later > share and later - share < 0.61, `goes {later - share} on`)
			assert(Sky.isNight(later) ~= Sky.isNight(share), `nothing changes at {share}`)
		end
	end,
}
