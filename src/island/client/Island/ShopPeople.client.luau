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
local DogParts = require(Rules:WaitForChild("DogParts"))
local DogRig = require(Rules:WaitForChild("DogRig"))
local MerchantFaces = require(Rules:WaitForChild("MerchantFaces"))
local PeopleRig = require(Rules:WaitForChild("PeopleRig"))
local Shape = require(Rules:WaitForChild("Shape"))
local SmallDogShape = require(Rules:WaitForChild("SmallDogShape"))

-- The server shares the models when the island is finished, which takes a while.
local MODELS_WAIT = 180
-- Further away than this, they don't exist.
local VIEW_DISTANCE = 220
-- How quickly they change pose and turn around. Higher is quicker.
local POSE_SPEED = 9
local TURN_SPEED = 7
local WAVE_DISTANCE = 13
local WAVE_SECONDS = 2.6
-- Before the same player gets another wave.
local WAVE_PAUSE = 25

local SADDLE, PACKS = "BigDogSaddle", "BigDogPacks"

-- A copy of one model, with the parts to make see-through.
type Copy = { model: PVInstance, parts: { BasePart } }
type Walker = {
	folder: Folder,
	-- By model name. Arms and legs need more than one copy.
	copies: { [string]: { Copy } },
	pose: PeopleRig.Pose?,
	yaw: number,
	fade: number,
}

local shared = ReplicatedStorage:WaitForChild("ShopPeople", MODELS_WAIT)
if shared == nil then
	return
end

local shop = Config.shop
-- The same place as in ShopCamp on the server.
local campPlace =
	CFrame.lookAlong(Vector3.new(shop.x, Shape.heightAt(shop.x, shop.z), shop.z), -Vector3.xAxis)

local world = Instance.new("Folder")
world.Name = "ShopPeople"

local function newWalker(name: string): Walker
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = world
	return { folder = folder, copies = {}, pose = nil, yaw = 0, fade = 0 }
end

local merchant = newWalker("Merchant")
local bigDog, smallDog = newWalker("BigDog"), newWalker("SmallDog")

local function newCopy(walker: Walker, name: string): Copy?
	local template = shared:FindFirstChild(name)
	if template == nil then
		return nil
	end
	local model = template:Clone() :: PVInstance
	local parts: { BasePart } = {}
	if model:IsA("BasePart") then
		table.insert(parts, model)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	for _, part in parts do
		part.Transparency = walker.fade
	end
	return { model = model, parts = parts }
end

-- Puts every part in its place. Copies that aren't used now, like another face, leave the world.
local function place(walker: Walker, root: CFrame, placed: { PeopleRig.Placed })
	local used: { [string]: number } = {}
	for _, item in placed do
		local copies = walker.copies[item.model] or {}
		walker.copies[item.model] = copies
		local index = (used[item.model] or 0) + 1
		used[item.model] = index
		local copy = copies[index] or newCopy(walker, item.model)
		if copy then
			copies[index] = copy
			local at, turn = item.place, item.turn
			copy.model:PivotTo(
				root
					* CFrame.fromMatrix(
						Vector3.new(at[1], at[2], at[3]),
						Vector3.new(turn[1][1], turn[2][1], turn[3][1]),
						Vector3.new(turn[1][2], turn[2][2], turn[3][2]),
						Vector3.new(turn[1][3], turn[2][3], turn[3][3])
					)
			)
			if copy.model.Parent == nil then
				copy.model.Parent = walker.folder
			end
		end
	end
	for name, copies in walker.copies do
		if used[name] == nil then
			for _, copy in copies do
				copy.model.Parent = nil
			end
		end
	end
end

local function setFade(walker: Walker, at: { number })
	local fade = CampTrips.fadeAt(at)
	if fade == walker.fade then
		return
	end
	walker.fade = fade
	for _, copies in walker.copies do
		for _, copy in copies do
			for _, part in copy.parts do
				part.Transparency = fade
			end
		end
	end
end

local function onGround(x: number, z: number): Vector3
	local at = campPlace * Vector3.new(x, 0, z)
	return Vector3.new(at.X, Shape.heightAt(at.X, at.Z), at.Z)
end

-- Where someone stands, turning smoothly to where they should face.
local function rootOf(walker: Walker, state: CampLife.State, seconds: number): CFrame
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

local function fadePose(walker: Walker, target: PeopleRig.Pose, seconds: number): PeopleRig.Pose
	local pose = if walker.pose
		then PeopleRig.fade(walker.pose, target, 1 - math.exp(-seconds * POSE_SPEED))
		else target
	walker.pose = pose
	return pose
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
	walker: Walker,
	dog: DogParts.Dog,
	state: CampLife.State,
	worn: { string },
	seconds: number
)
	local root = onSlope(rootOf(walker, state, seconds), dog.joints.shoulders[3])
	local pose = fadePose(walker, DogRig.pose(dog, state), seconds)
	place(walker, root, DogRig.place(dog, pose, DogRig.face(dog, state), worn))
	setFade(walker, state.at)
end

local function hide()
	if world.Parent then
		world.Parent = nil
		-- So they don't slide from here when they come back.
		merchant.pose, bigDog.pose, smallDog.pose = nil, nil, nil
	end
end

local function update(seconds: number)
	local camera = Workspace.CurrentCamera
	local cameAt = shared:GetAttribute("CameAt")
	if camera == nil or type(cameAt) ~= "number" then
		hide()
		return
	end

	local now = Workspace:GetServerTimeNow()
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
	if
		both.isGone
		or (camera.CFrame.Position - onGround(at[1], at[2])).Magnitude > VIEW_DISTANCE
	then
		hide()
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
	local face =
		MerchantFaces.pick((shared:GetAttribute("Day") :: number?) or 1, type(leftAt) == "number")
	local parts = PeopleRig.merchant(
		fadePose(merchant, target, seconds),
		face,
		PeopleRig.tools[both.merchant.activity]
	)
	place(merchant, merchantRoot, parts)
	setFade(merchant, both.merchant.at)

	placeDog(
		bigDog,
		BigDogShape,
		both.bigDog,
		if both.hasPacks then { SADDLE, PACKS } else { SADDLE },
		seconds
	)
	placeDog(smallDog, SmallDogShape, both.smallDog, {}, seconds)
	if world.Parent == nil then
		world.Parent = Workspace
	end
end

RunService.RenderStepped:Connect(update)
