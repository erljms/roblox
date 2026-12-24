--!strict
-- Numbers for Phase 1: queues, teams, travel between places, and rejoining. Times are in seconds.

local Joining = {
	-- One pad each. The countdown starts at `startAt` players. Closed pads show "Opens later".
	queues = {
		-- TESTING ONLY: starts at 2 so two people can try it. Back to 5 before merging into main.
		{ size = 10, startAt = 2, open = true },
		{ size = 20, startAt = 10, open = true },
		{ size = 30, startAt = 15, open = false },
		{ size = 40, startAt = 20, open = false },
	},
	countdown = 60,

	teamSize = 5,
	inviteTime = 30,

	-- Longer than any match, so a record never disappears while its match is still running.
	recordTime = 3 * 60 * 60,
	storeTries = 3,
	storeRetryTime = 1,

	teleportTries = 3,
	teleportRetryTime = 2,
	-- Roblox asks for a longer wait when there are too many teleports at once.
	teleportFloodedTime = 15,

	-- How long the result stays on screen before everyone goes back to the lobby.
	resultTime = 10,
	-- Until Phase 6 decides what dying does.
	respawnTime = 5,

	-- Most requests one player can send, and per how many seconds.
	requestLimit = 10,
	requestTime = 5,
}

return Joining
