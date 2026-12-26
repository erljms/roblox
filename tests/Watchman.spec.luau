-- Tests for the watchman on the siren tower: where he goes, what he does, and that his hands reach.

local MerchantFaces = require("../src/shared/Island/MerchantFaces")
local PeopleRig = require("../src/shared/Island/PeopleRig")
local SirenTowerShape = require("../src/shared/Island/SirenTowerShape")
local Watchman = require("../src/shared/Island/Watchman")
local WatchmanShape = require("../src/shared/Island/WatchmanShape")

local LONG_AGO = math.huge
local STEP = 0.05

-- Half as wide as his body.
local BODY = 0.6

local function placedOf(state: Watchman.State): { PeopleRig.Placed }
	return PeopleRig.merchant(Watchman.pose(state), Watchman.face(state), Watchman.tool(state))
end

-- Where the end of an arm is, in the space of the platform. `y` is above its floor.
local function handOf(state: Watchman.State, isRight: boolean): { number }
	local arms: { PeopleRig.Placed } = {}
	for _, item in placedOf(state) do
		if item.model == "Arm" then
			table.insert(arms, item)
		end
	end
	local arm = if arms[1].place[1] > 0 == isRight then arms[1] else arms[2]
	local x = arm.place[1] - 1.6 * arm.turn[1][2]
	local y = arm.place[2] - 1.6 * arm.turn[2][2]
	local z = arm.place[3] - 1.6 * arm.turn[3][2]
	local yaw = math.rad(state.yaw)
	return {
		state.x + math.cos(yaw) * x + math.sin(yaw) * z,
		y,
		state.z - math.sin(yaw) * x + math.cos(yaw) * z,
	}
end

local function expectOnPlatform(state: Watchman.State)
	local edge = SirenTowerShape.PLATFORM - BODY
	assert(math.abs(state.x) < edge and math.abs(state.z) < edge, "he is over the edge")
	local cabin = SirenTowerShape.CABIN
	local isInWall = math.max(math.abs(state.x), math.abs(state.z)) < cabin + BODY
		and math.max(math.abs(state.x), math.abs(state.z)) > cabin - BODY
	-- The door is in the middle of the front.
	assert(not isInWall or (math.abs(state.x) < 0.3 and state.z > 0), "he is in a wall")
end

