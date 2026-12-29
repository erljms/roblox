--!strict
-- Shows the merchant and the two dogs, and moves them. CampLife says what they do at every moment, so all players
-- see the same. Only the merchant's wave at a player who comes close is different for everybody.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Rules = Shared:WaitForChild("Island")
local BigDogShape = require(Rules:WaitForChild("BigDogShape"))
local CampLife = require(Rules:WaitForChild("CampLife"))
local CampTrips = require(Rules:WaitForChild("CampTrips"))
local DogFace = require(Rules:WaitForChild("DogFace"))
local DogParts = require(Rules:WaitForChild("DogParts"))
local DogRig = require(Rules:WaitForChild("DogRig"))
local MerchantFaces = require(Rules:WaitForChild("MerchantFaces"))
local PeopleRig = require(Rules:WaitForChild("PeopleRig"))
local Shape = require(Rules:WaitForChild("Shape"))
local SmallDogShape = require(Rules:WaitForChild("SmallDogShape"))

local DogVoice = require(script.Parent:WaitForChild("DogVoice"))
local LostDogView = require(script.Parent:WaitForChild("LostDogView"))
local Walkers = require(script.Parent:WaitForChild("Walkers"))

-- The server shares the models when the island is finished, which takes a while.
local MODELS_WAIT = 180
-- Further away than this, they don't exist.
local VIEW_DISTANCE = 220
-- How quickly they turn around. Higher is quicker.
local TURN_SPEED = 7
local WAVE_DISTANCE = 13
local WAVE_SECONDS = 2.6
-- Before the same player gets another wave.
local WAVE_PAUSE = 25

local SADDLE, PACKS = "BigDogSaddle", "BigDogPacks"

local shared = ReplicatedStorage:WaitForChild("ShopPeople", MODELS_WAIT)
if shared == nil then
	return
end
Walkers.models = shared

local shop = Config.shop
-- The same place as in ShopCamp on the server.
local campPlace =
	CFrame.lookAlong(Vector3.new(shop.x, Shape.heightAt(shop.x, shop.z), shop.z), -Vector3.xAxis)

local world = Instance.new("Folder")
world.Name = "ShopPeople"
world.Parent = Workspace

local merchant = Walkers.new(world, "Merchant")
local bigDog, smallDog = Walkers.new(world, "BigDog"), Walkers.new(world, "SmallDog")

local function onGround(x: number, z: number): Vector3
	local at = campPlace * Vector3.new(x, 0, z)
	return Vector3.new(at.X, Shape.heightAt(at.X, at.Z), at.Z)
end

-- Where someone stands, turning smoothly to where they should face.
local function rootOf(walker: Walkers.Walker, state: CampLife.State, seconds: number): CFrame
	if walker.pose == nil then
		walker.yaw = state.yaw
	end
	local turn = (state.yaw - walker.yaw + 180) % 360 - 180
	walker.yaw += turn * (1 - math.exp(-seconds * TURN_SPEED))
	return campPlace.Rotation * CFrame.Angles(0, math.rad(walker.yaw), 0)
		+ onGround(state.at[1], state.at[2])
end

-- Tips a dog up or down with the ground, because it is long. `half` is from its middle to its legs.
local function onSlope(root: CFrame, half: number): CFrame
	local ahead = root * Vector3.new(0, 0, half)
	local behind = root * Vector3.new(0, 0, -half)
	local front, back = Shape.heightAt(ahead.X, ahead.Z), Shape.heightAt(behind.X, behind.Z)
	-- Halfway between its ends, so it doesn't dip into the edge of the hill.
	local y = math.max((front + back) / 2, root.Position.Y)
	return (root + Vector3.yAxis * (y - root.Position.Y))
		* CFrame.Angles(-math.atan2(front - back, 2 * half), 0, 0)
end

local waveStart = -math.huge

-- The yaw to the player on this screen, or nil if the merchant has no reason to wave.
local function waveYaw(state: CampLife.State, now: number): number?
	local character = Players.LocalPlayer.Character
	if character == nil then
		return nil
	end
	local place = campPlace:PointToObjectSpace(character:GetPivot().Position)
	local x, z = place.X - state.at[1], place.Z - state.at[2]
	if now - waveStart > WAVE_SECONDS then
		local isNear = x * x + z * z < WAVE_DISTANCE ^ 2
		if not isNear or now - waveStart < WAVE_PAUSE then
			return nil
		end
		waveStart = now
	end
	return (math.deg(math.atan2(x, z)) - merchant.yaw + 180) % 360 - 180
end

