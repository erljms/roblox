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
	local sizes = Config.spots[kind].sizes
	return sizes[1] + (sizes[2] - sizes[1]) * (id * 0.618034 % 1)
end

-- What to call that size on the screen.
function SpotShare.sizeName(kind: string, id: number): string
	local sizes = Config.spots[kind].sizes
	local share = (SpotShare.size(kind, id) - sizes[1]) / (sizes[2] - sizes[1])
	return if share < 1 / 3 then "Small" elseif share < 2 / 3 then "Medium" else "Large"
end

-- How many pieces the spot with this id holds. On average it's the amount in the config, so different sizes
-- don't change how much the whole island gives.
function SpotShare.pieces(kind: string, id: number): number
	local rule = Config.spots[kind]
	local average = (rule.sizes[1] + rule.sizes[2]) / 2
	return math.max(math.round(rule.amount * SpotShare.size(kind, id) / average), 1)
end

return SpotShare
