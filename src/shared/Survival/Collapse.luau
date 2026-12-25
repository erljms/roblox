--!strict
-- Who a falling piece of a house hits. Plain math, so the tests can check it.

local Config = require("../Config/Survival")

-- The middle of a piece, and how far it reaches from there along the world's axes.
export type Piece = { x: number, y: number, z: number, halfX: number, halfZ: number }

local Collapse = {}

-- `y` is the middle of the player.
function Collapse.isUnder(piece: Piece, x: number, y: number, z: number): boolean
	local margin = Config.collapse.margin
	local drop = piece.y - y
	return drop >= 0
		and drop <= Config.collapse.reach
		and math.abs(x - piece.x) <= piece.halfX + margin
		and math.abs(z - piece.z) <= piece.halfZ + margin
end

return Collapse
