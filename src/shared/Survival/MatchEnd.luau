--!strict
-- Who won, and whether the match is over. Plain rules, so the tests can check them.

local Config = require("../Config/Survival")
local Run = require("./Run")

export type Person = {
	userId: number,
	state: Run.State,
	isHere: boolean,
	-- They pressed "End my run".
	hasEnded: boolean,
}

local MatchEnd = {}

-- The living who are here when the last typhoon ends, also when they are knocked down.
function MatchEnd.winners(people: { Person }): { number }
	local winners: { number } = {}
	for _, person in people do
		local isAlive = person.state == "Alive" or person.state == "Down"
		if isAlive and person.isHere and not person.hasEnded then
			table.insert(winners, person.userId)
		end
	end
	return winners
end

-- Nobody who can still win is here.
function MatchEnd.isEmpty(people: { Person }): boolean
	for _, person in people do
		if person.isHere and not person.hasEnded and person.state ~= "Out" then
			return false
		end
	end
	return true
end

-- `secondsWithoutAnyone` is how long nobody who can still win has been here. If someone may still come back, the
-- match waits a while, so one short disconnect doesn't end it.
function MatchEnd.isOver(people: { Person }, secondsWithoutAnyone: number): boolean
	if #people == 0 or not MatchEnd.isEmpty(people) then
		return false
	end
	for _, person in people do
		if not person.hasEnded and person.state ~= "Out" then
			return secondsWithoutAnyone >= Config.emptyMatchSeconds
		end
	end
	return true
end

return MatchEnd
