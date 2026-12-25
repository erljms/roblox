--!strict
-- Teams and invites in one lobby. A player without a team counts as the leader of a team of one.
-- Knows nothing about Roblox.

export type Teams = {
	-- Leader first. Just this player when solo.
	getMembers: (self: Teams, userId: number) -> { number },
	isLeader: (self: Teams, userId: number) -> boolean,
	invite: (self: Teams, from: number, to: number, now: number) -> boolean,
	accept: (self: Teams, from: number, to: number, now: number) -> boolean,
	decline: (self: Teams, from: number, to: number) -> (),
	-- The user ids of everyone whose invite this player can still accept.
	getInvites: (self: Teams, userId: number, now: number) -> { number },
	-- Also call this when a player leaves the lobby.
	leave: (self: Teams, userId: number) -> (),
}

local Teams = {}

function Teams.new(maxSize: number, inviteTime: number): Teams
	-- User id -> their team. Only for teams of two or more.
	local teamOf: { [number]: { number } } = {}
	-- Invited user id -> inviting user id -> when it was sent.
	local invites: { [number]: { [number]: number } } = {}

	local function getMembers(userId: number): { number }
		return teamOf[userId] or { userId }
	end

	local function isLeader(userId: number): boolean
		return getMembers(userId)[1] == userId
	end

	local function canAccept(from: number, to: number, now: number): boolean
		local sentAt = invites[to] and invites[to][from]
		return sentAt ~= nil
			and now - sentAt <= inviteTime
			and teamOf[to] == nil
			and isLeader(from)
			and #getMembers(from) < maxSize
	end

	return {
		getMembers = function(_self, userId)
			return table.clone(getMembers(userId))
		end,

		isLeader = function(_self, userId)
			return isLeader(userId)
		end,

		invite = function(_self, from, to, now)
			if from == to or teamOf[to] or not isLeader(from) or #getMembers(from) >= maxSize then
				return false
			end
			local received = invites[to] or {}
			received[from] = now
			invites[to] = received
			return true
		end,

		accept = function(_self, from, to, now)
			if not canAccept(from, to, now) then
				return false
			end
			local team = getMembers(from)
			table.insert(team, to)
			teamOf[from] = team
			teamOf[to] = team
			invites[to] = nil
			return true
		end,

		decline = function(_self, from, to)
			if invites[to] then
				invites[to][from] = nil
			end
		end,

		getInvites = function(_self, userId, now)
			local from = {}
			for sender in invites[userId] or {} do
				if canAccept(sender, userId, now) then
					table.insert(from, sender)
				end
			end
			-- The table above has no fixed order, and the screen shouldn't shuffle.
			table.sort(from)
			return from
		end,

		leave = function(_self, userId)
			invites[userId] = nil
			for _, received in invites do
				received[userId] = nil
			end

			local team = teamOf[userId]
			if team == nil then
				return
			end
			teamOf[userId] = nil
			local index = table.find(team, userId)
			if index then
				table.remove(team, index)
			end
			if #team == 1 then
				teamOf[team[1]] = nil
			end
		end,
	}
end

return Teams
