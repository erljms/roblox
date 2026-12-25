--!strict
-- How dark the water looks: darker the deeper the camera is, and the further down it looks.

local Config = require("../Config/Scenery")

local SeaShade = {}

local shade = Config.seaShade

-- 0 at the surface, 1 at the darkest depth.
function SeaShade.depthShare(depth: number): number
	return math.clamp(depth / shade.darkestDepth, 0, 1)
end

-- How much of the view the shade hides in one direction. `pitch` is in radians, and negative is down.
function SeaShade.amountAt(depth: number, pitch: number): number
	if depth <= 0 then
		return 0
	end
	-- What the player sees there lies about this deep.
	local seenDepth = depth - math.sin(pitch) * shade.lookLength
	local fade = math.min(depth / shade.fadeDepth, 1)
	return shade.most * SeaShade.depthShare(seenDepth) * fade
end

-- The direction, up or down, that a row of the screen shows. `row` is 0 at the top and 1 at the bottom.
-- `fieldOfView` is the height of the view, in radians.
function SeaShade.pitchAtRow(cameraPitch: number, fieldOfView: number, row: number): number
	return cameraPitch + math.atan((1 - 2 * row) * math.tan(fieldOfView / 2))
end

return SeaShade
