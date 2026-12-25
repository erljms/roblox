-- Tests for src/shared/Survival/MatchEnd.luau.

local MatchEnd = require("../src/shared/Survival/MatchEnd")

local function person(
	userId: number,
	state: any,
	isHere: boolean,
	hasEnded: boolean?
): MatchEnd.Person
	return { userId = userId, state = state, isHere = isHere, hasEnded = hasEnded == true }
end

return {
	["the living who are here win"] = function()
		local winners = MatchEnd.winners({
			person(1, "Alive", true),
			person(2, "Down", true),
			person(3, "Alive", false),
			person(4, "Dead", true),
			person(5, "Out", true),
			person(6, "Alive", true, true),
		})
		assert(table.concat(winners, ",") == "1,2", table.concat(winners, ","))
	end,

	["the match is over at once when everyone is out"] = function()
		local people =
			{ person(1, "Out", true), person(2, "Out", false), person(3, "Alive", true, true) }
		assert(MatchEnd.isOver(people, 0), "still running")
	end,

	["it waits a minute for someone who left"] = function()
		local people = { person(1, "Out", true), person(2, "Alive", false) }
		assert(not MatchEnd.isOver(people, 59), "too early")
		assert(MatchEnd.isOver(people, 60), "waits too long")
	end,

	["it goes on while someone still plays, or waits to come back"] = function()
		for _, state in { "Alive", "Down", "Dead" } do
			assert(not MatchEnd.isOver({ person(1, state, true) }, 1000), state)
		end
		assert(not MatchEnd.isOver({}, 1000), "over before anyone came")
	end,
}
