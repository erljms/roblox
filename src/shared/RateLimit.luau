--!strict
-- Limits how often each player can do something, such as sending requests to the server.

export type RateLimit = {
	-- False when the player has reached the limit.
	allow: (self: RateLimit, userId: number, now: number) -> boolean,
	-- Call this when the player leaves.
	forget: (self: RateLimit, userId: number) -> (),
}

local RateLimit = {}

function RateLimit.new(limit: number, seconds: number): RateLimit
	-- User id -> when their recent uses happened, oldest first.
	local uses: { [number]: { number } } = {}

	return {
		allow = function(_self, userId, now)
			local recent = uses[userId] or {}
			uses[userId] = recent
			while recent[1] and now - recent[1] >= seconds do
				table.remove(recent, 1)
			end
			if #recent >= limit then
				return false
			end
			table.insert(recent, now)
			return true
		end,

		forget = function(_self, userId)
			uses[userId] = nil
		end,
	}
end

return RateLimit
