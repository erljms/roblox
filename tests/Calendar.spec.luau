-- Tests for src/shared/Typhoon/Calendar.luau: every match follows the timeline of the design.

local Calendar = require("../src/shared/Typhoon/Calendar")
local Config = require("../src/shared/Config/Typhoon")

local MATCHES = 1000

local function randomPlan()
	return Calendar.plan(Calendar.shuffleRain(function(highest)
		return math.random(highest)
	end))
end

return {
	["every match has 3 short, 4 normal and 3 long, with a long one in the last two"] = function()
		for _ = 1, MATCHES do
			local plan = randomPlan()
			local counts = { Short = 0, Normal = 0, Long = 0 }
			for _, typhoon in plan.typhoons do
				counts[typhoon.rain] += 1
			end
			assert(counts.Short == 3 and counts.Normal == 4 and counts.Long == 3, "wrong amounts")
			assert(
				plan.typhoons[9].rain == "Long" or plan.typhoons[10].rain == "Long",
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
		for number = 1, 10 do
			assert(seen[number], `typhoon {number} never has long rain`)
		end
	end,

	["typhoons start on their days with their signals"] = function()
		local plan = randomPlan()
		local days = { 30, 63, 96, 129, 162, 195, 228, 261, 294, 299 }
		local signals = { 1, 1, 2, 2, 3, 3, 4, 4, 5, 5 }
		for number, typhoon in plan.typhoons do
			assert(Calendar.dayAt(plan, typhoon.startsAt) == days[number], `wrong day {number}`)
			assert(Calendar.dayAt(plan, typhoon.startsAt - 1) == days[number] - 1, "too late")
			assert(typhoon.signal == signals[number], `wrong signal {number}`)
			assert(Calendar.dayAt(plan, typhoon.endsAt - 1) == days[number] + 1, "not two days")
		end
	end,

	["a match takes about 2 hours and ends on Day 300"] = function()
		for _ = 1, 20 do
			local plan = randomPlan()
			local last = plan.typhoons[10]
			assert(math.abs(last.endsAt / 60 - 121.5) < 0.1, `it takes {last.endsAt / 60} minutes`)
			assert(Calendar.dayAt(plan, last.endsAt - 1) == 300, "it doesn't end on Day 300")
			assert(Calendar.dayAt(plan, last.endsAt + 1000) == 300, "there is a Day 301")
		end
	end,

	["droughts come on their days, on dry houses, and end before the next siren"] = function()
		for _ = 1, 100 do
			local plan = randomPlan()
			for number, days in { { 113, 122 }, { 212, 221 } } do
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
		assert(#plan.events == 10 * 5 + 2 * 3, "wrong number of events")
		for number = 1, 10 do
			assert(seen[`Siren{number}`] == plan.typhoons[number].startsAt - 60, "wrong siren")
			assert(seen[`Signs{number}`] < seen[`Siren{number}`], "signs after the siren")
		end
		assert(plan.events[1].at > 0, "something happens before Day 1")
	end,

	["the flood of typhoon 9 is gone before the siren of typhoon 10"] = function()
		local plan = randomPlan()
		local goneIndex, sirenIndex = 0, 0
		for index, event in plan.events do
			if event.kind == "FloodGone" and event.number == 9 then
				goneIndex = index
			elseif event.kind == "Siren" and event.number == 10 then
				sirenIndex = index
			end
		end
		assert(goneIndex < sirenIndex, "the siren comes first")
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
		assert(Calendar.nextTyphoon(plan, plan.typhoons[10].startsAt) == nil, "there is an 11th")
		assert(
			Calendar.droughtAt(plan, plan.droughts[2].startsAt) == plan.droughts[2],
			"no drought"
		)
		assert(Calendar.droughtAt(plan, plan.droughts[2].endsAt) == nil, "drought stays")
	end,

	["other signals can be tested"] = function()
		local rains = table.create(10, "Short") :: any
		local plan = Calendar.plan(rains, table.create(10, 5))
		assert(plan.typhoons[1].signal == 5, "the signal wasn't used")
	end,
}
