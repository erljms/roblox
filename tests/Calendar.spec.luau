-- Tests for src/shared/Typhoon/Calendar.luau: every match follows the timeline of the design.

local Calendar = require("../src/shared/Typhoon/Calendar")
local Config = require("../src/shared/Config/Typhoon")

local MATCHES = 1000
local TYPHOONS = 9
local LAST_DAY = 50

local function randomPlan()
	return Calendar.plan(Calendar.shuffleRain(function(highest)
		return math.random(highest)
	end))
end

return {
	["every match has 3 short, 3 normal and 3 long, with a long one in the last two"] = function()
		for _ = 1, MATCHES do
			local plan = randomPlan()
			local counts = { Short = 0, Normal = 0, Long = 0 }
			for _, typhoon in plan.typhoons do
				counts[typhoon.rain] += 1
			end
			assert(counts.Short == 3 and counts.Normal == 3 and counts.Long == 3, "wrong amounts")
			assert(
				plan.typhoons[8].rain == "Long" or plan.typhoons[9].rain == "Long",
				"both last typhoons are too short"
			)
		end
	end,

	["any typhoon can have long rain"] = function()
		local seen = {}
		for _ = 1, MATCHES do
			for _, typhoon in randomPlan().typhoons do
				seen[typhoon.number] = seen[typhoon.number] or typhoon.rain == "Long"
			end
		end
		for number = 1, TYPHOONS do
			assert(seen[number], `typhoon {number} never has long rain`)
		end
	end,

	["typhoons start on their days with their signals"] = function()
		local plan = randomPlan()
		assert(#plan.typhoons == TYPHOONS, `there are {#plan.typhoons}`)
		local days = { 6, 10, 14, 23, 27, 31, 35, 45, 50 }
		local signals = { 1, 1, 2, 2, 3, 3, 4, 5, 5 }
		for number, typhoon in plan.typhoons do
			assert(Calendar.dayAt(plan, typhoon.startsAt) == days[number], `wrong day {number}`)
			assert(Calendar.dayAt(plan, typhoon.startsAt - 1) == days[number] - 1, "too late")
			assert(typhoon.signal == signals[number], `wrong signal {number}`)
			assert(Calendar.dayAt(plan, typhoon.endsAt - 1) == days[number], "more than a day")
			local dayAfter = plan.days[days[number] + 1] or plan.endsAt
			assert(dayAfter == typhoon.endsAt, "the day goes on after the typhoon")
		end
	end,

	["a match takes about 2 hours and ends on Day 50"] = function()
		for _ = 1, 20 do
			local plan = randomPlan()
			local last = plan.typhoons[TYPHOONS]
			assert(math.abs(last.endsAt / 60 - 118) < 0.1, `it takes {last.endsAt / 60} minutes`)
			assert(Calendar.dayAt(plan, last.endsAt - 1) == LAST_DAY, "it ends on another day")
			assert(Calendar.dayAt(plan, last.endsAt + 1000) == LAST_DAY, "there is a Day 51")
		end
	end,

	["droughts come on their days, on dry houses, and end before the next siren"] = function()
		for _ = 1, 100 do
			local plan = randomPlan()
			for number, days in { { 18, 19 }, { 39, 40 } } do
				local drought = plan.droughts[number]
				assert(Calendar.dayAt(plan, drought.startsAt) == days[1], "wrong first day")
				assert(Calendar.dayAt(plan, drought.endsAt - 1) == days[2], "wrong last day")
				assert(Calendar.dayAt(plan, drought.endsAt) == days[2] + 1, "too long")
				for _, typhoon in plan.typhoons do
					local isDry = typhoon.endsAt + Config.flood.goneSeconds + Config.drySeconds
					assert(
						typhoon.startsAt - Config.sirenBefore >= drought.endsAt
							or isDry <= drought.startsAt,
						`drought {number} meets typhoon {typhoon.number}`
					)
				end
			end
		end
	end,

	["events come in order, each once"] = function()
		local plan = randomPlan()
		local seen = {}
		local last = -math.huge
		for _, event in plan.events do
			assert(event.at >= last, "out of order")
			last = event.at
			local key = `{event.kind}{event.number}`
			assert(not seen[key], `{key} comes twice`)
			seen[key] = event.at
		end
		assert(#plan.events == TYPHOONS * 5 + 2 * 3, "wrong number of events")
		for number = 1, TYPHOONS do
			assert(seen[`Siren{number}`] == plan.typhoons[number].startsAt - 60, "wrong siren")
			assert(seen[`Signs{number}`] < seen[`Siren{number}`], "signs after the siren")
		end
		assert(plan.events[1].at > 0, "something happens before Day 1")
	end,

	["before the next signs, the water is gone and houses are dry"] = function()
		for _ = 1, 100 do
			local plan = randomPlan()
			for number = 2, TYPHOONS do
				local before, typhoon = plan.typhoons[number - 1], plan.typhoons[number]
				local goneAt = before.endsAt + Config.flood.goneSeconds
				-- Every piece gets its turn once a round, so it can dry this much later.
				local isDry = goneAt + Config.drySeconds + Config.roundSeconds
				local signsAt = typhoon.startsAt - Config.signsBefore
				assert(isDry < signsAt, `typhoon {number} comes too soon`)
			end
		end
	end,

	["days without a typhoon take 2 minutes"] = function()
		local plan = randomPlan()
		for day, startsAt in plan.days do
			if Calendar.typhoonAt(plan, startsAt) == nil then
				assert(plan.days[day + 1] - startsAt == 120, `day {day} takes another time`)
			end
		end
	end,

	["every day goes from 0 to 1, slower in a typhoon"] = function()
		local plan = randomPlan()
		for day, startsAt in plan.days do
			local length = (plan.days[day + 1] or plan.endsAt) - startsAt
			for _, share in { 0, 0.25, 0.5, 0.999 } do
				local time = Calendar.dayTimeAt(plan, startsAt + length * share)
				assert(math.abs(time.share - share) < 0.0001, `day {day}: {time.share}`)
				assert(math.abs(time.speed * length - 1) < 0.0001, `day {day}: wrong speed`)
			end
		end
	end,

	["after the last day its time stands still"] = function()
		local plan = randomPlan()
		for _, later in { 0, 1, 10000 } do
			local time = Calendar.dayTimeAt(plan, plan.endsAt + later)
			assert(time.share == 1 and time.speed == 0, `{time.share} after {later} seconds`)
		end
	end,

	["finds the next drought"] = function()
		local plan = randomPlan()
		local first, second = plan.droughts[1], plan.droughts[2]
		assert(Calendar.nextDrought(plan, 0) == first, "wrong first one")
		assert(Calendar.nextDrought(plan, first.startsAt) == second, "wrong second one")
		assert(Calendar.nextDrought(plan, second.startsAt) == nil, "there is a third")
	end,

	["finds the typhoon, flood and drought of a moment"] = function()
		local plan = randomPlan()
		local first = plan.typhoons[1]
		assert(Calendar.typhoonAt(plan, first.startsAt - 1) == nil, "too early")
		assert(Calendar.typhoonAt(plan, first.startsAt) == first, "not started")
		assert(Calendar.typhoonAt(plan, first.endsAt) == nil, "too late")
		assert(Calendar.floodAt(plan, first.endsAt + 119) == first, "water gone too soon")
		assert(Calendar.floodAt(plan, first.endsAt + 120) == nil, "water stays")
		assert(Calendar.nextTyphoon(plan, 0) == first, "wrong next one")
		assert(Calendar.nextTyphoon(plan, first.startsAt) == plan.typhoons[2], "wrong second one")
		assert(
			Calendar.nextTyphoon(plan, plan.typhoons[TYPHOONS].startsAt) == nil,
			"there is a 10th"
		)
		assert(
			Calendar.droughtAt(plan, plan.droughts[2].startsAt) == plan.droughts[2],
			"no drought"
		)
		assert(Calendar.droughtAt(plan, plan.droughts[2].endsAt) == nil, "drought stays")
	end,

	["other signals can be tested"] = function()
		local rains = table.create(TYPHOONS, "Short") :: any
		local plan = Calendar.plan(rains, table.create(TYPHOONS, 5))
		assert(plan.typhoons[1].signal == 5, "the signal wasn't used")
	end,
}
