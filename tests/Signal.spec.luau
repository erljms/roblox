-- Tests for src/shared/Signal.luau.

local Signal = require("../src/shared/Signal")

return {
	["every connected handler gets the value"] = function()
		local signal = Signal.new() :: Signal.Signal<number>
		local first, second = 0, 0
		signal:connect(function(value)
			first = value
		end)
		signal:connect(function(value)
			second = value
		end)
		signal:fire(7)
		assert(first == 7 and second == 7, `got {first} and {second}`)
	end,

	["a disconnected handler gets nothing"] = function()
		local signal = Signal.new() :: Signal.Signal<number>
		local calls = 0
		local disconnect = signal:connect(function()
			calls += 1
		end)
		disconnect()
		disconnect()
		signal:fire(1)
		assert(calls == 0, `called {calls} times`)
	end,

	["disconnecting inside a handler doesn't skip the next one"] = function()
		local signal = Signal.new() :: Signal.Signal<number>
		local secondCalls = 0
		local disconnect: () -> ()
		disconnect = signal:connect(function()
			disconnect()
		end)
		signal:connect(function()
			secondCalls += 1
		end)
		signal:fire(1)
		signal:fire(2)
		assert(secondCalls == 2, `called {secondCalls} times`)
	end,

	["connecting the same function twice keeps them separate"] = function()
		local signal = Signal.new() :: Signal.Signal<number>
		local calls = 0
		local function handler()
			calls += 1
		end
		local disconnectFirst = signal:connect(handler)
		signal:connect(handler)
		disconnectFirst()
		disconnectFirst()
		signal:fire(1)
		assert(calls == 1, `called {calls} times`)
	end,

	["a handler that errors doesn't stop the others"] = function()
		local signal = Signal.new() :: Signal.Signal<number>
		local calls = 0
		signal:connect(function()
			error("this warning is expected")
		end)
		signal:connect(function()
			calls += 1
		end)
		signal:fire(1)
		assert(calls == 1, `called {calls} times`)
	end,

	["a handler that waits doesn't hold up the others"] = function()
		local signal = Signal.new() :: Signal.Signal<number>
		local calls = 0
		signal:connect(function()
			coroutine.yield()
		end)
		signal:connect(function()
			calls += 1
		end)
		signal:fire(1)
		assert(calls == 1, `called {calls} times`)
	end,
}
