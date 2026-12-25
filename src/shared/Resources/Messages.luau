--!strict
-- What the server and the gathering and bag screens send each other.
--
-- "BagRequest", client to server: an action, then its values.
--   Gather: spot id          Fill: nothing              Craft: recipe id, how many times
--   Use: item id             ThrowAway: item id, amount
-- "BagNotice", server to client: a line of text for the player.
-- "BagState", server to client: BagState, after every change.

export type BagState = {
	-- Item id -> amount.
	items: { [string]: number },
	space: number,
	limit: number,
}

return {
	-- The tag and attributes of everything that can be gathered.
	spotTag = "ResourceSpot",
	spotId = "SpotId",
	spotKind = "Kind",
	spotLeft = "Left",
	-- Which model it has, like Pine or Tilapia.
	spotLook = "Look",
	-- The folder in Workspace with every lit siga.
	fires = "Fires",
}
