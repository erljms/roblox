--!strict
-- How a tree, rock or plant shakes after a hit, and how the small parts that come off it fall.

local Config = require("../Config/Resources")

local ShakePose = {}

-- How far it leans at `since` seconds after the hit, from -1 to 1. It starts and ends at rest, and every swing
-- back is smaller than the one before. Nil when it is over.
function ShakePose.lean(since: number): number?
	local rule = Config.swing.shake
	if since < 0 or since >= rule.seconds then
		return nil
	end
	local share = since / rule.seconds
	return math.sin(share * rule.swings * 2 * math.pi) * (1 - share) ^ 2
end

-- How far a part has dropped `since` seconds after it came off.
function ShakePose.drop(fall: Config.Fall, since: number): number
	return fall.speed * since + fall.gravity * since * since / 2
end

-- How many small parts come off with one hit. `share` is less than 1 in low graphics.
function ShakePose.amount(isPhone: boolean, share: number): number
	local rule = Config.swing.shake
	return math.ceil((if isPhone then rule.phoneAmount else rule.amount) * share)
end

return ShakePose
