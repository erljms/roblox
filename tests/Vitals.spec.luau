-- Tests for src/shared/Survival/Vitals.luau.

local Money = require("../src/shared/Config/Money")
local Typhoon = require("../src/shared/Config/Typhoon")
local Vitals = require("../src/shared/Survival/Vitals")

local STEP = 0.5
local PLAIN: Vitals.Bonuses = { waterWarmth = 1, rainWarmth = 1, windResist = 1, breath = 1 }

-- Outside on a dry, calm day, with some things changed.
local function around(changes: { [string]: any }): Vitals.Around
	local result: { [string]: any } = {
		isInWater = false,
		isUnderWater = false,
		isInRain = false,
		isIndoors = false,
		isNearFire = false,
		isNight = false,
		isOnBundok = false,
		wind = 0,
	}
	for name, value in changes do
		result[name] = value
	end
	return result :: any
end

-- Returns the last cause.
local function wait(
	vitals: Vitals.Vitals,
	seconds: number,
	changes: { [string]: any },
	bonuses: Vitals.Bonuses?
): string?
	local cause: string? = nil
	for _ = 1, seconds / STEP do
		cause = Vitals.step(vitals, around(changes), bonuses or PLAIN, STEP)
	end
	return cause
end

local function near(value: number, wanted: number): boolean
	return math.abs(value - wanted) < 0.01
end

