--!strict
-- How many of the island's spots a match uses. More players, more resources.

local Config = require("../Config/Resources")

local SpotShare = {}

function SpotShare.amount(kind: string, players: number, available: number): number
	local minimum = Config.spots[kind].minimumShare
	local full = math.clamp(players / Config.fullMatch, 0, 1)
	return math.min(math.ceil(available * (minimum + (1 - minimum) * full)), available)
end

return SpotShare
