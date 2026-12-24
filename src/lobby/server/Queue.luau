--!strict
-- One queue: who is waiting, its countdown, and when it's ready to launch. Knows nothing about Roblox.

-- User ids that must stay together: a team, or one solo player.
export type Group = { number }

export type Queue = {
	size: number,
	-- False if the group doesn't fit or someone in it is already waiting.
	add: (self: Queue, group: Group) -> boolean,
	-- Takes out the player's whole group.
	remove: (self: Queue, userId: number) -> (),
	has: (self: Queue, userId: number) -> boolean,
	count: (self: Queue) -> number,
	-- Nil when no countdown is running.
	secondsLeft: (self: Queue, now: number) -> number?,
	-- Call this regularly. Returns the groups to launch, and empties the queue.
	takeReady: (self: Queue, now: number) -> { Group }?,
}

local Queue = {}

function Queue.new(size: number, startAt: number, countdown: number): Queue
	local groups: { Group } = {}
	local count = 0
	local launchAt: number? = nil

	local function findGroup(userId: number): number?
		for index, group in groups do
			if table.find(group, userId) then
				return index
			end
		end
		return nil
	end

	return {
		size = size,

		add = function(_self, group)
			if count + #group > size then
				return false
			end
			for _, userId in group do
				if findGroup(userId) then
					return false
				end
			end
			table.insert(groups, table.clone(group))
			count += #group
			return true
		end,

		remove = function(_self, userId)
			local index = findGroup(userId)
			if index == nil then
				return
			end
			count -= #groups[index]
			table.remove(groups, index)
			if count < startAt then
				launchAt = nil
			end
		end,

		has = function(_self, userId)
			return findGroup(userId) ~= nil
		end,

		count = function(_self)
			return count
		end,

		secondsLeft = function(_self, now)
			return if launchAt then math.max(0, launchAt - now) else nil
		end,

		takeReady = function(_self, now)
			if count >= startAt and launchAt == nil then
				launchAt = now + countdown
			end
			if count < size and (launchAt == nil or now < launchAt) then
				return nil
			end
			local ready = groups
			groups = {}
			count = 0
			launchAt = nil
			return ready
		end,
	}
end

return Queue