return {
	["the watchman looks out on every side, with and without binoculars"] = function()
		local seen: { [string]: boolean } = {}
		for now = 0, 200, STEP do
			local state = Watchman.at("Watch", LONG_AGO, now)
			expectOnPlatform(state)
			seen[state.activity] = true
			if state.activity == "Binoculars" then
				seen[`{math.round(state.yaw / 90) % 4}`] = true
				assert(Watchman.tool(state) == "Binoculars")
			else
				assert(Watchman.tool(state) == nil, "he carries them around")
			end
		end
		for _, name in { "Look", "Binoculars", "Walk", "0", "1", "2", "3" } do
			assert(seen[name], `never: {name}`)
		end
	end,

	["he never jumps from one place to another"] = function()
		-- { mode, how long it lasts }
		local days = { { "Watch", 37 }, { "Siren", 60 }, { "Storm", 50 }, { "Watch", 90 } }
		for offset = 0, 70, 3.3 do
			local now = 1000 + offset
			local before = Watchman.at("Watch", LONG_AGO, now)
			for index, part in days do
				local mode, seconds = part[1] :: Watchman.Mode, part[2] :: number
				for since = 0, seconds, STEP do
					now += STEP
					local state = Watchman.at(mode, if index == 1 then LONG_AGO else since, now)
					expectOnPlatform(state)
					local moved = math.sqrt((state.x - before.x) ^ 2 + (state.z - before.z) ^ 2)
					assert(moved < 14 * STEP, `{moved} studs in {STEP} seconds, in {mode}`)
					before = state
				end
			end
		end
	end,

	["he cranks the siren within 3 seconds, wherever he was"] = function()
		for now = 0, 100, 0.7 do
			assert(Watchman.at("Siren", 3, now + 3).activity == "Crank", `at {now}`)
		end
		assert(Watchman.at("Siren", LONG_AGO, 5).activity == "Crank", "for someone who joins late")
	end,

	["his hand stays on the handle while it turns"] = function()
		local crank = SirenTowerShape.CRANK
		local turned: { [number]: boolean } = {}
		for since = 5, 9, STEP do
			local state = Watchman.at("Siren", since, 500 + since)
			local angle = Watchman.crankAngle(state)
			turned[math.floor(angle / 90) % 4] = true
			local grip = Watchman.gripAt(angle)
			local hand = handOf(state, true)
			local gap = math.sqrt(
				(hand[1] - grip[1]) ^ 2 + (hand[2] - grip[2]) ^ 2 + (hand[3] - grip[3]) ^ 2
			)
			assert(gap < 0.35, `his hand is {gap} from the handle at {angle} degrees`)
			assert(grip[2] > 0 and grip[3] < crank.z + 1, "the handle is somewhere else")
		end
		for quarter = 0, 3 do
			assert(turned[quarter], "it doesn't go all the way around")
		end
		assert(Watchman.crankAngle(Watchman.at("Watch", LONG_AGO, 9)) == 0, "it turns by itself")
	end,

	["he holds the binoculars to his eyes with both hands"] = function()
		for now = 0, 100, STEP do
			local state = Watchman.at("Watch", LONG_AGO, now)
			if state.activity ~= "Binoculars" then
				continue
			end
			local right, left = handOf(state, true), handOf(state, false)
			local apart = math.sqrt((right[1] - left[1]) ^ 2 + (right[3] - left[3]) ^ 2)
			assert(apart > 0.5 and apart < 1.4, `his hands are {apart} apart`)
			-- His eyes are 4.8 studs above his feet.
			assert(math.abs(right[2] - 4.7) < 0.35, `his hand is {right[2]} high`)
		end
	end,

	["he crouches inside the cabin in a typhoon"] = function()
		local state = Watchman.at("Storm", 5, 100)
		assert(state.activity == "Crouch", state.activity)
		local inside = SirenTowerShape.CABIN - BODY
		assert(math.abs(state.x) < inside and math.abs(state.z) < inside, "he is outside")
		local hips = placedOf(state)[1].place[2]
		assert(hips < 1.4, `his hips are {hips} high`)
		for _, item in placedOf(state) do
			if item.model == "Shin" then
				-- The sole is a stud below the knee.
				assert(math.abs(item.place[2] - 1) < 0.15, `a foot is {item.place[2] - 1} up`)
			end
		end
	end,

	["the weather decides what he does"] = function()
		assert(Watchman.modeOf("Calm") == "Watch" and Watchman.modeOf("Signs") == "Watch")
		assert(Watchman.modeOf("Siren") == "Siren")
		assert(Watchman.modeOf("Typhoon") == "Storm" and Watchman.modeOf("Eye") == "Storm")
		assert(Watchman.modeOf("Receding") == "Watch" and Watchman.modeOf("Drought") == "Watch")
	end,

	["every part of the watchman exists and stays light"] = function()
		for _, mode in { "Watch", "Siren", "Storm" } :: { Watchman.Mode } do
			for since = 0, 80, 0.5 do
				for _, item in placedOf(Watchman.at(mode, since, since)) do
					assert(
						WatchmanShape.models[item.model] or MerchantFaces.stills[item.model],
						`there is no {item.model}`
					)
				end
			end
		end
		assert(WatchmanShape.models[Watchman.CRANK], "there is no handle")
		for name, model in WatchmanShape.models do
			assert(#model > 0 and #model <= 40, `{name} has {#model} pieces`)
			for _, piece in model do
				for _, side in piece.size do
					assert(side >= 0.05, `{name} has a piece that is too thin for Roblox`)
				end
			end
		end
	end,
}
