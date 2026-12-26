-- Tests for src/shared/Typhoon/Wind.luau: the wind table in the design.

local Building = require("../src/shared/Config/Building")
local Config = require("../src/shared/Config/Typhoon")
local Health = require("../src/shared/Building/Health")
local Wind = require("../src/shared/Typhoon/Wind")

local UNLUCKY, AVERAGE, LUCKY = Wind.luck(1), Wind.luck(0.5), Wind.luck(0)

local function typhoon(signal: number, rain: string): any
	local length = Config.rainSeconds[rain :: any]
	return { number = 1, signal = signal, rain = rain, startsAt = 0, endsAt = length }
end

-- The share of its health that a wet piece loses in a whole typhoon, when nobody repairs it.
local function loss(
	material: string,
	signal: number,
	rain: string,
	area: string,
	storey: number,
	luck: number,
	kind: string?,
	isBraced: boolean?
): number
	local storm = typhoon(signal, rain)
	local total = 0
	for seconds = 0, storm.endsAt - 1 do
		if not Wind.isEye(storm, seconds) then
			total += Wind.damage({
				kind = kind or "Wall",
				material = material,
				storey = storey,
				luck = luck,
				isBraced = isBraced == true,
				-- One half before the eye, the other half after it.
				facesWind = signal < 5 or not Wind.isTurned(storm, seconds),
			}, Wind.strength(signal, area))
		end
	end
	return total / Health.max(material, true)
end

