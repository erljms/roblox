-- Tests for src/lobby/server/Queue.luau, using a queue for 10 players that starts counting at 5.

local Queue = require("../src/lobby/server/Queue")

local function solos(queue: Queue.Queue, first: number, last: number)
	for userId = first, last do
		assert(queue:add({ userId }), `player {userId} was refused`)
	end
end

return {
	["a full queue launches at once"] = function()
		local queue = Queue.new(10, 5, 60)
		solos(queue, 1, 10)
		local groups = queue:takeReady(0)
		assert(groups and #groups == 10, "expected all 10 to launch")
	end,

	["the 5th player starts a 60 second countdown"] = function()
		local queue = Queue.new(10, 5, 60)
		solos(queue, 1, 4)
		assert(queue:takeReady(100) == nil and queue:secondsLeft(100) == nil, "4 is too few")
		solos(queue, 5, 5)
		assert(queue:takeReady(100) == nil, "launched too early")
		assert(queue:secondsLeft(100) == 60, `{queue:secondsLeft(100)} seconds left`)
		assert(queue:takeReady(159) == nil, "launched at 59 seconds")
		local groups = queue:takeReady(160)
		assert(groups and #groups == 5, "didn't launch at 60 seconds")
	end,

	["dropping below 5 stops the countdown, and it restarts at 60"] = function()
		local queue = Queue.new(10, 5, 60)
		solos(queue, 1, 5)
		queue:takeReady(0)
		queue:remove(5)
		assert(queue:secondsLeft(30) == nil, "still counting with 4")
		solos(queue, 6, 6)
		queue:takeReady(30)
		assert(queue:secondsLeft(30) == 60, `{queue:secondsLeft(30)} seconds left`)
	end,

	["a group that doesn't fit is refused whole"] = function()
		local queue = Queue.new(10, 5, 60)
		solos(queue, 1, 6)
		assert(queue:add({ 11, 12, 13, 14, 15 }) == false, "11 players got in")
		assert(queue:count() == 6 and not queue:has(11), "part of the group got in")
	end,

	["a player can't be in twice"] = function()
		local queue = Queue.new(10, 5, 60)
		queue:add({ 1, 2 })
		assert(queue:add({ 2, 3 }) == false and queue:count() == 2, "2 is in twice")
	end,

	["removing one member removes the group"] = function()
		local queue = Queue.new(10, 5, 60)
		queue:add({ 1, 2, 3 })
		queue:add({ 4 })
		queue:remove(2)
		assert(queue:count() == 1 and queue:has(4) and not queue:has(1), "wrong players left")
	end,

	["after a launch the queue starts over"] = function()
		local queue = Queue.new(10, 5, 60)
		solos(queue, 1, 5)
		queue:takeReady(0)
		queue:takeReady(60)
		assert(queue:count() == 0 and queue:secondsLeft(60) == nil, "not empty")
		solos(queue, 1, 5)
		assert(queue:takeReady(61) == nil and queue:secondsLeft(61) == 60, "kept the old countdown")
	end,
}
