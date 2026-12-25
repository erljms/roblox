--!strict
-- What one player carries, and how much still fits.

local Config = require("../Config/Resources")

export type Bag = {
	-- Returns how many fit.
	put: (self: Bag, item: string, amount: number) -> number,
	-- Takes all of them or none.
	take: (self: Bag, item: string, amount: number) -> boolean,
	count: (self: Bag, item: string) -> number,
	space: (self: Bag) -> number,
	-- A copy: item id -> amount.
	contents: (self: Bag) -> { [string]: number },
	-- What dying takes away.
	clearCarried: (self: Bag) -> (),
	limit: (self: Bag) -> number,
	setLimit: (self: Bag, limit: number) -> (),
}

local Bag = {}

function Bag.isAmount(amount: any): boolean
	return type(amount) == "number" and amount >= 1 and amount < math.huge and amount % 1 == 0
end

-- True when the player already has this tool, or the same one in another state, like a full balde.
function Bag.hasSame(count: (item: string) -> number, item: string): boolean
	local family = Config.items[item].onlyOne
	if family == nil then
		return false
	end
	for other, rule in Config.items do
		if rule.onlyOne == family and count(other) > 0 then
			return true
		end
	end
	return false
end

function Bag.takesRoom(item: string): boolean
	return Config.items[item].group == "Carried"
end

function Bag.new(limit: number): Bag
	local items: { [string]: number } = {}
	local most = limit

	local function count(item: string): number
		return items[item] or 0
	end

	-- Mistakes in our own code. Requests from players are checked before they get here.
	local function check(item: string, amount: number)
		assert(Config.items[item], `There is no item "{item}"`)
		assert(amount == 0 or Bag.isAmount(amount), `{amount} is not a whole amount`)
	end

	local function space(): number
		local used = 0
		for item, amount in items do
			if Bag.takesRoom(item) then
				used += amount
			end
		end
		return math.max(most - used, 0)
	end

	return {
		put = function(_self, item, amount)
			check(item, amount)
			local fits = amount
			if Config.items[item].onlyOne then
				fits = if Bag.hasSame(count, item) then 0 else math.min(amount, 1)
			elseif Bag.takesRoom(item) then
				fits = math.min(amount, space())
			end
			if fits > 0 then
				items[item] = count(item) + fits
			end
			return fits
		end,

		take = function(_self, item, amount)
			check(item, amount)
			local left = count(item) - amount
			if left < 0 then
				return false
			end
			items[item] = if left > 0 then left else nil
			return true
		end,

		count = function(_self, item)
			return count(item)
		end,

		space = function(_self)
			return space()
		end,

		contents = function(_self)
			return table.clone(items)
		end,

		clearCarried = function(_self)
			for item in table.clone(items) do
				if Bag.takesRoom(item) then
					items[item] = nil
				end
			end
		end,

		limit = function(_self)
			return most
		end,

		setLimit = function(_self, newLimit)
			most = newLimit
		end,
	}
end

return Bag
