-- Tests for src/island/server/Match/SpawnPlan.luau, with 100 places in blocks of 5.

local SpawnPlan = require("../src/island/server/Match/SpawnPlan")

local function blockOf(place: number): number
	return math.ceil(place / 5)
end

return {
	["a team shares a block that nobody else uses"] = function()
		local places = SpawnPlan.assign({ { 1 }, { 2, 3, 4 }, { 5, 6 }, { 7 } }, 100, 5)
		assert(blockOf(places[2]) == blockOf(places[3]), "team is split")
		assert(blockOf(places[2]) == blockOf(places[4]), "team is split")
		for _, other in { 1, 5, 6, 7 } do
			assert(blockOf(places[other]) ~= blockOf(places[2]), `{other} is in the team's block`)
		end
		assert(blockOf(places[1]) ~= blockOf(places[7]), "solo players weren't spread out")
	end,

	["40 players each get their own place"] = function()
		local teams = { { 1, 2 }, { 3, 4, 5, 6, 7 } }
		for userId = 8, 40 do
			table.insert(teams, { userId })
		end
		local places = SpawnPlan.assign(teams, 100, 5)
		local used = {}
		for userId = 1, 40 do
			local place = places[userId]
			assert(place >= 1 and place <= 100 and place % 1 == 0, `{userId} got {place}`)
			assert(used[place] == nil, `{place} was given twice`)
			used[place] = true
		end
	end,

	["20 teams of 2 all fit"] = function()
		local teams = {}
		for team = 1, 20 do
			table.insert(teams, { team * 2 - 1, team * 2 })
		end
		local places = SpawnPlan.assign(teams, 100, 5)
		assert(blockOf(places[39]) == blockOf(places[40]), "last team is split")
	end,

	["too few places are shared instead of failing"] = function()
		local places = SpawnPlan.assign({ { 1, 2 }, { 3 } }, 1, 5)
		assert(places[1] == 1 and places[2] == 1 and places[3] == 1, "someone has no place")
	end,
}
