--!strict
-- Loads and changes what we save for each player. Every change starts from what is stored right now, so two servers
-- can't undo each other. The store is passed in so tests can use a fake one. SaveStore.luau connects this to Roblox.

local Bonus = require("../Classes/Bonus")
local Record = require("./Record")

-- The parts of a data store we use.
export type Store = {
	GetAsync: (self: Store, key: string) -> any,
	-- `change` returns nil to leave everything as it is.
	UpdateAsync: (self: Store, key: string, change: (old: any) -> any) -> any,
}

export type Options = {
	tries: number,
	-- Waits between tries.
	pause: () -> (),
}

export type Problem = Record.Problem | "StoreFailed"

export type Saves = {
	-- Nil when it couldn't be read. That is not the same as someone new.
	load: (self: Saves, userId: number) -> Record.Record?,
	-- False when it couldn't be saved. Then try again: the same match never pays twice.
	pay: (self: Saves, userId: number, match: string, amount: number) -> boolean,
	-- Whether it paid now or before. Nil when it couldn't be saved. Then try again: it never pays twice.
	achieve: (self: Saves, userId: number, id: string, amount: number) -> ("Paid" | "Had")?,
	-- The record after it, also when something is wrong. Nil when the store failed.
	buy: (self: Saves, userId: number, class: string) -> (Record.Record?, Problem?),
	-- The caller checks that they own it, because a game pass isn't in here. False when it couldn't be saved.
	choose: (self: Saves, userId: number, class: string) -> boolean,
}

local Saves = {}

function Saves.new(store: Store, options: Options): Saves
	local function try(action: () -> any): (boolean, any)
		for attempt = 1, options.tries do
			local ok, result = pcall(action)
			if ok then
				return true, result
			end
			if attempt == options.tries then
				warn(`Saving failed: {result}`)
			else
				options.pause()
			end
		end
		return false, nil
	end

	-- `change` returns true when there is something to save. It can run more than once.
	local function update(userId: number, change: (record: Record.Record) -> boolean): boolean
		return (
			try(function()
				return store:UpdateAsync(tostring(userId), function(old)
					local record = Record.read(old)
					return if change(record) then record else nil
				end)
			end)
		)
	end

	return {
		load = function(_self, userId)
			local ok, stored = try(function()
				return store:GetAsync(tostring(userId))
			end)
			return if ok then Record.read(stored) else nil
		end,

		pay = function(_self, userId, match, amount)
			return update(userId, function(record)
				return Record.pay(record, match, amount)
			end)
		end,

		achieve = function(_self, userId, id, amount)
			local isNew = false
			local ok = update(userId, function(record)
				local isPaid = Record.achieve(record, id, amount)
				-- It may have been saved by a try whose answer got lost.
				isNew = isNew or isPaid
				return isPaid
			end)
			if not ok then
				return nil
			end
			return if isNew then "Paid" else "Had"
		end,

		buy = function(_self, userId, class)
			local after: Record.Record? = nil
			local problem: Record.Problem? = nil
			local ok = update(userId, function(record)
				problem = Record.buy(record, class)
				after = record
				return problem == nil
			end)
			if not ok then
				return nil, "StoreFailed"
			end
			-- It may have been saved by a try whose answer got lost. Either way, now they have it.
			return after, if problem == "Owned" then nil else problem
		end,

		choose = function(_self, userId, class)
			if Bonus.find(class) == nil then
				return false
			end
			return update(userId, function(record)
				if record.class == class then
					return false
				end
				record.class = class
				return true
			end)
		end,
	}
end

return Saves