return {
	["hunger lasts 15 minutes, and then health lasts 5"] = function()
		local vitals = Vitals.new()
		wait(vitals, 899, {})
		assert(vitals.hunger > 0 and vitals.health == 100, "hungry too early")
		wait(vitals, 1, {})
		assert(vitals.hunger == 0 and vitals.health == 100, `hunger {vitals.hunger}`)
		wait(vitals, 299, {})
		assert(vitals.health > 0, "dead too early")
		local cause = wait(vitals, 1, {})
		assert(vitals.health == 0 and cause == "Hunger", `{vitals.health}, {cause}`)
	end,

	["water takes warmth in 30 seconds, and then health in 3 minutes"] = function()
		local vitals = Vitals.new()
		wait(vitals, 30, { isInWater = true })
		assert(vitals.warmth == 0 and vitals.health == 100, `warmth {vitals.warmth}`)
		wait(vitals, 179, { isInWater = true })
		assert(vitals.health > 0, "dead too early")
		local cause = wait(vitals, 1, { isInWater = true })
		assert(vitals.health == 0 and cause == "Cold", `{vitals.health}, {cause}`)
	end,

	["night and bundok make cold come faster"] = function()
		local vitals = Vitals.new()
		wait(vitals, 19.5, { isInWater = true, isNight = true })
		assert(vitals.warmth > 0, "cold too early in the water")
		wait(vitals, 0.5, { isInWater = true, isNight = true })
		assert(vitals.warmth == 0, `warmth {vitals.warmth}`)

		vitals = Vitals.new()
		wait(vitals, 79.5, { isInRain = true, isNight = true, isOnBundok = true })
		assert(vitals.warmth > 0, "cold too early in the rain")
		wait(vitals, 0.5, { isInRain = true, isNight = true, isOnBundok = true })
		assert(vitals.warmth == 0, `warmth {vitals.warmth}`)
	end,

	["a fire warms in the rain, but not in the water"] = function()
		local vitals = Vitals.new()
		vitals.warmth = 0
		wait(vitals, 10, { isInRain = true, isNearFire = true })
		assert(near(vitals.warmth, 50), `warmth {vitals.warmth}`)
		wait(vitals, 3, { isInWater = true, isNearFire = true })
		assert(near(vitals.warmth, 40), `warmth {vitals.warmth}`)
	end,

	["warmth comes back indoors in 20 seconds and outside in 40"] = function()
		local vitals = Vitals.new()
		vitals.warmth = 0
		wait(vitals, 20, { isIndoors = true })
		assert(vitals.warmth == 100, `warmth {vitals.warmth}`)
		vitals.warmth = 0
		wait(vitals, 20, {})
		assert(near(vitals.warmth, 50), `warmth {vitals.warmth}`)
	end,

	["20 seconds under water are harmless, and 10 more are deadly"] = function()
		local vitals = Vitals.new()
		wait(vitals, 20, { isInWater = true, isUnderWater = true })
		assert(vitals.air == 0 and vitals.health == 100, `{vitals.air}, {vitals.health}`)
		local cause = wait(vitals, 10, { isInWater = true, isUnderWater = true })
		assert(vitals.health == 0 and cause == "Drowning", `{vitals.health}, {cause}`)
	end,

	["air is back after 5 seconds"] = function()
		local vitals = Vitals.new()
		vitals.air = 0
		wait(vitals, 5, { isInWater = true })
		assert(vitals.air == 100 and vitals.health == 100, `air {vitals.air}`)
	end,

	["wind hurts from strength 3"] = function()
		for _, case in { { 2, 100, 100 }, { 3, 100, 50 }, { 3.5, 100, 25 }, { 5, 20, 60 } } do
			local vitals = Vitals.new()
			local cause = wait(vitals, case[2], { wind = case[1] })
			assert(near(vitals.health, case[3]), `wind {case[1]} leaves {vitals.health}`)
			assert(cause == if case[1] > 2 then "Wind" else nil, `cause {cause}`)
		end
	end,

	["health comes back only when fed, warm and indoors"] = function()
		local function healed(hunger: number, warmth: number, changes: { [string]: any }): number
			local vitals = Vitals.new()
			vitals.health, vitals.hunger, vitals.warmth = 50, hunger, warmth
			Vitals.step(vitals, around(changes), PLAIN, STEP)
			return vitals.health - 50
		end
		assert(healed(26, 100, { isIndoors = true }) == STEP, "not healed")
		assert(healed(25, 100, { isIndoors = true }) == 0, "healed while hungry")
		assert(healed(100, 100, {}) == 0, "healed outside")
		assert(healed(100, 0, { isIndoors = true, isInWater = true }) < 0, "healed while cold")
	end,

	["class bonuses change cold, wind and air"] = function()
		local vitals = Vitals.new()
		local bonuses = { waterWarmth = 0.8, rainWarmth = 1, windResist = 0.5, breath = 2 }
		wait(vitals, 37, { isInWater = true }, bonuses)
		assert(vitals.warmth > 0, "cold too early")
		wait(vitals, 0.5, { isInWater = true }, bonuses)
		assert(vitals.warmth == 0, `warmth {vitals.warmth}`)

		vitals = Vitals.new()
		wait(vitals, 100, { wind = 3 }, bonuses)
		assert(near(vitals.health, 75), `health {vitals.health}`)
		wait(vitals, 20, { isUnderWater = true }, bonuses)
		assert(near(vitals.air, 50), `air {vitals.air}`)
	end,

	["a kapote keeps you warm longer in the rain, but never replaces a house"] = function()
		local bonuses = table.clone(PLAIN)
		bonuses.rainWarmth = Money.kapote.rainWarmth
		local vitals = Vitals.new()
		wait(vitals, 239, { isInRain = true }, bonuses)
		assert(vitals.warmth > 0, "cold too early")
		wait(vitals, 1, { isInRain = true }, bonuses)
		assert(vitals.warmth == 0, `warmth {vitals.warmth}`)
		wait(vitals, Typhoon.rainSeconds.Long - 240, { isInRain = true }, bonuses)
		assert(vitals.health < 40, `{vitals.health} health left after a long rain`)

		vitals = Vitals.new()
		wait(vitals, 30, { isInWater = true }, bonuses)
		assert(vitals.warmth == 0, "it helps in the water")
	end,

	["food fills up to 100, and other things aren't food"] = function()
		local vitals = Vitals.new()
		vitals.hunger, vitals.warmth = 90, 10
		assert(Vitals.eat(vitals, "CookedFish"), "not food")
		assert(vitals.hunger == 100 and vitals.warmth == 60, `{vitals.hunger}, {vitals.warmth}`)
		vitals.hunger = 0
		assert(Vitals.eat(vitals, "Strawberry") and vitals.hunger == 5, `{vitals.hunger}`)
		assert(Vitals.eat(vitals, "Kahoy") == false and vitals.hunger == 5, "ate wood")
	end,

	["damage and healing stay between 0 and 100"] = function()
		local vitals = Vitals.new()
		Vitals.damage(vitals, 30)
		assert(vitals.health == 70, "wrong damage")
		Vitals.heal(vitals, 500)
		assert(vitals.health == 100, "above 100")
		Vitals.damage(vitals, 500)
		assert(vitals.health == 0, "below 0")
	end,

	["negative and broken amounts do nothing"] = function()
		local vitals = Vitals.new()
		vitals.health = 50
		for _, amount in { -10, 0 / 0 } do
			Vitals.damage(vitals, amount)
			Vitals.heal(vitals, amount)
			assert(vitals.health == 50, `{amount} gives {vitals.health}`)
		end
	end,

	["being helped up gives some of everything back"] = function()
		local vitals = Vitals.new()
		vitals.health, vitals.warmth, vitals.air = 0, 0, 0
		Vitals.helpUp(vitals, 1.2)
		assert(near(vitals.health, 36), `health {vitals.health}`)
		assert(vitals.warmth == 30 and vitals.air == 100, `{vitals.warmth}, {vitals.air}`)
		vitals.health, vitals.warmth = 0, 80
		Vitals.helpUp(vitals, 1)
		assert(vitals.warmth == 80, "took warmth away")
	end,
}
