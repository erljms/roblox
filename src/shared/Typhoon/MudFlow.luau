--!strict
-- How thick the mud of a landslide lies at any place and moment. It creeps while the ground rumbles, slides
-- down as one mass, lies there for a while, and sinks away.

local Config = require("../Config/Typhoon")

local MudFlow = {}

local mud = Config.look.mud
local RUMBLE = Config.landslides.rumbleSeconds
-- Places go from -1 at the top of the slope to 1 at the bottom. The mud stops a little before the end.
local TOP, CREEP_TO, STOP = -1, -0.55, 0.85
-- How far behind its front the mud reaches its full thickness.
local FRONT_LENGTH = 0.35
-- The front is thicker, because the mass pushes it.
local HEAD_EXTRA = 0.5

local FLOW_STARTS = RUMBLE - mud.headStart
local FLOW_ENDS = FLOW_STARTS + mud.slideSeconds
MudFlow.SECONDS = FLOW_ENDS + mud.staySeconds + mud.sinkSeconds

local function smooth(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How far down the mud has come. `seconds` counts from the start of the rumble.
function MudFlow.front(seconds: number): number
	if seconds < FLOW_STARTS then
		return TOP + (CREEP_TO - TOP) * math.max(seconds, 0) / FLOW_STARTS
	end
	return CREEP_TO + (STOP - CREEP_TO) * smooth((seconds - FLOW_STARTS) / mud.slideSeconds)
end

-- The mud lies still, so nobody has to draw it again.
function MudFlow.isStill(seconds: number): boolean
	return seconds > FLOW_ENDS and seconds < FLOW_ENDS + mud.staySeconds
end

-- In studs. `along` and `across` go from -1 to 1. `seed` makes each landslide look different.
function MudFlow.thickness(along: number, across: number, seconds: number, seed: number): number
	if seconds <= 0 or seconds >= MudFlow.SECONDS then
		return 0
	end
	-- Tongues of mud run ahead, and the sides wander.
	local front = MudFlow.front(seconds) + 0.15 * math.noise(across * 2.5, seed)
	local side = 0.85 + 0.12 * math.noise(along * 2, seed, 7.3)
	local behind = front - along
	if behind <= 0 or along <= TOP or math.abs(across) >= side then
		return 0
	end
	local head = 1 + HEAD_EXTRA * math.max(1 - math.abs(behind - FRONT_LENGTH) / FRONT_LENGTH, 0)
	-- Soft waves that move down together with the mud.
	local waves = 1 + 0.25 * math.noise(behind * 4, across * 3, seed)
	local edges = smooth((side - math.abs(across)) / 0.35) * smooth((along - TOP) / 0.25)
	local grown = 0.35 + 0.65 * smooth((seconds - FLOW_STARTS) / (mud.slideSeconds / 2))
	local sunk = 1 - smooth((seconds - FLOW_ENDS - mud.staySeconds) / mud.sinkSeconds)
	return mud.thickness * smooth(behind / FRONT_LENGTH) * head * waves * edges * grown * sunk
end

return MudFlow
