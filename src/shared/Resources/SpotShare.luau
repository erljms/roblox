--!strict
-- How many of the island's spots a match uses, and how large they are. More players, more resources.

local Config = require("../Config/Resources")

local SpotShare = {}

function SpotShare.amount(kind: string, players: number, available: number): number
	local minimum = Config.spots[kind].minimumShare
	local full = math.clamp(players / Config.fullMatch, 0, 1)
	return math.min(math.ceil(available * (minimum + (1 - minimum) * full)), available)
end

-- How large the spot with this id is. Ids next to each other get very different sizes.
function SpotShare.size(kind: string, id: number): number
	local sizes = if kind == "Kahoy" then Config.treeSizes else Config.otherSizes
	return sizes[1] + (sizes[2] - sizes[1]) * (id * 0.618034 % 1)
end

return SpotShare
