--!strict
-- Remembers when each used-up spot grows back.

export type RegrowQueue = {
	add: (self: RegrowQueue, id: number, at: number) -> (),
	-- Takes out the next spot that is due, or nil when none is.
	pop: (self: RegrowQueue, now: number) -> number?,
	-- Makes everything that is waiting due at `at`, unless it already is sooner.
	hurry: (self: RegrowQueue, at: number) -> (),
	size: (self: RegrowQueue) -> number,
}

local RegrowQueue = {}

function RegrowQueue.new(): RegrowQueue
	-- Latest first, so taking out the next one doesn't move the others.
	local waiting: { { id: number, at: number } } = {}

	return {
		add = function(_self, id, at)
			local low, high = 1, #waiting + 1
			while low < high do
				local middle = (low + high) // 2
				if waiting[middle].at > at then
					low = middle + 1
				else
					high = middle
				end
			end
			table.insert(waiting, low, { id = id, at = at })
		end,

		pop = function(_self, now)
			local nextOne = waiting[#waiting]
			if nextOne == nil or nextOne.at > now then
				return nil
			end
			table.remove(waiting)
			return nextOne.id
		end,

		hurry = function(_self, at)
			for _, entry in waiting do
				entry.at = math.min(entry.at, at)
			end
		end,

		size = function(_self)
			return #waiting
		end,
	}
end

return RegrowQueue
