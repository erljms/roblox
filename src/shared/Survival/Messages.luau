--!strict
-- What the server and the survival screens send each other.
--
-- "SurvivalRequest", client to server: an action, then its value.
--   GiveUp: nothing          Watch: 1 for the next player, -1 for the previous one
--   EndRun: nothing          Test: the name of a test button
-- "SurvivalNotice", server to client: a line of text for the player.
--
-- Everything else is in attributes on each player: Health, Hunger, Warmth, Air, LifeState, StateEnds,
-- HurtBy and Watching. The time of day comes from the attributes of Typhoon/Messages on Workspace.

return {
	-- On a knocked-down player.
	helpPrompt = "HelpPrompt",
	-- An attribute on Workspace that only a test button changes: the sky is this share of a day ahead.
	skyAhead = "SkyAhead",
}
