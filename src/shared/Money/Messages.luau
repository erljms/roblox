--!strict
-- What the server and the money, store and radio screens send each other.
--
-- "MoneyRequest", client to server: an action, then its value.
--   Buy: the id of a good                    Sell and SellAll: the item id of a fish, for one or all of them
--   Bring: nothing, what the merchant wants  Test: the name of a test button
-- "MoneyNotice", server to client: a line of text for the player.
-- "StoreOpened", server to client: where the store is, after the player used its prompt.
-- "RadioNews", server to client: Forecast.News or nil, and whether the player just used the radio. Only goes to
-- players who have one.

return {
	-- An attribute on each player.
	balance = "Money",
	-- An attribute on Workspace: whether the merchant sells now. Everyone can see that at the camp anyway.
	isSelling = "MerchantSells",
	-- Attributes on Workspace: the item the merchant asks for, and how many.
	wantedItem = "WantedItem",
	wantedAmount = "WantedAmount",
	-- Attributes on each player: whether they brought that, how much money they can still get for fish, whether they
	-- sold their golden one, and the share they pay less in the store.
	wantedDone = "WantedDone",
	fishLeft = "FishLeft",
	goldenSold = "GoldenSold",
	discount = "StoreDiscount",
	-- An attribute on each player whose run is over: what they get in the lobby.
	takenHome = "TakenHome",

	-- Remotes
	request = "MoneyRequest",
	notice = "MoneyNotice",
	opened = "StoreOpened",
	news = "RadioNews",
}
