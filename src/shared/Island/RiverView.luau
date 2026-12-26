--!strict
-- How clear the water looks from a place: clear at the river, and like the sea further away.

local Config = require("../Config/Scenery")
local Shape = require("./Shape")

local RiverView = {}

local river = Config.river

-- 1 at the river or the stream above the waterfall, 0 far from both. `mud` from 0 to 1 hides everything.
function RiverView.clearShare(x: number, z: number, mud: number): number
	local distance = math.min(Shape.distanceToRiver(x, z), Shape.distanceToStream(x, z))
	local share = (river.clearFar - distance) / (river.clearFar - river.clearNear)
	return math.clamp(share, 0, 1) * (1 - mud)
end

return RiverView
