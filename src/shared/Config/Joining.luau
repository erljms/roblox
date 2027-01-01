--!strict
-- Numbers for Phase 1: queues, teams, travel between places, and rejoining. Times are in seconds.

local Joining = {
	-- One pad each. The countdown starts at `startAt` players. Closed pads show "Opens later".
	queues = {
		{ size = 10, startAt = 5, open = true },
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
	-- How often the lobby looks whether the match behind a Rejoin button is still going.
	rejoinCheckTime = 10,

	teleportTries = 3,
	teleportRetryTime = 2,
	-- Roblox asks for a longer wait when there are too many teleports at once.
	teleportFloodedTime = 15,

	-- How long the result stays on screen before everyone goes back to the lobby.
	resultTime = 10,

	-- Most requests one player can send, and per how many seconds.
	requestLimit = 10,
	requestTime = 5,
}

return Joining
