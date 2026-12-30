--!strict
-- What the lobby server tells each player's screen. Players are given by user id.

export type QueueState = { size: number, count: number, secondsLeft: number? }

-- Saved money and classes. Until it is ready, the money is 0 and the class the free one.
export type ProfileState = {
	status: "Loading" | "Ready" | "Failed",
	money: number,
	-- The classes they have, bought or from a game pass.
	classes: { string },
	class: string,
	-- A purchase or choice is being saved.
	isBusy: boolean,
}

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
	profile: ProfileState,
}

export type LobbyAction =
	"Invite"
	| "Accept"
	| "Decline"
	| "LeaveTeam"
	| "LeaveQueue"
	| "Rejoin"
	| "BuyClass"
	| "ChooseClass"
	| "TestMoney"

-- This file only holds types, but Roblox needs every module to return something.
return {}
