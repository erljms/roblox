--!strict
-- What the lobby and island servers tell each other about running matches. The stores are passed in so
-- tests can use fake ones. MatchStore.luau connects this to Roblox's MemoryStore.

export type MatchRecord = {
	teams: { { number } },
	-- User id as text -> class. Someone who isn't in here plays the free one.
	classes: { [string]: string }?,
	-- The island server running this match. Nil until it starts.
	claimedBy: string?,
}

-- The parts of MemoryStoreHashMap we use.
export type Map = {
	GetAsync: (self: Map, key: string) -> any,
	SetAsync: (self: Map, key: string, value: any, expiry: number) -> any,
	UpdateAsync: (self: Map, key: string, change: (old: any) -> any, expiry: number) -> any,
	RemoveAsync: (self: Map, key: string) -> (),
}

export type Options = {
	expiry: number,
	tries: number,
	-- Waits between tries.
	pause: () -> (),
}

export type ClaimProblem = "Missing" | "Claimed" | "StoreFailed"

export type MatchRecords = {
	create: (
		self: MatchRecords,
		matchId: string,
		teams: { { number } },
		classes: { [string]: string }?
	) -> boolean,
	-- Remembers which match a player is in, so the lobby can offer Rejoin.
	remember: (self: MatchRecords, userId: number, matchId: string) -> boolean,
	-- Gives the match to one server. A second server gets "Claimed", which means the first is gone.
	claim: (
		self: MatchRecords,
		matchId: string,
		serverId: string
	) -> (MatchRecord?, ClaimProblem?),
	-- The match this player can rejoin. False means that the store didn't answer, so we don't know.
	findFor: (self: MatchRecords, userId: number) -> (string?, boolean),
	-- This player can't rejoin their match any more. The others still can.
	forget: (self: MatchRecords, userId: number) -> (),
	-- Nobody can join or rejoin after this. What we remember about its players expires by itself.
	close: (self: MatchRecords, matchId: string) -> (),
}

local MatchRecords = {}

function MatchRecords.new(matches: Map, playerMatches: Map, options: Options): MatchRecords
	local function try<T>(action: () -> T): (boolean, T?)
		for attempt = 1, options.tries do
			local ok, result = pcall(action)
			if ok then
				return true, result
			end
			if attempt == options.tries then
				warn(`Match record failed: {result}`)
			else
				options.pause()
			end
		end
		return false, nil
	end

	return {
		create = function(_self, matchId, teams, classes)
			local record: MatchRecord = { teams = teams, classes = classes }
			return (
				try(function()
					return matches:SetAsync(matchId, record, options.expiry)
				end)
			)
		end,

		remember = function(_self, userId, matchId)
			return (
				try(function()
					return playerMatches:SetAsync(tostring(userId), matchId, options.expiry)
				end)
			)
		end,

		claim = function(_self, matchId, serverId)
			local problem: ClaimProblem = "Missing"
			local ok, record = try(function()
				return matches:UpdateAsync(matchId, function(old: MatchRecord?)
					if old == nil then
						problem = "Missing"
						return nil
					end
					-- Our own id can already be there if we claimed it but the answer got lost.
					if old.claimedBy ~= nil and old.claimedBy ~= serverId then
						problem = "Claimed"
						return nil
					end
					old.claimedBy = serverId
					return old
				end, options.expiry)
			end)
			if not ok then
				return nil, "StoreFailed"
			end
			if record == nil then
				return nil, problem
			end
			return record, nil
		end,

		findFor = function(_self, userId)
			local knowsPlayer, matchId = try(function()
				return playerMatches:GetAsync(tostring(userId))
			end)
			if matchId == nil then
				return nil, knowsPlayer
			end
			local knowsMatch, record: MatchRecord? = try(function()
				return matches:GetAsync(matchId)
			end)
			if record then
				for _, team in record.teams do
					if table.find(team, userId) then
						return matchId, true
					end
				end
			end
			return nil, knowsMatch
		end,

		forget = function(_self, userId)
			try(function()
				playerMatches:RemoveAsync(tostring(userId))
				return true
			end)
		end,

		close = function(_self, matchId)
			try(function()
				matches:RemoveAsync(matchId)
				return true
			end)
		end,
	}
end

return MatchRecords
