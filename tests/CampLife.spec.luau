-- Tests for the merchant and the pig: where they walk, how they move, and that they leave in time.

local CampLife = require("../src/shared/Island/CampLife")
local CampPaths = require("../src/shared/Island/CampPaths")
local CampSpots = require("../src/shared/Island/CampSpots")
local CampShape = require("../src/shared/Island/CampShape")
local Config = require("../src/shared/Config/Island")
local MerchantFaces = require("../src/shared/Island/MerchantFaces")
local MerchantShape = require("../src/shared/Island/MerchantShape")
local PeopleRig = require("../src/shared/Island/PeopleRig")
local PigFaces = require("../src/shared/Island/PigFaces")
local PigShape = require("../src/shared/Island/PigShape")

local STEP = 0.1

local function fromMiddle(at: { number }): number
	return math.sqrt(at[1] ^ 2 + at[2] ^ 2)
end

-- The outside of the pig: its nose, its tail and the boxes on its sides.
local function pigEdges(pig: any): { { number } }
	local x, z = math.sin(math.rad(pig.yaw)), math.cos(math.rad(pig.yaw))
	local edges = {}
	for _, edge in
		{
			{ 0, 3.2 },
			{ 0, -2.5 },
			{ -1.9, 1 },
			{ 1.9, 1 },
			{ -1.9, -1.2 },
			{ 1.9, -1.2 },
			{ 0, 0 },
		}
	do
		local side, front = edge[1] * PigShape.scale, edge[2] * PigShape.scale
		table.insert(edges, { pig.at[1] + z * side + x * front, pig.at[2] - x * side + z * front })
	end
	return edges
end

local function modelOf(name: string): any
	return MerchantShape.models[name]
		or PigShape.models[name]
		or PigFaces.models[name]
		or MerchantFaces.models[name]
end

