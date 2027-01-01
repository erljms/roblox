-- Tests for src/shared/MatchRecords.luau, with a fake store in place of Roblox's MemoryStore.

local MatchRecords = require("../src/shared/MatchRecords")

-- Fails the first `failures` calls, then works.
local function fakeMap(failures: number?): MatchRecords.Map & { calls: number }
	local values: { [string]: any } = {}
	local left = failures or 0
	local map = { calls = 0 }
	local function call()
		map.calls += 1
		if left > 0 then
			left -= 1
			error("store is down")
		end
	end
	function map:GetAsync(key)
		call()
		return values[key]
	end
	function map:SetAsync(key, value, _expiry)
		call()
		values[key] = value
		return true
	end
	function map:UpdateAsync(key, change, _expiry)
		call()
		local value = change(values[key])
		if value ~= nil then
			values[key] = value
		end
		return value
	end
	function map:RemoveAsync(key)
		call()
		values[key] = nil
	end
	return map :: any
end

local function new(matches: MatchRecords.Map?, players: MatchRecords.Map?)
	return MatchRecords.new(matches or fakeMap(), players or fakeMap(), {
		expiry = 10800,
		tries = 3,
		pause = function() end,
	})
end

return {
	["a match is claimed by one server only"] = function()
		local records = new()
		assert(records:create("m", { { 1, 2 }, { 3 } }), "not created")
		local record = records:claim("m", "serverA")
		assert(record and record.teams[1][2] == 2 and record.teams[2][1] == 3, "wrong teams")
		local second, problem = records:claim("m", "serverB")
		assert(second == nil and problem == "Claimed", `second claim got {problem}`)
	end,

	["the match knows everyone's class"] = function()
		local records = new()
		assert(records:create("m", { { 1, 2 } }, { ["1"] = "Medic" }))
		local record = assert(records:claim("m", "serverA"))
		assert(record.classes and record.classes["1"] == "Medic" and record.classes["2"] == nil)
	end,

	["the same server can claim again, in case the first answer got lost"] = function()
		local records = new()
		records:create("m", { { 1 } })
		records:claim("m", "serverA")
		assert(records:claim("m", "serverA") ~= nil, "refused its own match")
	end,

	["claiming a match that doesn't exist"] = function()
		local record, problem = new():claim("m", "serverA")
		assert(record == nil and problem == "Missing", `got {problem}`)
	end,

	["only a match's own players can rejoin it, until it closes"] = function()
		local records = new()
		records:create("m", { { 1 } })
		records:remember(1, "m")
		records:remember(2, "m")
		assert(records:findFor(1) == "m", "player can't rejoin")
		assert(records:findFor(2) == nil, "a stranger can rejoin")
		assert(records:findFor(3) == nil, "someone without a match can rejoin")
		records:close("m")
		assert(records:findFor(1) == nil, "can rejoin a closed match")
	end,

	["a store that is down doesn't look like a match that ended"] = function()
		local function isSure(matches: MatchRecords.Map?, players: MatchRecords.Map?): boolean
			local found, sure = new(matches, players):findFor(1)
			assert(found == nil, "found a match")
			return sure
		end
		assert(isSure(nil, nil), "unsure without a match")
		assert(not isSure(nil, fakeMap(99)), "sure while the player can't be looked up")
		local matches, players = fakeMap(), fakeMap()
		local records = new(matches, players)
		records:create("m", { { 1 } })
		records:remember(1, "m")
		local _, sure = records:findFor(1)
		assert(sure, "unsure about a match that is there")
		assert(not isSure(fakeMap(99), players), "sure while the match can't be looked up")
	end,

	["closing an old match leaves the newer one alone"] = function()
		local records = new()
		records:create("old", { { 1 } })
		records:remember(1, "old")
		records:create("new", { { 1 } })
		records:remember(1, "new")
		records:close("old")
		assert(records:findFor(1) == "new", "lost the new match")
	end,

	["a store that fails twice works on the third try"] = function()
		assert(new(fakeMap(2)):create("m", { { 1 } }), "gave up too early")
	end,

	["a store that stays down gives up after three tries"] = function()
		local matches = fakeMap(99)
		local records = new(matches)
		assert(records:create("m", { { 1 } }) == false, "claimed it worked")
		assert(matches.calls == 3, `tried {matches.calls} times`)
		local record, problem = records:claim("m", "serverA")
		assert(record == nil and problem == "StoreFailed", `got {problem}`)
		records:close("m")
	end,

	["a forgotten player can't rejoin, but the others can"] = function()
		local records = new()
		records:create("m", { { 1, 2 } })
		records:remember(1, "m")
		records:remember(2, "m")
		records:forget(1)
		assert(records:findFor(1) == nil, "can still rejoin")
		assert(records:findFor(2) == "m", "lost the teammate's match")
	end,

	["forgetting survives a store that is down"] = function()
		local players = fakeMap(99)
		new(nil, players):forget(1)
		assert(players.calls == 3, `tried {players.calls} times`)
	end,
}
