--!strict
-- One player's lives in a match: alive, knocked down, dead, or out for good. Plain rules, so the tests can check
-- them. All times are in seconds, from any clock that keeps going.

local Config = require("../Config/Survival")

export type State = "Alive" | "Down" | "Dead" | "Out"
export type Calendar = { isTyphoon: boolean, isLastWeek: boolean }
export type Run = {
	state: State,
	lives: number,
	-- When being down, or waiting to come back, ends. Nil when that isn't known yet.
	endsAt: number?,
	waitsForTyphoon: boolean,
	-- During last-week typhoons, in total.
	secondsAway: number,
}

local Run = {}

function Run.new(): Run
	return {
		state = "Alive",
		lives = Config.lives,
		endsAt = nil,
		waitsForTyphoon = false,
		secondsAway = 0,
	}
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

-- Takes a life. Nobody comes back in the last week.
function Run.die(run: Run, now: number, calendar: Calendar)
	if run.state ~= "Alive" and run.state ~= "Down" then
		return
	end
	run.lives -= 1
	run.endsAt = nil
	if run.lives <= 0 or calendar.isLastWeek then
		run.lives = 0
		run.state = "Out"
		return
	end
	run.state = "Dead"
	run.waitsForTyphoon = calendar.isTyphoon
	if not calendar.isTyphoon then
		run.endsAt = now + Config.returnSeconds
	end
end

function Run.typhoonEnded(run: Run, now: number)
	if run.state == "Dead" and run.waitsForTyphoon then
		run.waitsForTyphoon = false
		run.endsAt = now
	end
end

-- What has to happen now. "Return" repeats until comeBack, because there may be no dry place yet.
function Run.step(run: Run, now: number): ("Die" | "Return")?
	if run.endsAt == nil or now < run.endsAt then
		return nil
	end
	return if run.state == "Down" then "Die" else "Return"
end

function Run.comeBack(run: Run)
	if run.state == "Dead" then
		run.state = "Alive"
		run.endsAt = nil
		run.waitsForTyphoon = false
	end
end

-- Call this while a player who left hasn't come back. True when they have been away too long.
function Run.away(run: Run, seconds: number, calendar: Calendar): boolean
	if not (calendar.isTyphoon and calendar.isLastWeek) then
		return false
	end
	run.secondsAway += seconds
	return run.secondsAway > Config.mostAwaySeconds
end

function Run.canReturn(
	hasHome: boolean,
	isHomeWet: boolean,
	isBeachWet: boolean
): ("Home" | "Beach")?
	if hasHome and not isHomeWet then
		return "Home"
	end
	return if isBeachWet then nil else "Beach"
end

return Run
