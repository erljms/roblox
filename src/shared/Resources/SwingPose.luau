--!strict
-- How far the arm and the upper body have turned at each moment of a swing.

local Config = require("../Config/Resources")

export type Pose = {
	-- Degrees along the direction of the swing.
	arm: number,
	body: number,
	-- How much of this pose shows, from 0 to 1. The rest comes from where the arm was before while the tool is
	-- raised, and from the normal walking or standing animation after the hit.
	share: number,
	isRaising: boolean,
}

local SwingPose = {}

-- Slow at both ends.
local function smooth(share: number): number
	return share * share * (3 - 2 * share)
end

-- `now` is in seconds since the swing began. Nil when it is over.
function SwingPose.at(style: Config.SwingStyle, now: number): Pose?
	local times = Config.swing
	local raised, hit = style.raised, style.hit
	if now < times.raiseSeconds then
		local share = smooth(math.max(now, 0) / times.raiseSeconds)
		return { arm = raised.arm, body = raised.body, share = share, isRaising = true }
	elseif now < times.hitSeconds then
		-- Gets faster until it hits.
		local share = ((now - times.raiseSeconds) / (times.hitSeconds - times.raiseSeconds)) ^ 2
		return {
			arm = raised.arm + (hit.arm - raised.arm) * share,
			body = raised.body + (hit.body - raised.body) * share,
			share = 1,
			isRaising = false,
		}
	elseif now < times.restSeconds then
		local late = math.max(now - times.stuckSeconds, 0)
		local share = 1 - smooth(late / (times.restSeconds - times.stuckSeconds))
		return { arm = hit.arm, body = hit.body, share = share, isRaising = false }
	end
	return nil
end

-- The direction of a player's swing with this number, in degrees.
function SwingPose.angle(style: Config.SwingStyle, number: number): number
	return style.angles[(number - 1) % #style.angles + 1]
end

-- How full one dot of the cooldown ring is, from 0 to 1. `share` is how much of the wait is over.
function SwingPose.dotFilled(share: number, dot: number, dots: number): number
	return math.clamp(share * dots - (dot - 1), 0, 1)
end

return SwingPose
