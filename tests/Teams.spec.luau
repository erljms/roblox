-- Tests for src/lobby/server/Teams.luau, with teams of 5 and invites that last 30 seconds.

local Teams = require("../src/lobby/server/Teams")

-- A team led by player 1 with the given number of members.
local function teamOf(size: number): Teams.Teams
	local teams = Teams.new(5, 30)
	for userId = 2, size do
		assert(teams:invite(1, userId, 0) and teams:accept(1, userId, 0), `{userId} couldn't join`)
	end
	return teams
end

return {
	["accepting joins the leader's team"] = function()
		local teams = teamOf(3)
		assert(table.concat(teams:getMembers(3), ",") == "1,2,3", "wrong members")
		assert(teams:isLeader(1) and not teams:isLeader(2), "wrong leader")
	end,

	["a 6th member is refused, even with an earlier invite"] = function()
		local teams = teamOf(4)
		assert(teams:invite(1, 5, 0) and teams:invite(1, 6, 0), "invites refused")
		assert(teams:accept(1, 5, 1), "5th refused")
		assert(teams:accept(1, 6, 1) == false and #teams:getMembers(1) == 5, "6th got in")
		assert(teams:invite(1, 7, 1) == false, "a full team can still invite")
	end,

	["an invite works at 30 seconds and not at 31"] = function()
		local teams = Teams.new(5, 30)
		teams:invite(1, 2, 0)
		assert(#teams:getInvites(2, 30) == 1 and #teams:getInvites(2, 31) == 0, "wrong expiry")
		assert(teams:accept(1, 2, 31) == false, "accepted late")
		teams:invite(1, 2, 40)
		assert(teams:accept(1, 2, 70), "refused at 30 seconds")
	end,

	["an invite must exist and works once"] = function()
		local teams = Teams.new(5, 30)
		assert(teams:accept(1, 2, 0) == false, "joined without an invite")
		teams:invite(1, 2, 0)
		teams:accept(1, 2, 0)
		teams:leave(2)
		assert(teams:accept(1, 2, 0) == false, "used the invite twice")
	end,

	["a declined invite is gone"] = function()
		local teams = Teams.new(5, 30)
		teams:invite(1, 2, 0)
		teams:decline(1, 2)
		assert(teams:accept(1, 2, 0) == false, "joined after declining")
	end,

	["only a leader can invite, and only someone without a team"] = function()
		local teams = teamOf(2)
		assert(teams:invite(2, 3, 0) == false, "a member invited someone")
		assert(teams:invite(1, 1, 0) == false, "invited themselves")
		assert(teams:invite(3, 2, 0) == false, "invited someone in a team")
	end,

	["someone who joined a team can't also accept another invite"] = function()
		local teams = Teams.new(5, 30)
		teams:invite(1, 3, 0)
		teams:invite(2, 3, 0)
		teams:accept(1, 3, 0)
		assert(teams:accept(2, 3, 0) == false, "in two teams")
		assert(#teams:getInvites(3, 0) == 0, "still shows invites")
	end,

	["an invite dies when its sender joins someone else's team"] = function()
		local teams = Teams.new(5, 30)
		teams:invite(1, 3, 0)
		teams:invite(2, 1, 0)
		teams:accept(2, 1, 0)
		assert(teams:accept(1, 3, 0) == false, "joined through a member")
	end,

	["the next member leads when the leader leaves"] = function()
		local teams = teamOf(3)
		teams:leave(1)
		assert(teams:isLeader(2) and #teams:getMembers(2) == 2, "2 doesn't lead")
		assert(#teams:getMembers(1) == 1, "1 is still in a team")
		teams:leave(2)
		assert(teams:isLeader(3) and #teams:getMembers(3) == 1, "3 isn't solo")
		assert(teams:invite(4, 3, 0), "a solo player can't be invited")
	end,

	["leaving clears invites to and from that player"] = function()
		local teams = Teams.new(5, 30)
		teams:invite(1, 2, 0)
		teams:invite(2, 3, 0)
		teams:leave(2)
		assert(#teams:getInvites(2, 0) == 0 and #teams:getInvites(3, 0) == 0, "invites left over")
	end,
}
