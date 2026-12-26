--!strict
-- What the server and the building screens send each other.
--
-- "BuildRequest", client to server: an action, then its values.
--   Start: { kind, x, z, lift, turn }     Place: slot
--   Repair, Upgrade, Brace, TakeDown: model      Put, Take: model, item, amount
-- "BuildNotice", server to client: a line of text for the player.
-- "BaulState", server to client: BaulState.

export type BaulState = {
	model: Model,
	contents: { [string]: number },
	space: number,
	-- What the player carries that could go in.
	bag: { [string]: number },
	-- True when the player just opened it, false for a change to one they may have open.
	isOpening: boolean,
}

-- This file only holds types, but Roblox needs every module to return something.
return {}
