--!strict
-- Whether something can be made, and making it. The screen uses the same rules to explain what's missing.

local Bag = require("./Bag")
local Config = require("../Config/Resources")

local Crafting = {}

function Crafting.find(id: any): Config.Recipe?
	for _, recipe in Config.recipes do
		if recipe.id == id then
			return recipe
		end
	end
	return nil
end

-- For example "10 Kahoy, 2 Iron". In the order of the bag, so it always reads the same.
function Crafting.describe(cost: { [string]: number }): string
	local parts: { string } = {}
	for _, item in Config.itemOrder do
		if cost[item] then
			table.insert(parts, `{cost[item]} {Config.items[item].label}`)
		end
	end
	return table.concat(parts, ", ")
end

-- What to tell the player when they can't make it, or nil when they can.
function Crafting.problem(
	recipe: Config.Recipe,
	times: number,
	count: (item: string) -> number,
	space: number,
	isNearFire: boolean
): string?
	local rule = Config.items[recipe.item]
	if rule.onlyOne then
		if Bag.hasSame(count, recipe.item) then
			return "You already have this"
		elseif times > 1 then
			return "You only need one"
		end
	end
	local freed = 0
	for item, amount in recipe.cost do
		if count(item) < amount * times then
			local total: { [string]: number } = {}
			for costItem, costAmount in recipe.cost do
				total[costItem] = costAmount * times
			end
			return `You need {Crafting.describe(total)}`
		end
		if Bag.takesRoom(item) then
			freed += amount * times
		end
	end
	if recipe.needsFire and not isNearFire then
		return "Stand next to a lit siga"
	end
	if Bag.takesRoom(recipe.item) and recipe.amount * times > space + freed then
		return "Your bag is full"
	end
	return nil
end

-- Makes it, all at once. Returns what to tell the player, or nil when it worked.
function Crafting.make(
	bag: Bag.Bag,
	recipe: Config.Recipe,
	times: number,
	isNearFire: boolean
): string?
	local problem = Crafting.problem(recipe, times, function(item)
		return bag:count(item)
	end, bag:space(), isNearFire)
	if problem then
		return problem
	end
	for item, amount in recipe.cost do
		assert(bag:take(item, amount * times), "The check above promised this")
	end
	assert(bag:put(recipe.item, recipe.amount * times) == recipe.amount * times)
	return nil
end

return Crafting
