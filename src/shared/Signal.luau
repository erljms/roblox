--!strict
-- A small event: systems connect handlers to it, and fire() calls them all.

export type Signal<T> = {
	-- Returns a function that disconnects the handler.
	connect: (self: Signal<T>, handler: (T) -> ()) -> () -> (),
	fire: (self: Signal<T>, value: T) -> (),
}

type Connection<T> = { handler: (T) -> () }

local Signal = {}

function Signal.new<T>(): Signal<T>
	local connections: { Connection<T> } = {}

	return {
		connect = function(_self, handler)
			local connection = { handler = handler }
			table.insert(connections, connection)
			return function()
				local index = table.find(connections, connection)
				if index then
					table.remove(connections, index)
				end
			end
		end,

		fire = function(_self, value)
			-- Loop over a copy, because a handler may disconnect itself while running.
			for _, connection in table.clone(connections) do
				-- Each handler gets its own coroutine so one that errors or waits can't block the
				-- rest. task.spawn would do the same, but doesn't exist in the test runner.
				local thread = coroutine.create(connection.handler)
				local ok, problem = coroutine.resume(thread, value)
				if not ok then
					warn(debug.traceback(thread, tostring(problem)))
				end
			end
		end,
	}
end

return Signal
