--!strict
-- Tests for the sea that pulls back, the places on the beach, what crates hold, and the wind's sound.

local BeachSpots = require("../src/shared/Typhoon/BeachSpots")
local Config = require("../src/shared/Config/Beach")
local Falls = require("../src/shared/Survival/Falls")
local Loot = require("../src/shared/Typhoon/Loot")
local NumberStream = require("../src/shared/Island/NumberStream")
local Resources = require("../src/shared/Config/Resources")
local Shape = require("../src/shared/Island/Shape")
local Survival = require("../src/shared/Config/Survival")
local Tide = require("../src/shared/Typhoon/Tide")
local Typhoon = require("../src/shared/Config/Typhoon")
local WindSound = require("../src/shared/Typhoon/WindSound")

return {
	["the sea goes out with the first signs, and is back before the typhoon"] = function()
		assert(Tide.dropAt(Typhoon.signsBefore + 1) == nil and Tide.dropAt(math.huge) == nil)
		assert(Tide.dropAt(0) == nil, "still low when the typhoon starts")
		local atSiren = Tide.dropAt(Typhoon.sirenBefore)
		assert(atSiren and atSiren.y == Config.sea.drop, "not fully out at the siren")
		local last = 0
		for before = Typhoon.signsBefore, 0, -0.1 do
			local level = Tide.dropAt(before)
			local drop = if level then level.y else 0
			assert(math.abs(drop - last) < 0.1, `jumps at {before}`)
			assert(drop >= 0 and drop <= Config.sea.drop)
			assert(drop >= last - 1e-6 or before < Typhoon.sirenBefore, "back before the siren")
			last = drop
		end
	end,

	["people on the bare sand don't drown"] = function()
		assert(Config.sea.drop <= Survival.headHeight)
	end,

	["being swept away or stumbling is no fall"] = function()
		-- Down the bare sand at the full speed of the wave plus running, as if there was no water at all.
		local speed, seconds = Config.sea.sweepSpeed + 16, 0.1
		for angle = 0, 6.2, 0.2 do
			local inland = 10
			local x, z = BeachSpots.at(angle, inland)
			local fall = Falls.new(Shape.heightAt(x, z))
			for _ = 1, (Config.sea.sweepSeconds + 1) / seconds do
				inland = math.max(inland - speed * seconds, -60)
				x, z = BeachSpots.at(angle, inland)
				local taken = Falls.step(fall, Shape.heightAt(x, z), seconds, false)
				assert(taken == 0, `{taken} health at {angle}`)
			end
			-- A stumble leaves the character's middle where it is.
			for _ = 1, Typhoon.wind.stumble.seconds / seconds do
				assert(Falls.step(fall, fall.lastY, seconds, false) == 0)
			end
		end
	end,

	["it sinks along the whole beach, but not up the river or far out"] = function()
		for angle = 0, 6.2, 0.1 do
			local x, z = BeachSpots.at(angle, -10)
			assert(Tide.share(x, z) == 1, `not low at {angle}`)
			x, z = BeachSpots.at(angle, -Config.sea.zeroAt)
			assert(Tide.share(x, z) < 0.01, `low far out at {angle}`)
			x, z = BeachSpots.at(angle, Config.sea.riverStretch + 1)
			assert(Tide.share(x, z) == 0, `low inland at {angle}`)
		end
	end,

	["fish lie on bare sand and crates on dry sand"] = function()
		local random = NumberStream.new(5)
		for angle = 0, 6.2, 0.05 do
			local fish = BeachSpots.pick(angle, Config.fish.spread, Config.fish.inland, random)
			if fish then
				local seaY = Tide.seaY(Config.sea.drop, fish.x, fish.z)
				assert(fish.y < 0 and fish.y > seaY, `a fish at {fish.y}, the sea is at {seaY}`)
			end
			local crate = BeachSpots.pick(angle, Config.crates.spread, Config.crates.inland, random)
			assert(crate == nil or crate.y > 0.5 and crate.y < 7, `a crate at {crate and crate.y}`)
			if crate then
				assert(Shape.slopeAt(crate.x, crate.z) < 20, "a crate on a steep slope")
			end
		end
	end,

	["only deep floods bring crates"] = function()
		assert(not Loot.isBigFlood(1, "Short") and not Loot.isBigFlood(2, "Normal"))
		assert(Loot.isBigFlood(1, "Long") and Loot.isBigFlood(4, "Normal"))
		assert(Loot.isBigFlood(5, "Short"))
		assert(Loot.crateCount(1) == 2 and Loot.crateCount(12) == 3 and Loot.crateCount(40) == 10)
	end,

	["crates hold different known things, and more after stronger typhoons"] = function()
		local random = NumberStream.new(9)
		local before = 0
		for signal = 1, 5 do
			local total = 0
			for _ = 1, 500 do
				local seen: { [string]: boolean } = {}
				local piles = Loot.crate(signal, random)
				assert(#piles == Config.crates.things[signal])
				for _, pile in piles do
					local item = Resources.items[pile.item]
					assert(item and item.onlyOne == nil, `bad item {pile.item}`)
					assert(not seen[pile.item], `{pile.item} is in one crate twice`)
					assert(pile.amount >= 1 and pile.amount % 1 == 0)
					seen[pile.item] = true
					total += pile.amount
				end
			end
			assert(total > before, `Signal {signal} brings less`)
			before = total
		end
	end,

	["money and treasure come only while they are turned on"] = function()
		local money = Config.money
		local wasOn = money.isOn
		money.isOn = false
		local isOff = Loot.crateMoney(5) == 0 and not Loot.hasTreasure(5, 0)
		money.isOn = true
		local last, treasures = 0, 0
		for signal = 1, 5 do
			local amount = Loot.crateMoney(signal)
			assert(amount > last and amount >= 10 and amount <= 30, `{amount} at Signal {signal}`)
			last = amount
			if signal >= 3 then
				local found = money.inTreasure[signal]
				assert(found >= 150 and found <= 300, `a treasure of {found}`)
				treasures += money.treasureChance[signal]
			else
				assert(not Loot.hasTreasure(signal, 0), `treasure at Signal {signal}`)
			end
		end
		money.isOn = wasOn
		assert(isOff, "money while it is off")
		assert(treasures < 1, "treasure isn't rare")
	end,

	["the wind gets louder until the siren ends, and quiet again"] = function()
		local loudness = 0
		local function hear(state: string, signal: number, seconds: number)
			for _ = 1, seconds * 10 do
				loudness = WindSound.next(loudness, state, signal, 0.1)
			end
		end
		hear("Signs", 0, Typhoon.signsBefore - Typhoon.sirenBefore)
		local atSiren = loudness
		assert(atSiren > 0.3 and atSiren < 0.4, `{atSiren} at the siren`)
		hear("Siren", 0, Typhoon.sirenBefore - 5)
		local later = loudness
		assert(later > atSiren)
		hear("Siren", 0, 5)
		assert(loudness > later, "stops growing before the siren ends")
		hear("Typhoon", 5, 10)
		assert(loudness == 1)
		hear("Eye", 5, 30)
		assert(loudness < 0.2)
		hear("Calm", 0, 10)
		assert(loudness == 0)
	end,
}
