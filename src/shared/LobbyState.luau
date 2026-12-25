--!strict
-- What the lobby server tells each player's screen. Players are given by user id.

export type QueueState = { size: number, count: number, secondsLeft: number? }

export type LobbyState = {
	-- Leader first. Just this player when solo.
	team: { number },
	-- Players whose invite this player can accept.
	invites: { number },
	-- Nil when not queued.
	queue: QueueState?,
	canRejoin: boolean,
	-- True while being sent to an island.
	traveling: boolean,
}

export type LobbyAction = "Invite" | "Accept" | "Decline" | "LeaveTeam" | "LeaveQueue" | "Rejoin"

-- This file only holds types, but Roblox needs every module to return something.
return {}