return {
	["every part of them stays light"] = function()
		for _, list in
			{ MerchantShape.models, PigShape.models, PigFaces.models, MerchantFaces.models }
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
		for day = 1, 300 do
			local face = MerchantFaces.pick(day, false)
			assert(MerchantFaces.models[face], `there is no {face}`)
			assert(face ~= MerchantFaces.pick(day + 1, false), `day {day + 1} looks the same`)
			assert(face ~= MerchantFaces.pick(day, true), `day {day} looks worried without a storm`)
			seen[face] = true
		end
		seen[MerchantFaces.pick(1, true)] = true
		for name in MerchantFaces.models do
			assert(seen[name], `{name} never shows`)
		end
	end,

	["they walk around the tents, crates and logs"] = function()
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			local now = CampLife.day(time)
			local merchant, pig = now.merchant, now.pig
			-- Only the log to sit on may be under the merchant.
			if merchant.activity ~= "Sit" then
				local room = CampPaths.room(merchant.at)
				assert(room > 0.9, `the merchant has {room} studs at {time}`)
			end
			for _, spot in pigEdges(pig) do
				assert(CampPaths.room(spot) > 0, `the pig walks into something at {time}`)
				assert(fromMiddle(spot) < 25, `the pig leaves the camp at {time}`)
				local gap = CampPaths.distance(merchant.at, spot)
				assert(gap > 1.2, `they touch at {time}, {gap}`)
			end
		end
	end,

	["the pig closes its eyes only for a nap"] = function()
		for _, activity in { "Walk", "Eat", "Sniff", "Look" } do
			assert(PigFaces.pick(activity) == "PigFaceHappy", activity)
		end
		assert(PigFaces.pick("Nap") == "PigFaceAsleep")
	end,

	["the pig stays on its leash"] = function()
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			local away = CampPaths.distance(CampLife.day(time).pig.at, CampSpots.post)
			assert(away < CampSpots.leash, `it is {away} away at {time}`)
			assert(away > 1.5, `it walks through its post at {time}`)
			local pig = CampLife.day(time).pig
			for _, spot in pigEdges(pig) do
				local gap = CampPaths.distance(spot, CampSpots.post)
				assert(gap > 0.6, `it bumps into its post at {time}`)
			end
			-- From the collar to the post, past the trough.
			local front = 1.6 * PigShape.scale
			local x = pig.at[1] + math.sin(math.rad(pig.yaw)) * front
			local z = pig.at[2] + math.cos(math.rad(pig.yaw)) * front
			for share = 0, 1, 0.05 do
				local side = math.abs(x + (CampSpots.post[1] - x) * share - CampSpots.trough[1])
				local ahead = math.abs(z + (CampSpots.post[2] - z) * share - CampSpots.trough[2])
				assert(side > 1.2 or ahead > 0.6, `the leash goes through the trough at {time}`)
			end
		end
	end,

	["nobody jumps, also when the day starts again"] = function()
		local before = CampLife.day(0)
		for time = STEP, CampLife.LOOP_SECONDS * 2, STEP do
			local now = CampLife.day(time)
			for _, who in { "merchant", "pig" } do
				local moved = CampPaths.distance((before :: any)[who].at, (now :: any)[who].at)
				assert(moved < 0.7, `the {who} jumps {moved} at {time}`)
			end
			before = now
		end
	end,

	["the merchant does every job and feeds the pig while it eats"] = function()
		local jobs, fed = {}, 0
		for time = 0, CampLife.LOOP_SECONDS, STEP do
			local now = CampLife.day(time)
			jobs[now.merchant.activity] = true
			if now.merchant.activity == "Feed" then
				fed += 1
				assert(now.pig.activity == "Eat", `the pig isn't there at {time}`)
			end
		end
		assert(fed > 0)
		for _, job in { "Walk", "Feed", "Sweep", "Greet", "Arrange", "Check", "Tend", "Sit" } do
			assert(jobs[job], `never does {job}`)
		end
	end,

	["they are gone before the shop closes, whenever the siren sounds"] = function()
		for time = 0, CampLife.LOOP_SECONDS, 0.5 do
			local plan = CampLife.plan(time)
			assert(plan.goneAt <= Config.shop.leaveSeconds, `it takes {plan.goneAt} at {time}`)
			local start, day = CampLife.leaving(plan, 0), CampLife.day(time)
			assert(CampPaths.distance(start.merchant.at, day.merchant.at) < 0.01, `at {time}`)
			assert(CampPaths.distance(start.pig.at, day.pig.at) < 0.01, `at {time}`)
			local before = start
			for seconds = STEP, plan.goneAt, STEP do
				local now = CampLife.leaving(plan, seconds)
				for _, who in { "merchant", "pig" } do
					local moved = CampPaths.distance((before :: any)[who].at, (now :: any)[who].at)
					assert(moved < 1.3, `the {who} jumps {moved}, {seconds} after {time}`)
				end
				before = now
			end
			local gone = CampLife.leaving(plan, plan.goneAt)
			assert(gone.isGone)
			-- Players see them until 41 studs away.
			assert(fromMiddle(gone.merchant.at) > 41 and fromMiddle(gone.pig.at) > 41)
			assert(CampLife.leaving(plan, 1000).isGone)
		end
	end,

	["they walk back to where their day starts"] = function()
		assert(fromMiddle(CampLife.arriving(0).merchant.at) > 41, "they appear out of nothing")
		local last, first = CampLife.arriving(CampLife.ARRIVE_SECONDS), CampLife.day(0)
		assert(CampPaths.distance(last.merchant.at, first.merchant.at) < 0.01)
		assert(CampPaths.distance(last.pig.at, first.pig.at) < 0.01)
		assert(last.isTied)
	end,

	["every activity has a pose with parts that exist"] = function()
		for time = 0, CampLife.LOOP_SECONDS, 0.5 do
			local now = CampLife.day(time)
			local tool = PeopleRig.tools[now.merchant.activity]
			local person = PeopleRig.merchant(
				PeopleRig.merchantPose(now.merchant),
				MerchantFaces.pick(1, false),
				tool
			)
			local pig = PeopleRig.pig(PeopleRig.pigPose(now.pig), PigFaces.pick(now.pig.activity))
			assert(#person == if tool then 11 else 10)
			assert(#pig == 9)
			for _, list in { person, pig } do
				for _, item in list do
					assert(modelOf(item.model), `there is no {item.model}`)
				end
			end
		end
	end,

	["the merchant sits with both feet on the ground"] = function()
		local state: any = { at = { 0, 0 }, yaw = 0, activity = "Sit", seconds = 3, walked = 0 }
		local feet = 0
		for _, item in PeopleRig.merchant(PeopleRig.merchantPose(state), "FaceShy") do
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
		local head = PeopleRig.merchant(PeopleRig.merchantPose(state), "FaceShy")[2]
		assert(math.abs(head.place[2] - 4.1) < 0.01, `the neck is at {head.place[2]}`)
		local _, collar = PeopleRig.pig(PeopleRig.pigPose(state), PigFaces.pick("Look"))
		-- A player's chest is between 2 and 4 studs.
		assert(collar[2] > 3 and collar[2] < 3.8, `the back of the pig is {collar[2]} high`)
	end,
}
