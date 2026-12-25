--!strict
-- How health, hunger, warmth and air change over time. Plain math, so the tests can check it.

local Config = require("../Config/Survival")

export type Vitals = { health: number, hunger: number, warmth: number, air: number }
-- What is around a player. `wind` is already 0 indoors and in the cave, and so is the rain.
export type Around = {
	isInWater: boolean,
	isUnderWater: boolean,
	isInRain: boolean,
	isIndoors: boolean,
	isNearFire: boolean,
	isNight: boolean,
	isOnBundok: boolean,
	wind: number,
}
-- Multipliers from the player's class, 1 without a bonus.
export type Bonuses = { waterWarmth: number, windResist: number, breath: number }
export type Cause = "Hunger" | "Cold" | "Drowning" | "Wind"

local Vitals = {}

local FULL = 100
-- Adding many small steps ends up a hair away from 0 and 100.
local TINY = 1e-6

local function clamp(value: number): number
	if value < TINY then
		return 0
	elseif value > FULL - TINY then
		return FULL
	end
	return value
end

-- False for 0, negative numbers and broken ones, which would undo or break the health for good.
local function isAmount(amount: number): boolean
	return amount > 0
end

function Vitals.new(): Vitals
	return { health = FULL, hunger = FULL, warmth = FULL, air = FULL }
end

local function windDamage(strength: number): number
	local points = Config.wind
	local last = points[#points]
	if strength >= last[1] then
		return last[2]
	end
	for index = 2, #points do
		local from, to = points[index - 1], points[index]
		if strength > from[1] and strength <= to[1] then
			return from[2] + (to[2] - from[2]) * (strength - from[1]) / (to[1] - from[1])
		end
	end
	return 0
end

-- How much warmth changes in one second.
local function warmthChange(around: Around, bonuses: Bonuses): number
	local isWarming = not around.isInWater and (around.isIndoors or around.isNearFire)
	if isWarming then
		return FULL / Config.warm.shelterSeconds
	end
	local loss = 0
	if around.isInWater then
		loss += FULL / Config.cold.waterSeconds * bonuses.waterWarmth
	end
	if around.isInRain then
		loss += FULL / Config.cold.rainSeconds
	end
	if loss == 0 then
		return FULL / Config.warm.outsideSeconds
	end
	if around.isNight then
		loss *= Config.cold.night
	end
	if around.isOnBundok then
		loss *= Config.cold.bundok
	end
	return -loss
end

-- Lets `seconds` pass. Returns what took the most health, or nil when nothing did.
function Vitals.step(vitals: Vitals, around: Around, bonuses: Bonuses, seconds: number): Cause?
	local warmth = warmthChange(around, bonuses)
	-- Health per second. An empty bar hurts from the moment after it ran out.
	local losses: { { cause: Cause, amount: number } } = {
		{
			cause = "Drowning",
			amount = if around.isUnderWater and vitals.air == 0
				then Config.drowningPerSecond
				else 0,
		},
		{ cause = "Wind", amount = windDamage(around.wind) * bonuses.windResist },
		{
			cause = "Cold",
			amount = if vitals.warmth == 0 and warmth < 0 then FULL / Config.freezingSeconds else 0,
		},
		{
			cause = "Hunger",
			amount = if vitals.hunger == 0 then FULL / Config.starvingSeconds else 0,
		},
	}
	local total, most, cause = 0, 0, nil :: Cause?
	for _, loss in losses do
		total += loss.amount
		if loss.amount > most then
			most, cause = loss.amount, loss.cause
		end
	end

	local canHeal = around.isIndoors
		and vitals.hunger > Config.healing.aboveHunger
		and vitals.warmth > 0
	if total > 0 then
		vitals.health = clamp(vitals.health - total * seconds)
	elseif canHeal then
		vitals.health = clamp(vitals.health + Config.healing.perSecond * seconds)
	end

	vitals.hunger = clamp(vitals.hunger - FULL / Config.hungerSeconds * seconds)
	vitals.warmth = clamp(vitals.warmth + warmth * seconds)
	local air = if around.isUnderWater
		then -FULL / (Config.airSeconds * bonuses.breath)
		else FULL / Config.airBackSeconds
	vitals.air = clamp(vitals.air + air * seconds)
	return cause
end

function Vitals.damage(vitals: Vitals, amount: number)
	if isAmount(amount) then
		vitals.health = clamp(vitals.health - amount)
	end
end

function Vitals.heal(vitals: Vitals, amount: number)
	if isAmount(amount) then
		vitals.health = clamp(vitals.health + amount)
	end
end

-- False when it isn't food.
function Vitals.eat(vitals: Vitals, itemId: string): boolean
	local food = Config.foods[itemId]
	if food == nil then
		return false
	end
	vitals.hunger = clamp(vitals.hunger + food.hunger)
	vitals.warmth = clamp(vitals.warmth + food.warmth)
	return true
end

-- After being knocked down.
function Vitals.helpUp(vitals: Vitals, healBonus: number)
	vitals.health = clamp(Config.helpedUp.health * healBonus)
	vitals.warmth = math.max(vitals.warmth, Config.helpedUp.warmth)
	vitals.air = FULL
end

-- After dying.
function Vitals.comeBack(vitals: Vitals)
	vitals.health = FULL
	vitals.warmth = FULL
	vitals.air = FULL
	vitals.hunger = math.max(vitals.hunger, Config.comeBackHunger)
end

return Vitals
