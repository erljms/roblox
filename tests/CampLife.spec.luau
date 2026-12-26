-- Tests for the merchant and the two dogs: where they walk, how they move, and that they leave in time.

local BigDogShape = require("../src/shared/Island/BigDogShape")
local CampLife = require("../src/shared/Island/CampLife")
local CampPaths = require("../src/shared/Island/CampPaths")
local CampShape = require("../src/shared/Island/CampShape")
local CampTrips = require("../src/shared/Island/CampTrips")
local Config = require("../src/shared/Config/Island")
local ResourceSpots = require("../src/shared/Island/ResourceSpots")
local RockPlants = require("../src/shared/Island/RockPlants")
local Scenery = require("../src/shared/Island/Scenery")
local Shape = require("../src/shared/Island/Shape")
local Surface = require("../src/shared/Island/Surface")
local Typhoon = require("../src/shared/Config/Typhoon")
local Zones = require("../src/shared/Island/Zones")
local DogFace = require("../src/shared/Island/DogFace")
local DogRig = require("../src/shared/Island/DogRig")
local MerchantFaces = require("../src/shared/Island/MerchantFaces")
local MerchantShape = require("../src/shared/Island/MerchantShape")
local PeopleRig = require("../src/shared/Island/PeopleRig")
local PieceTurns = require("../src/shared/Island/PieceTurns")
local SmallDogShape = require("../src/shared/Island/SmallDogShape")

local STEP = 0.1

local function fromMiddle(at: { number }): number
	return math.sqrt(at[1] ^ 2 + at[2] ^ 2)
end

local BOTH_DOGS = { bigDog = BigDogShape, smallDog = SmallDogShape }
local ALL = { "merchant", "bigDog", "smallDog" }
-- The outside of each dog: its nose, its tail, and the bags and packs on the sides of the big one.
local EDGES = {
	bigDog = {
		{ 0, 3.55 },
		{ 0, 1.6 },
		{ -1.65, 0.8 },
		{ 1.65, 0.8 },
		{ -1.65, -1.7 },
		{ 1.65, -1.7 },
		{ 0, -3 },
		{ 0, 0 },
	},
	smallDog = { { 0, 1.6 }, { 0, 0.5 }, { 0, -0.4 }, { 0, -1.1 } },
}

local function edgesOf(dog: any, edges: { { number } }): { { number } }
	local x, z = math.sin(math.rad(dog.yaw)), math.cos(math.rad(dog.yaw))
	local spots = {}
	for index, edge in edges do
		local side, front = edge[1], edge[2]
		spots[index] = { dog.at[1] + z * side + x * front, dog.at[2] - x * side + z * front }
	end
	return spots
end

-- How far a place is from the big dog's body, from its middle line.
local function besideBigDog(spot: { number }, dog: any): number
	local nose, tail = edgesOf(dog, { { 0, 3.55 } })[1], edgesOf(dog, { { 0, -3 } })[1]
	local nearest = math.huge
	for share = 0, 1, 0.05 do
		local x = tail[1] + (nose[1] - tail[1]) * share
		local z = tail[2] + (nose[2] - tail[2]) * share
		nearest = math.min(nearest, CampPaths.distance(spot, { x, z }))
	end
	return nearest
end

-- Nobody may walk through the camp or through each other, except where they can't be seen.
local function checkRoom(now: any, words: string)
	for _, who in ALL do
		if CampTrips.fadeAt(now[who].at) == 1 then
			return
		end
	end
	for who, edges in EDGES do
		for _, spot in edgesOf(now[who], edges) do
			assert(CampPaths.room(spot) > 0, `the {who} walks into something, {words}`)
			local gap = CampPaths.distance(spot, now.merchant.at)
			assert(gap > 1, `the merchant touches the {who}, {words}, {gap}`)
			if who == "smallDog" then
				local beside = besideBigDog(spot, now.bigDog)
				assert(beside > 1.6, `the dogs touch, {words}, {beside}`)
			end
		end
	end
end

local function modelOf(name: string): any
	return MerchantShape.models[name]
		or BigDogShape.models[name]
		or SmallDogShape.models[name]
		or MerchantFaces.models[name]
end

