--!strict
-- What is inside a baul.

local Config = require("../Config/Building")

export type Storage = {
	-- Returns how many fit.
	put: (self: Storage, item: string, amount: number) -> number,
	-- Takes all of them or none.
	take: (self: Storage, item: string, amount: number) -> boolean,
	count: (self: Storage, item: string) -> number,
	space: (self: Storage) -> number,
	-- A copy: item id -> amount.
	contents: (self: Storage) -> { [string]: number },
}

local Storage = {}

local function isAmount(amount: number): boolean
	return amount >= 1 and amount % 1 == 0
end

function Storage.new(limit: number): Storage
	local items: { [string]: number } = {}
	local used = 0

	return {
		put = function(_self, item, amount)
			if not isAmount(amount) or table.find(Config.baulItems, item) == nil then
				return 0
			end
			local fits = math.min(amount, limit - used)
			if fits > 0 then
				items[item] = (items[item] or 0) + fits
				used += fits
			end
			return fits
		end,

		take = function(_self, item, amount)
			local stored = items[item] or 0
			if not isAmount(amount) or stored < amount then
				return false
			end
			items[item] = if stored > amount then stored - amount else nil
			used -= amount
			return true
		end,

		count = function(_self, item)
			return items[item] or 0
		end,

		space = function(_self)
			return limit - used
		end,

		contents = function(_self)
			return table.clone(items)
		end,
	}
end

return Storage
