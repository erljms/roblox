--!strict
-- Who belongs to this match, who is here, and each player's team. Knows nothing about Roblox.

export type Roster = {
	-- False if the player doesn't belong to this match.
	arrive: (self: Roster, userId: number) -> boolean,
	-- True if the player was here.
	leave: (self: Roster, userId: number) -> boolean,
	isHere: (self: Roster, userId: number) -> boolean,
	-- True for a player who belongs to the match but isn't here, so they can still come (back).
	isAway: (self: Roster, userId: number) -> boolean,
	getTeam: (self: Roster, userId: number) -> { number },
}

local Roster = {}

-- Without teams, anyone may enter as their own team. That's for playing the island alone in Studio.
function Roster.new(teams: { { number } }?): Roster
	local teamOf: { [number]: { number } } = {}
	local here: { [number]: boolean } = {}

	for _, team in teams or {} do
		for _, userId in team do
			teamOf[userId] = team
		end
	end

	return {
		arrive = function(_self, userId)
			if teamOf[userId] == nil then
				if teams ~= nil then
					return false
				end
				teamOf[userId] = { userId }
			end
			here[userId] = true
			return true
		end,

		leave = function(_self, userId)
			local wasHere = here[userId] == true
			here[userId] = nil
			return wasHere
		end,

		isHere = function(_self, userId)
			return here[userId] == true
		end,

		isAway = function(_self, userId)
			return teamOf[userId] ~= nil and here[userId] == nil
		end,

		getTeam = function(_self, userId)
			return table.clone(teamOf[userId] or { userId })
		end,
	}
end

return Roster