local departure: CampTrips.Departure? = nil
local departureLeftAt = 0

-- Finding the way out takes a moment, so it happens once for every siren.
local function planFor(leftAt: number, dayTime: number): CampTrips.Departure
	local known = departure
	if known and departureLeftAt == leftAt then
		return known
	end
	local plan = CampTrips.plan(math.max(dayTime, 0))
	departure, departureLeftAt = plan, leftAt
	return plan
end

local function placeDog(
	walker: Walkers.Walker,
	dog: DogParts.Dog,
	state: CampLife.State,
	worn: { string },
	seconds: number,
	now: number
)
	local root = onSlope(rootOf(walker, state, seconds), dog.joints.shoulders[3])
	local pose = Walkers.fadePose(walker, DogRig.pose(dog, state), seconds)
	local face = Walkers.fadeFace(walker, DogFace.look(dog, state, now), seconds)
	local parts, head = DogRig.place(dog, pose, worn)
	for _, item in DogFace.place(dog, face, head, state, now) do
		table.insert(parts, item)
	end
	Walkers.place(walker, root, parts)
	Walkers.setFade(walker, state.at)
end

-- The small dog somewhere on the island, while it is lost or runs home. Returns whether it is one of the camp now.
local function updateLostDog(seconds: number, now: number, eye: Vector3): boolean
	local status, state = LostDogView.now(shared, now)
	if status == "Home" then
		DogVoice.update(nil, Vector3.zero)
		return true
	end
	local at = if state then onGround(state.at[1], state.at[2]) else Vector3.zero
	DogVoice.update(state, at)
	if state and (eye - at).Magnitude <= VIEW_DISTANCE then
		placeDog(smallDog, SmallDogShape, state, {}, seconds, now)
		Walkers.show(smallDog, world)
	else
		Walkers.hide(smallDog)
	end
	return false
end

local function update(seconds: number)
	local camera = Workspace.CurrentCamera
	local cameAt = shared:GetAttribute("CameAt")
	if camera == nil or type(cameAt) ~= "number" then
		return
	end

	local now = Workspace:GetServerTimeNow()
	local eye = camera.CFrame.Position
	local isSmallDogHere = updateLostDog(seconds, now, eye)
	local leftAt = shared:GetAttribute("LeftAt")
	local dayTime = now - cameAt - CampTrips.ARRIVE_SECONDS
	local both: CampLife.Both
	if type(leftAt) == "number" then
		both = CampTrips.leaving(
			planFor(leftAt, leftAt - cameAt - CampTrips.ARRIVE_SECONDS),
			math.max(now - leftAt, 0)
		)
	elseif dayTime < 0 then
		both = CampTrips.arriving(math.max(now - cameAt, 0))
	else
		both = CampLife.day(dayTime)
	end
	local at = both.merchant.at
	if both.isGone or (eye - onGround(at[1], at[2])).Magnitude > VIEW_DISTANCE then
		Walkers.hide(merchant)
		Walkers.hide(bigDog)
		if isSmallDogHere then
			Walkers.hide(smallDog)
		end
		return
	end

	local merchantRoot = rootOf(merchant, both.merchant, seconds)
	local target = PeopleRig.merchantPose(both.merchant)
	if type(leftAt) ~= "number" then
		local yaw = waveYaw(both.merchant, now)
		if yaw then
			PeopleRig.waveAt(target, yaw, now - waveStart)
		end
	end
	-- About the storm, or about the lost dog.
	local isWorried = type(leftAt) == "number" or not isSmallDogHere
	local name = MerchantFaces.pick((shared:GetAttribute("Day") :: number?) or 1, isWorried)
	local parts = PeopleRig.merchant(
		Walkers.fadePose(merchant, target, seconds),
		nil,
		PeopleRig.tools[both.merchant.activity]
	)
	local face = Walkers.fadeFace(merchant, MerchantFaces.look(name, now), seconds)
	for _, item in MerchantFaces.place(face, parts[2], now) do
		table.insert(parts, item)
	end
	Walkers.place(merchant, merchantRoot, parts)
	Walkers.setFade(merchant, both.merchant.at)

	placeDog(
		bigDog,
		BigDogShape,
		both.bigDog,
		if both.hasPacks then { SADDLE, PACKS } else { SADDLE },
		seconds,
		now
	)
	Walkers.show(merchant, world)
	Walkers.show(bigDog, world)
	if isSmallDogHere then
		placeDog(smallDog, SmallDogShape, both.smallDog, {}, seconds, now)
		Walkers.show(smallDog, world)
	end
end

RunService.RenderStepped:Connect(update)
