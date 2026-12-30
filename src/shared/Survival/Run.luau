--!strict
-- One player's run through a match: alive, knocked down, or out for good. Everyone has one life. Plain rules, so
-- the tests can check them. All times are in seconds, from any clock that keeps going.

local Config = require("../Config/Survival")

export type State = "Alive" | "Down" | "Out"
export type Calendar = { isTyphoon: boolean, isLastWeek: boolean }
export type Run = {
	state: State,
	-- When being down ends. Nil while not down.
	endsAt: number?,
	-- During last-week typhoons, in total.
	secondsAway: number,
}

local Run = {}

-- `secondsAway` is for someone who comes for the first time while the match is already going.
function Run.new(secondsAway: number?): Run
	return { state = "Alive", endsAt = nil, secondsAway = secondsAway or 0 }
end

function Run.knockDown(run: Run, now: number)
	if run.state == "Alive" then
		run.state = "Down"
		run.endsAt = now + Config.downSeconds
	end
end

-- False when they aren't down.
function Run.helpUp(run: Run): boolean
	if run.state ~= "Down" then
		return false
	end
	run.state = "Alive"
	run.endsAt = nil
	return true
end

-- Nobody comes back from this.
function Run.die(run: Run)
	run.state = "Out"
	run.endsAt = nil
end

-- True when nobody helped a knocked-down player in time.
function Run.isTimeUp(run: Run, now: number): boolean
	return run.endsAt ~= nil and now >= run.endsAt
end

function Run.countsAway(calendar: Calendar): boolean
	return calendar.isTyphoon and calendar.isLastWeek
end

-- They have been away too long, so they can't win any more.
function Run.isGone(run: Run): boolean
	return run.secondsAway > Config.mostAwaySeconds
end

-- Call this while a player who left hasn't come back. True when they have been away too long.
function Run.away(run: Run, seconds: number, calendar: Calendar): boolean
	if not Run.countsAway(calendar) then
		return false
	end
	run.secondsAway += seconds
	return Run.isGone(run)
end

return Run