return {
	["every signal has its own wind in kph"] = function()
		local before = 40
		for signal = 1, 5 do
			local low, high = Wind.kph(signal)
			assert(low == before and high > low, `signal {signal}: {low} to {high}`)
			before = high
		end
		assert(before == 250, `the strongest is {before}`)
	end,

	["Signal 1 blows kogon roofs off, even in short rain"] = function()
		assert(loss("Kogon", 1, "Short", "Hills", 1, LUCKY, "Roof") > 1, "kogon stays")
		assert(loss("Kahoy", 1, "Long", "Hills", 3, UNLUCKY) == 0, "kahoy is damaged")
	end,

	["Signal 2 damages kahoy, but no wall falls"] = function()
		assert(loss("Kahoy", 2, "Normal", "Hills", 1, AVERAGE) > 0.2, "too little")
		assert(loss("Kahoy", 2, "Long", "Hills", 3, UNLUCKY) < 1, "it falls")
	end,

	["Signal 3 breaks kahoy walls"] = function()
		for _, rain in { "Short", "Normal", "Long" } do
			assert(loss("Kahoy", 3, rain, "Hills", 1, LUCKY) > 1, `kahoy stands in {rain}`)
		end
	end,

	["Signal 4 leaves only pako, yero and bato"] = function()
		assert(loss("Kahoy", 4, "Short", "Hills", 1, LUCKY) > 1, "kahoy stands")
		for _, material in { "KahoyPako", "Yero", "Bato" } do
			assert(loss(material, 4, "Long", "Hills", 3, UNLUCKY) < 1, `{material} falls`)
		end
	end,

	["Signal 5 breaks even bato, unless it is repaired"] = function()
		assert(loss("Bato", 5, "Normal", "Hills", 1, AVERAGE) > 1, "bato stands")
		-- One hit every 20 seconds is enough for a wall.
		local perHit = Building.repairShare
		local taken = loss("Bato", 5, "Long", "Hills", 1, UNLUCKY)
		assert(taken / perHit < 360 / 20, "nobody can keep it standing")
	end,

	["without braces everything breaks in Signal 5 with normal rain"] = function()
		for material in Building.materials do
			if material ~= "Baul" then
				assert(loss(material, 5, "Normal", "Hills", 1, AVERAGE) > 1, `{material} stands`)
			end
		end
	end,

	["in Signal 5 a braced bato wall stands in short and normal rain"] = function()
		for _, rain in { "Short", "Normal" } do
			for storey = 1, 3 do
				local lost = loss("Bato", 5, rain, "Hills", storey, AVERAGE, "Wall", true)
				assert(lost < 1, `it falls in {rain} on storey {storey}`)
				assert(lost > 0.15, `{rain} hardly hurts it`)
			end
		end
	end,

	["in Signal 5 braced kahoy with pako needs a few repairs in normal rain"] = function()
		local lost = loss("KahoyPako", 5, "Normal", "Hills", 1, AVERAGE, "Wall", true)
		assert(lost > 1, "it stands without repairs")
		local hits = (lost - 1) / Building.repairShare
		assert(hits < 5, `it needs {hits} hits`)
	end,

	["in Signal 5 with long rain even braced pieces upstairs can break"] = function()
		for storey = 2, 3 do
			for _, material in { "Bato", "KahoyPako" } do
				local lost = loss(material, 5, "Long", "Hills", storey, UNLUCKY, "Wall", true)
				assert(lost > 1, `{material} stands on storey {storey}`)
			end
		end
	end,

	["a braced yero roof lasts at least twice as long"] = function()
		local without = loss("Yero", 5, "Normal", "Hills", 1, AVERAGE, "Roof")
		local with = loss("Yero", 5, "Normal", "Hills", 1, AVERAGE, "Roof", true)
		assert(with > 0 and with * 2 < without, `{with} next to {without}`)
	end,

	["a brace takes the same share off in every wind, and never everything"] = function()
		assert(Config.wind.braced > 0 and Config.wind.braced < 1)
		for signal = 1, 5 do
			local without = loss("KahoyPako", signal, "Short", "Hills", 2, AVERAGE)
			local with = loss("KahoyPako", signal, "Short", "Hills", 2, AVERAGE, "Wall", true)
			assert(math.abs(with - without * Config.wind.braced) < 1e-9, `signal {signal}`)
		end
	end,

	["low ground feels two signals less, and bundok the most"] = function()
		assert(loss("Kogon", 2, "Long", "Low", 3, UNLUCKY) == 0, "there is wind at Signal 2")
		assert(Wind.strength(1, "Low") == 0 and Wind.strength(5, "Low") == 3, "wrong on low ground")
		assert(Wind.strength(3, "Bundok") > Wind.strength(3, "Hills"), "bundok is calmer")
		assert(Wind.strength(5, "Bundok") == 5, "stronger than 5")
	end,

	["only Signal 5 has an eye, and it lasts 30 seconds"] = function()
		local calm = 0
		local storm = typhoon(5, "Normal")
		for seconds = 0, 239 do
			if Wind.isEye(storm, seconds + 0.5) then
				calm += 1
			end
		end
		assert(calm == 30, `the eye takes {calm} seconds`)
		assert(not Wind.isEye(typhoon(4, "Normal"), 120), "Signal 4 has an eye")
		assert(not Wind.isTurned(storm, 100) and Wind.isTurned(storm, 140), "it doesn't turn")
	end,

	["walking into the wind is slower, away from it faster, and more so in stronger wind"] = function()
		for strength = 2, 5 do
			local into, away = Wind.speedChange(strength, -1), Wind.speedChange(strength, 1)
			assert(into < 0 and away > 0, `the wrong way at {strength}`)
			assert(into < Wind.speedChange(strength - 0.5, -1), `not slower at {strength}`)
			assert(away > Wind.speedChange(strength - 0.5, 1), `not faster at {strength}`)
			assert(Wind.speedChange(strength, 0) == 0, "wind from the side changes the speed")
		end
		assert(Wind.speedChange(1, -1) == 0 and Wind.speedChange(0, 1) == 0, "weak wind counts")
		-- Gusts are at most 1.3 times as strong.
		assert(Wind.speedChange(5, -1) * 1.3 > -0.7, "nobody can walk against it")
	end,

	["people stumble most with the wind behind them"] = function()
		for strength = 2, 5 do
			local away, into = Wind.stumbleChance(strength, 1), Wind.stumbleChance(strength, -1)
			assert(away > into and into > 0, `the wrong way at {strength}`)
			assert(away > Wind.stumbleChance(strength - 1, 1), `not more often at {strength}`)
			assert(away < 0.25, "people only stumble")
		end
		assert(Wind.stumbleChance(1, 1) == 0, "weak wind trips people")
	end,

	["every material and kind of piece has numbers"] = function()
		for material in Building.materials do
			assert(Config.materials[material], `{material} is missing`)
		end
		for _, kind in Building.kinds do
			assert(Config.wind.kinds[kind], `{kind} is missing`)
		end
	end,
}
