--!strict
-- The plan of a whole match: when each day, typhoon and drought starts. Times are seconds since Day 1.

local Config = require("../Config/Typhoon")

type RainLength = Config.RainLength
export type Typhoon = {
	number: number,
	signal: number,
	rain: RainLength,
	startsAt: number,
	endsAt: number,
}
export type Drought = { number: number, startsAt: number, endsAt: number }
export type EventKind =
	"Signs"
	| "Siren"
	| "Started"
	| "Ended"
	| "FloodGone"
	| "DroughtWarning"
	| "DroughtStarted"
	| "DroughtEnded"
-- `number` is the number of the typhoon or the drought.
export type Event = { at: number, kind: EventKind, number: number }
export type Plan = {
	typhoons: { Typhoon },
	droughts: { Drought },
	-- In the order they happen.
	events: { Event },
	-- When each day starts.
	days: { number },
	-- When the last day is over.
	endsAt: number,
}
export type DayTime = {
	-- How much of the day is over, from 0 to 1.
	share: number,
	-- How much of it goes by each second. 0 after the last day.
	speed: number,
}

local Calendar = {}

-- `random` returns a whole number from 1 to its argument.
function Calendar.shuffleRain(random: (highest: number) -> number): { RainLength }
	local rains: { RainLength } = {}
	for _, rain in { "Short", "Normal", "Long" } :: { RainLength } do
		for _ = 1, Config.rainCounts[rain] do
			table.insert(rains, rain)
		end
	end
	for index = #rains, 2, -1 do
		local other = random(index)
		rains[index], rains[other] = rains[other], rains[index]
	end

	local firstOfLast = #rains - Config.longAmongLast + 1
	for index = firstOfLast, #rains do
		if rains[index] == "Long" then
			return rains
		end
	end
	-- No long rain at the end, so all of them are earlier. Swap one of those.
	local earlier: { number } = {}
	for index = 1, firstOfLast - 1 do
		if rains[index] == "Long" then
			table.insert(earlier, index)
		end
	end
	local from = earlier[random(#earlier)]
	local to = firstOfLast - 1 + random(Config.longAmongLast)
	rains[from], rains[to] = rains[to], rains[from]
	return rains
end

-- One rain length for each typhoon. `signals` replaces the usual ones, for testing.
function Calendar.plan(rains: { RainLength }, signals: { number }?): Plan
	local typhoons: { Typhoon } = {}
	local droughts: { Drought } = {}
	local events: { Event } = {}
	local days: { number } = {}

	local typhoonOfDay: { [number]: number } = {}
	for number, rule in Config.typhoons do
		for day = rule.day, rule.day + Config.typhoonDays - 1 do
			typhoonOfDay[day] = number
		end
	end
	local now = 0
	for day = 1, Config.days do
		days[day] = now
		local number = typhoonOfDay[day]
		if number then
			now += Config.rainSeconds[rains[number]] / Config.typhoonDays
		else
			now += Config.calmDaySeconds
		end
	end

	local function add(at: number, kind: EventKind, number: number)
		table.insert(events, { at = at, kind = kind, number = number })
	end
	for number, rule in Config.typhoons do
		local startsAt = days[rule.day]
		local endsAt = startsAt + Config.rainSeconds[rains[number]]
		table.insert(typhoons, {
			number = number,
			signal = if signals then signals[number] else rule.signal,
			rain = rains[number],
			startsAt = startsAt,
			endsAt = endsAt,
		})
		-- The water of one typhoon is always gone before the signs of the next.
		add(startsAt - Config.signsBefore, "Signs", number)
		add(startsAt - Config.sirenBefore, "Siren", number)
		add(startsAt, "Started", number)
		add(endsAt, "Ended", number)
		add(endsAt + Config.flood.goneSeconds, "FloodGone", number)
	end
	for number, rule in Config.droughts do
		local startsAt = days[rule.firstDay]
		local endsAt = days[rule.lastDay + 1]
		table.insert(droughts, { number = number, startsAt = startsAt, endsAt = endsAt })
		add(startsAt - Config.droughtWarningBefore, "DroughtWarning", number)
		add(startsAt, "DroughtStarted", number)
		add(endsAt, "DroughtEnded", number)
	end

	-- At the same moment, the older one goes first.
	table.sort(events, function(a: Event, b: Event)
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.number < b.number
	end)
	return { typhoons = typhoons, droughts = droughts, events = events, days = days, endsAt = now }
end

-- 1 to 50. The last day never ends.
function Calendar.dayAt(plan: Plan, seconds: number): number
	local low, high = 1, #plan.days
	while low < high do
		local middle = math.ceil((low + high) / 2)
		if plan.days[middle] <= seconds then
			low = middle
		else
			high = middle - 1
		end
	end
	return low
end

function Calendar.dayTimeAt(plan: Plan, seconds: number): DayTime
	if seconds >= plan.endsAt then
		return { share = 1, speed = 0 }
	end
	local day = Calendar.dayAt(plan, seconds)
	local startsAt = plan.days[day]
	local length = (plan.days[day + 1] or plan.endsAt) - startsAt
	return { share = (seconds - startsAt) / length, speed = 1 / length }
end

-- The typhoon that is going on, or nil.
function Calendar.typhoonAt(plan: Plan, seconds: number): Typhoon?
	for _, typhoon in plan.typhoons do
		if seconds >= typhoon.startsAt and seconds < typhoon.endsAt then
			return typhoon
		end
	end
	return nil
end

-- The typhoon whose water is on the island, or nil.
function Calendar.floodAt(plan: Plan, seconds: number): Typhoon?
	for _, typhoon in plan.typhoons do
		if seconds >= typhoon.startsAt and seconds < typhoon.endsAt + Config.flood.goneSeconds then
			return typhoon
		end
	end
	return nil
end

-- The next one that hasn't started, or nil.
function Calendar.nextTyphoon(plan: Plan, seconds: number): Typhoon?
	for _, typhoon in plan.typhoons do
		if typhoon.startsAt > seconds then
			return typhoon
		end
	end
	return nil
end

function Calendar.droughtAt(plan: Plan, seconds: number): Drought?
	for _, drought in plan.droughts do
		if seconds >= drought.startsAt and seconds < drought.endsAt then
			return drought
		end
	end
	return nil
end

-- The next one that hasn't started, or nil.
function Calendar.nextDrought(plan: Plan, seconds: number): Drought?
	for _, drought in plan.droughts do
		if drought.startsAt > seconds then
			return drought
		end
	end
	return nil
end

return Calendar
