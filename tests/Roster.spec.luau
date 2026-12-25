-- Tests for src/island/server/Match/Roster.luau.

local Roster = require("../src/island/server/Match/Roster")

return {
	["strangers are refused"] = function()
		local roster = Roster.new({ { 1, 2 }, { 3 } })
		assert(roster:arrive(1) and roster:arrive(3), "a player was refused")
		assert(roster:arrive(9) == false, "a stranger got in")
		assert(roster:isAway(9) == false, "a stranger counts as away")
	end,

	["leaving makes a player away until they return"] = function()
		local roster = Roster.new({ { 1, 2 } })
		roster:arrive(1)
		assert(not roster:isAway(1), "away while here")
		roster:leave(1)
		assert(roster:isAway(1), "not away after leaving")
		assert(roster:arrive(1) and not roster:isAway(1), "still away after returning")
	end,

	["leaving reports whether the player was here"] = function()
		local roster = Roster.new({ { 1, 2 } })
		roster:arrive(1)
		assert(roster:isHere(1) and not roster:isHere(2), "wrong about who is here")
		assert(roster:leave(1) == true and roster:leave(1) == false, "left twice")
		assert(roster:leave(9) == false, "a stranger left")
	end,

	["a player who hasn't arrived yet is away"] = function()
		assert(Roster.new({ { 1, 2 } }):isAway(2), "counted as here")
	end,

	["teams stay the same after a rejoin"] = function()
		local roster = Roster.new({ { 1, 2 }, { 3 } })
		roster:arrive(2)
		roster:leave(2)
		roster:arrive(2)
		assert(table.concat(roster:getTeam(2), ",") == "1,2", "team changed")
		assert(table.concat(roster:getTeam(3), ",") == "3", "solo player has a team")
	end,

	["without teams anyone may enter, each on their own"] = function()
		local roster = Roster.new(nil)
		assert(roster:arrive(1) and roster:arrive(2), "refused")
		assert(table.concat(roster:getTeam(2), ",") == "2", "shares a team")
		roster:leave(2)
		assert(roster:isAway(2), "not away")
	end,

	["a retired player can't come back, but stays in the team"] = function()
		local roster = Roster.new({ { 1, 2 } })
		roster:arrive(1)
		roster:retire(1)
		-- Until the trip to the lobby works, they are still in this server.
		assert(roster:isHere(1), "gone too early")
		assert(roster:leave(1), "didn't leave")
		assert(not roster:isAway(1), "still expected back")
		assert(roster:arrive(1) == false, "came back")
		assert(table.concat(roster:getTeam(2), ",") == "1,2", "the team lost its house")
	end,

	["without teams a retired player can't come back either"] = function()
		local roster = Roster.new(nil)
		roster:arrive(5)
		roster:retire(5)
		roster:leave(5)
		assert(roster:arrive(5) == false and not roster:isAway(5), "came back")
	end,
}