return {
	["every part of them stays light"] = function()
		for _, list in
			{
				MerchantShape.models,
				BigDogShape.models,
				SmallDogShape.models,
				MerchantFaces.models,
			}
		do
			for name, model in list do
				assert(#model > 0 and #model <= 60, `{name} has {#model} pieces`)
				for _, piece in model do
					assert(piece.shape ~= "Ball", `{name} has a ball`)
					for _, side in piece.size do
						assert(side >= 0.05, `{name} has a piece that is too thin for Roblox`)
					end
				end
			end
		end
	end,

	["the merchant has another face every day"] = function()
		local seen: { [string]: boolean } = {}
		for day = 1, Typhoon.days do
			local face = MerchantFaces.pick(day, false)
			assert(MerchantFaces.looks[face], `there is no {face}`)
			assert(face ~= MerchantFaces.pick(day + 1, false), `day {day + 1} looks the same`)
			assert(face ~= MerchantFaces.pick(day, true), `day {day} looks worried without a storm`)
			seen[face] = true
		end
		seen[MerchantFaces.pick(1, true)] = true
		for name in MerchantFaces.looks do
			assert(seen[name], `{name} never shows`)
		end
	end,

	["they walk around the tents, crates and logs"] = function()
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			local now = CampLife.day(time)
			local merchant = now.merchant
			-- Only the log to sit on may be under the merchant.
			if merchant.activity ~= "Sit" then
				local room = CampPaths.room(merchant.at)
				assert(room > 0.9, `the merchant has {room} studs at {time}`)
			end
			checkRoom(now, `at {time}`)
			for who, edges in EDGES do
				for _, spot in edgesOf((now :: any)[who], edges) do
					assert(fromMiddle(spot) < 28, `the {who} leaves the camp at {time}`)
				end
			end
		end
	end,

	["the big dog is calm and the small dog is lively"] = function()
		local spent = { bigDog = {}, smallDog = {} } :: { [string]: { [string]: number } }
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			for who, times in spent do
				local activity = (CampLife.day(time) :: any)[who].activity
				times[activity] = (times[activity] or 0) + STEP / CampLife.LOOP_SECONDS
			end
		end
		local big, small = spent.bigDog, spent.smallDog
		assert(big.Rest + big.Nap + big.Sit > 0.5, "the big dog hardly rests")
		assert(big.Run == nil and big.Bark == nil)
		assert(small.Run > 0.2, `the small dog runs only {small.Run} of the time`)
		assert(small.Nap == nil and small.Rest == nil and small.Sit < 0.3)
		for _, activity in { "Sniff", "Bark", "Play" } do
			assert(small[activity], `the small dog never does {activity}`)
		end
	end,

	["the faces move slowly and never jump"] = function()
		local step = 1 / 30
		local function check(name: string, before: any, now: any)
			for index, item in now do
				local last = before[index]
				if last and last.model == item.model and #now == #before then
					local moved = 0
					for axis = 1, 3 do
						moved = math.max(moved, math.abs(item.place[axis] - last.place[axis]))
					end
					assert(moved < 0.04, `{item.model} of {name} jumps {moved}`)
				end
			end
		end
		local head = { place = { 0, 0, 0 }, turn = PieceTurns.turnY(0) }
		for name in MerchantFaces.looks do
			local before: any = {}
			local changes = false
			for time = 1000, 1012, step do
				local now: any = MerchantFaces.place(MerchantFaces.look(name, time), head, time)
				check(name, before, now)
				if #before == #now then
					for index, item in now do
						changes = changes or item.place[2] ~= before[index].place[2]
					end
				end
				before = now
			end
			assert(changes, `{name} never moves`)
		end
		for who, dog in BOTH_DOGS do
			for _, activity in { "Look", "Sit", "Nap", "Walk" } do
				local before: any = {}
				for time = 1000, 1012, step do
					local state: any = { activity = activity, seconds = time, walked = time * 2 }
					local look = DogFace.look(dog, state, time)
					local now: any = DogFace.place(dog, look, head, state, time)
					check(who, before, now)
					before = now
				end
			end
		end
	end,

	["everybody blinks, and the big dog sleeps with closed eyes"] = function()
		local head = { place = { 0, 0, 0 }, turn = PieceTurns.turnY(0) }
		local open, closed = 0, math.huge
		for time = 0, 10, 1 / 30 do
			local look = MerchantFaces.look("FaceShy", time)
			for _, item in MerchantFaces.place(look, head, time) do
				if item.model == "FaceDark" then
					local tall = (item.size :: any)[2]
					open, closed = math.max(open, tall), math.min(closed, tall)
					break
				end
			end
		end
		assert(open > 0.25 and closed < 0.08, `the eyes are between {closed} and {open} high`)

		local state: any = { activity = "Nap", seconds = 0, walked = 0 }
		local nap = DogFace.look(BigDogShape, state, 0)
		assert(nap.asleep == 1 and nap.tongue == 0)
		state.activity = "Look"
		assert(DogFace.look(BigDogShape, state, 0).asleep == 0)
	end,

	["no face of the merchant looks angry"] = function()
		for name, look in MerchantFaces.looks do
			-- Brows that go down to the nose.
			assert(look.browRoll < 0, `{name} frowns`)
			assert(look.smile > 0 or name == "FaceWorried", `{name} doesn't smile`)
		end
		assert(MerchantFaces.looks.FaceGrumpy == nil)
	end,

	["the paws of a dog are on the ground"] = function()
		for _, dog in BOTH_DOGS do
			for _, activity in { "Look", "Sit", "Rest", "Nap", "Play", "Eat" } do
				local state: any = { activity = activity, seconds = 0, walked = 0 }
				local pose = DogRig.pose(dog, state)
				for _, item in (DogRig.place(dog, pose, {})) do
					if string.find(item.model, "Leg") then
						-- The sole is a leg's length away from the joint, and a paw sticks out in front.
						local turn, long = item.turn, dog.joints.hips[2]
						local sole = item.place[2] - turn[2][2] * long
						local low = sole - math.abs(turn[2][3]) * dog.joints.paw
						assert(math.abs(low) < 0.12, `{item.model} is {low} high in {activity}`)
					end
				end
			end
		end
	end,

	["nobody jumps, also when the day starts again"] = function()
		local before = CampLife.day(0)
		for time = STEP, CampLife.LOOP_SECONDS * 2, STEP do
			local now = CampLife.day(time)
			for _, who in ALL do
				local moved = CampPaths.distance((before :: any)[who].at, (now :: any)[who].at)
				assert(moved < 1, `the {who} jumps {moved} at {time}`)
			end
			before = now
		end
	end,

	["the merchant does every job and feeds the dogs while they eat"] = function()
		local jobs, fed = {}, 0
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			local now = CampLife.day(time)
			jobs[now.merchant.activity] = true
			if now.merchant.activity == "Feed" then
				fed += 1
				assert(now.bigDog.activity == "Eat", `the big dog isn't there at {time}`)
			end
		end
		assert(fed > 0)
		for _, job in { "Walk", "Feed", "Sweep", "Greet", "Arrange", "Check", "Tend", "Sit" } do
			assert(jobs[job], `never does {job}`)
		end
	end,

	["they are gone before the shop closes, whenever the siren sounds"] = function()
		for time = 0, CampLife.LOOP_SECONDS, 0.5 do
			local plan = CampTrips.plan(time)
			assert(plan.goneAt <= Config.shop.leaveSeconds, `it takes {plan.goneAt} at {time}`)
			local start, day = CampTrips.leaving(plan, 0), CampLife.day(time)
			assert(CampPaths.distance(start.merchant.at, day.merchant.at) < 0.01, `at {time}`)
			assert(CampPaths.distance(start.bigDog.at, day.bigDog.at) < 0.01, `at {time}`)
			assert(CampPaths.distance(start.smallDog.at, day.smallDog.at) < 0.01, `at {time}`)
			local before = start
			for seconds = STEP, plan.goneAt, STEP do
				local now = CampTrips.leaving(plan, seconds)
				for _, who in ALL do
					local moved = CampPaths.distance((before :: any)[who].at, (now :: any)[who].at)
					assert(moved < 1.7, `the {who} jumps {moved}, {seconds} after {time}`)
				end
				before = now
			end
			local gone = CampTrips.leaving(plan, plan.goneAt)
			assert(gone.isGone)
			for _, who in ALL do
				assert(CampTrips.fadeAt((gone :: any)[who].at) > 0.99, `the {who} still shows`)
			end
			assert(CampTrips.leaving(plan, 1000).isGone)
		end
	end,

	["the merchant puts out the fire, packs the stall, shuts the tent and then leaves"] = function()
		local jobs = { "Douse", "Pack", "Close", "Load" }
		for time = 0, CampLife.LOOP_SECONDS, 1 do
			local plan = CampTrips.plan(time)
			local done = 0
			for seconds = 0, plan.goneAt, STEP do
				local merchant = CampTrips.leaving(plan, seconds).merchant
				if merchant.activity == "Walk" then
					continue
				end
				if merchant.activity ~= jobs[done] then
					done += 1
				end
				assert(merchant.activity == jobs[done], `{merchant.activity} is job {done}`)
				local tool = PeopleRig.tools[merchant.activity]
				assert(tool == nil or MerchantShape.models[tool], `there is no {tool}`)
				PeopleRig.merchant(PeopleRig.merchantPose(merchant), nil, tool)
			end
			assert(done == #jobs, `only {done} jobs at {time}`)

			assert(#plan.stages == #CampShape.packing)
			for index, at in plan.stages do
				-- The camp changes while the merchant is busy with it, not before.
				local merchant = CampTrips.leaving(plan, at).merchant
				assert(merchant.activity == jobs[index], `stage {index} during {merchant.activity}`)
			end
		end
	end,

	["the merchant has room on the way out, also when the tent is shut"] = function()
		for time = 0, CampLife.LOOP_SECONDS, 1 do
			local plan = CampTrips.plan(time)
			for seconds = 0, plan.goneAt, STEP do
				local at = CampTrips.leaving(plan, seconds).merchant.at
				-- Getting up from the log is the only exception.
				if seconds > 1.5 then
					assert(CampPaths.room(at) > 0.9, `too close, {seconds} after {time}`)
				end
				for _, solid in CampShape.solids.TiedCurtains do
					local x, z = at[1] - solid.place[1], at[2] - solid.place[3]
					local isInside = math.abs(x) < solid.size[1] / 2
						and math.abs(z) < solid.size[3] / 2
					assert(not isInside, `in the curtains, {seconds} after {time}`)
				end
			end
		end
	end,

	["the camp ends closed when it is packed"] = function()
		assert(CampShape.packing[#CampShape.packing] == CampShape.looks.Closed)
		for index, look in CampShape.packing do
			assert(not look.fireBurns, `the fire burns in stage {index}`)
			for _, name in look.models do
				assert(CampShape.models[name], `stage {index} needs {name}`)
			end
		end
	end,

	["they are in the hills before the typhoon starts"] = function()
		assert(Config.shop.leaveSeconds < Typhoon.sirenBefore)
	end,

	["they come down from the hills and unpack before the day starts"] = function()
		local jobs = { "Load", "Close", "Pack", "Tend" }
		local done = 0
		local before = CampTrips.arriving(0)
		assert(before.hasPacks)
		for seconds = 0, CampTrips.ARRIVE_SECONDS, STEP do
			local now = CampTrips.arriving(seconds)
			for _, who in ALL do
				local moved = CampPaths.distance((before :: any)[who].at, (now :: any)[who].at)
				assert(moved < 1.7, `the {who} jumps {moved} at {seconds}`)
			end
			before = now
			local activity = now.merchant.activity
			if activity ~= "Walk" and activity ~= jobs[done] then
				done += 1
				assert(activity == jobs[done], `{activity} is job {done}`)
			end
		end
		assert(done == #jobs, `only {done} jobs`)
		assert(not before.hasPacks)
		assert(#CampTrips.unpackStages == #CampShape.unpacking)
		assert(CampShape.unpacking[#CampShape.unpacking] == CampShape.looks.Open)
	end,

	["they don't walk into the camp or each other on their trips"] = function()
		for seconds = 0, CampTrips.ARRIVE_SECONDS, STEP do
			checkRoom(CampTrips.arriving(seconds), `{seconds} after they set off`)
		end
		for time = 0, CampLife.LOOP_SECONDS, 1 do
			local plan = CampTrips.plan(time)
			for seconds = 0, plan.goneAt, STEP do
				checkRoom(CampTrips.leaving(plan, seconds), `{seconds} after a siren at {time}`)
			end
		end
	end,

	["they don't walk through the rocks around the camp"] = function()
		local spots = {}
		for seconds = 0, CampTrips.ARRIVE_SECONDS, 0.25 do
			local now = CampTrips.arriving(seconds)
			table.insert(spots, now.merchant.at)
			table.insert(spots, now.bigDog.at)
			table.insert(spots, now.smallDog.at)
		end
		for time = 0, CampLife.LOOP_SECONDS, 0.5 do
			table.insert(spots, CampLife.day(time).bigDog.at)
		end
		for _, at in spots do
			local x, z = Config.shop.x + at[2], Config.shop.z - at[1]
			local cellX, cellZ = Scenery.cellAt(x, z)
			for nearX = cellX - 1, cellX + 1 do
				for nearZ = cellZ - 1, cellZ + 1 do
					for _, plant in Scenery.plantsIn(nearX, nearZ) do
						if RockPlants[plant.kind] and plant.kind ~= "Pebbles" then
							local gap = Shape.distance(x, z, plant.x, plant.z)
							assert(gap > 3.5, `{plant.kind} at {plant.x}, {plant.z}, {gap}`)
						end
					end
				end
			end
		end
	end,

	["the trail goes from the camp to dry hills, and stays free"] = function()
		local trail = Config.shop.trail
		local ends = trail[#trail]
		assert(Zones.areaAt(ends.x, ends.z) == "Hills")
		for index = 2, #trail do
			local a, b = trail[index - 1], trail[index]
			for share = 0, 1, 0.05 do
				local x, z = a.x + (b.x - a.x) * share, a.z + (b.z - a.z) * share
				local y, slope = Shape.heightAt(x, z), Shape.slopeAt(x, z)
				assert(slope < 45, `it is {slope} steep at {x}, {z}`)
				assert(Shape.distanceToRiver(x, z) > 45, "it gets wet feet")
				assert(not Zones.canBuildAt(x, y + 1, z), `a house can stand at {x}, {z}`)
				local soil = Surface.materialAt(x, z, y, slope)
				assert(soil == "Ground" or soil == "Mud", `{soil} at {x}, {z}`)
			end
		end
		for _, kind in { "Kahoy", "Bato", "Kogon", "Kamote" } do
			for _, spot in ResourceSpots.pick(kind :: any, 5) do
				local away = Shape.distanceToPath(trail, spot.x, spot.z)
				assert(away >= Config.spots.clearOfTrail, `{kind} is {away} from the trail`)
			end
		end
		assert(CampTrips.fadeAt(CampTrips.arriving(0).merchant.at) == 1, "they appear at once")
		assert(CampTrips.fadeAt({ 0, 0 }) == 0)
	end,

	["the big dog walks at the side of the merchant"] = function()
		-- Beside means about as far ahead, and one or two steps away.
		local function checkBeside(now: any, words: string)
			local yaw = math.rad(now.merchant.yaw)
			local x = now.bigDog.at[1] - now.merchant.at[1]
			local z = now.bigDog.at[2] - now.merchant.at[2]
			local ahead = x * math.sin(yaw) + z * math.cos(yaw)
			local side = math.abs(x * math.cos(yaw) - z * math.sin(yaw))
			assert(math.abs(ahead) < 0.5, `the big dog is {ahead} ahead, {words}`)
			assert(side > 2.8 and side < 4, `the big dog is {side} away, {words}`)
			local turn = (now.bigDog.yaw - now.merchant.yaw + 180) % 360 - 180
			assert(math.abs(turn) < 5, `they walk in different ways, {words}`)
		end
		local plan = CampTrips.plan(30)
		for seconds = plan.offAt, plan.goneAt - STEP, STEP do
			checkBeside(CampTrips.leaving(plan, seconds), `{seconds} after the siren`)
		end
		for seconds = 0, CampTrips.ARRIVE_SECONDS, STEP do
			local now = CampTrips.arriving(seconds)
			if now.merchant.activity ~= "Walk" then
				break
			end
			checkBeside(now, `{seconds} after they set off`)
		end
		local together = 0
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			local now = CampLife.day(time)
			local apart = CampPaths.distance(now.merchant.at, now.bigDog.at)
			local isWalking = now.merchant.activity == "Walk" and now.bigDog.activity == "Walk"
			if isWalking and apart < 3.6 then
				checkBeside(now, `at {time}`)
				together += STEP
			end
		end
		assert(together > 2.5, `they walk together for only {together} seconds in the camp`)
	end,

	["they walk back to where their day starts"] = function()
		assert(fromMiddle(CampTrips.arriving(0).merchant.at) > 41, "they appear out of nothing")
		local last, first = CampTrips.arriving(CampTrips.ARRIVE_SECONDS), CampLife.day(0)
		assert(CampPaths.distance(last.merchant.at, first.merchant.at) < 0.01)
		assert(CampPaths.distance(last.bigDog.at, first.bigDog.at) < 0.01)
		assert(CampPaths.distance(last.smallDog.at, first.smallDog.at) < 0.01)
	end,

	["every activity has a pose with parts that exist"] = function()
		for time = 0, CampLife.LOOP_SECONDS, 0.5 do
			local now = CampLife.day(time)
			local tool = PeopleRig.tools[now.merchant.activity]
			local person = PeopleRig.merchant(PeopleRig.merchantPose(now.merchant), nil, tool)
			local face = MerchantFaces.look(MerchantFaces.pick(1, false), time)
			local lists = { person, MerchantFaces.place(face, person[2], time) }
			for who, dog in BOTH_DOGS do
				local state = (now :: any)[who]
				local pose = DogRig.pose(dog, state)
				local parts, head = DogRig.place(dog, pose, {})
				table.insert(lists, parts)
				local look = DogFace.look(dog, state, time)
				table.insert(lists, DogFace.place(dog, look, head, state, time))
			end
			assert(person[2].model == "Head" and #person == if tool then 10 else 9)
			for _, list in lists do
				for _, item in list do
					assert(modelOf(item.model), `there is no {item.model}`)
				end
			end
		end
	end,

	["the merchant sits with both feet on the ground"] = function()
		local state: any = { at = { 0, 0 }, yaw = 0, activity = "Sit", seconds = 3, walked = 0 }
		local feet = 0
		for _, item in PeopleRig.merchant(PeopleRig.merchantPose(state)) do
			if item.model == "Shin" then
				feet += 1
				-- The sole is 1 stud below the knee.
				local sole = item.place[2] - item.turn[2][2]
				assert(math.abs(sole) < 0.05, `the foot is {sole} above the ground`)
				assert(item.turn[2][2] > 0.99, "the foot isn't flat")
			end
		end
		assert(feet == 2)
		local seat = 0
		for _, piece in CampShape.models.Seats do
			seat = math.max(seat, piece.y + piece.size[2] / 2)
		end
		local hips = 2 + PeopleRig.merchantPose(state).lift
		-- Half a thigh is 0.46.
		assert(math.abs(hips - 0.46 - seat) < 0.06, `the log is {seat} high, the hips {hips}`)
	end,

	["standing still, they have the size they were drawn with"] = function()
		local state: any = { at = { 0, 0 }, yaw = 0, activity = "None", seconds = 0, walked = 0 }
		local head = PeopleRig.merchant(PeopleRig.merchantPose(state))[2]
		assert(math.abs(head.place[2] - 4.1) < 0.01, `the neck is at {head.place[2]}`)
		for _, item in (DogRig.place(BigDogShape, DogRig.pose(BigDogShape, state), {})) do
			if item.model == "BigDogBody" then
				-- A player's chest is between 2 and 4 studs.
				local back = 0
				for _, piece in BigDogShape.models.BigDogBody do
					back = math.max(back, item.place[2] + piece.y + piece.size[2] / 2)
				end
				assert(back > 2.8 and back < 3.8, `the back of the big dog is {back} high`)
			end
		end
	end,
}
