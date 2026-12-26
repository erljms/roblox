-- Tests for src/shared/Building/Costs.luau, and for the numbers in Config/Building.luau.

local Brace = require("../src/shared/Building/Brace")
local Config = require("../src/shared/Config/Building")
local Costs = require("../src/shared/Building/Costs")

local function same(found: Costs.Cost?, expected: Costs.Cost)
	assert(found, "there is no cost")
	for item, amount in expected do
		assert(found[item] == amount, `{item}: {found[item]}, expected {amount}`)
	end
	for item in found do
		assert(expected[item], `{item} shouldn't be there`)
	end
end

return {
	["a small raised house costs what the plan says"] = function()
		local counts = { Post = 6, Floor = 2, Wall = 4, Window = 1, Door = 1, Stairs = 1, Roof = 2 }
		local total: Costs.Cost = {}
		for kind, amount in counts do
			for item, each in Costs.toBuild(kind, 1) do
				total[item] = (total[item] or 0) + each * amount
			end
		end
		same(total, { Kahoy = 102, Kogon = 20 })
	end,

	["a bonus lowers the cost, rounded, but never below 1"] = function()
		same(Costs.toBuild("Wall", 0.85), { Kahoy = 7 })
		same(Costs.toBuild("Roof", 0.01), { Kahoy = 1, Kogon = 1 })
	end,

	["upgrades go one step at a time"] = function()
		same(Costs.toUpgrade("Kahoy", 1), { Pako = 4 })
		same(Costs.toUpgrade("KahoyPako", 1), { Bato = 12, Pako = 2 })
		same(Costs.toUpgrade("Kogon", 1), { Yero = 2, Pako = 2 })
		assert(Costs.toUpgrade("Bato", 1) == nil and Costs.toUpgrade("Yero", 1) == nil)
		assert(Costs.toUpgrade("Baul", 1) == nil)
	end,

	["taking down gives back half, less when damaged"] = function()
		same(Costs.refund("Wall", "Kahoy", 1), { Kahoy = 4 })
		same(Costs.refund("Wall", "Kahoy", 0.5), { Kahoy = 2 })
		same(Costs.refund("Wall", "Kahoy", 0), {})
	end,

	["taking down gives back part of the upgrades too"] = function()
		same(Costs.refund("Wall", "Bato", 1), { Kahoy = 4, Pako = 3, Bato = 6 })
		same(Costs.refund("Roof", "Yero", 1), { Kahoy = 1, Kogon = 5, Yero = 1, Pako = 1 })
	end,

	["building and taking down never makes a profit"] = function()
		for kind, piece in Config.pieces do
			local paid = Costs.toBuild(kind, 0.8)
			for item, amount in Costs.refund(kind, piece.material, 1) do
				assert(amount <= paid[item], `{kind} gives {amount} {item} for {paid[item]}`)
			end
		end
	end,

	["a brace costs one, whatever the bonus, and gives nothing back for half of one"] = function()
		same(Costs.toBrace(), { Brace = 1 })
		same(Costs.refund("Wall", "Bato", 1, true), { Kahoy = 4, Pako = 3, Bato = 6 })
	end,

	["taking down a braced piece never gives more than went in"] = function()
		for kind in Config.pieces do
			for material in Config.materials do
				local plain = Costs.refund(kind, material, 1)
				for item, amount in Costs.refund(kind, material, 1, true) do
					local extra = amount - (plain[item] or 0)
					local paid = Costs.toBrace()[item] or 0
					assert(extra <= paid * Config.refundShare, `{kind} gives {extra} {item}`)
				end
			end
		end
	end,

	["a brace needs strong material, and fits once"] = function()
		for _, material in { "KahoyPako", "Bato", "Yero" } do
			assert(Brace.problem(material, false) == nil, `{material} is refused`)
			assert(Brace.problem(material, true) == "This already has a brace")
		end
		assert(Brace.problem("Kahoy", false) == "Needs Kahoy with pako first")
		assert(Brace.problem("Kogon", false) == "Needs Yero first")
		assert(Brace.problem("Baul", false) ~= nil, "a baul takes one")
	end,

	["whatever can be braced stays that way after an upgrade"] = function()
		for material, rule in Config.materials do
			if rule.canBrace and rule.upgrade then
				assert(Config.materials[rule.upgrade.next].canBrace, `{material} loses it`)
			end
		end
	end,

	["costs read like a sentence, with the names that players see"] = function()
		assert(Costs.describe({ Brace = 1 }) == "1 Bakal na brace")
		assert(Costs.describe({ Kahoy = 2, Kogon = 10 }) == "2 Kahoy, 10 Kogon")
	end,

	["every material a piece can become has numbers"] = function()
		for kind, piece in Config.pieces do
			local material: string? = piece.material
			local steps = 0
			while material do
				local rule = Config.materials[material]
				assert(rule, `{kind} needs {material}`)
				material = if rule.upgrade then rule.upgrade.next else nil
				steps += 1
				assert(steps < 10, `{kind} never stops upgrading`)
			end
		end
	end,

	["sizes keep the promises about the flood"] = function()
		local lowRoof = Config.floorThickness + Config.wallHeight + Config.roofRise
		assert(lowRoof <= 14, `a low house is {lowRoof} studs high`)
		local highest = Config.lifts[#Config.lifts]
		assert(highest - Config.floorThickness > 14, "the highest floor gets wet")
		assert(highest - Config.floorThickness <= Config.longestPost, "its posts are too long")
	end,
}
