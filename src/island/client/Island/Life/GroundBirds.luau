--!strict
-- Small birds that hop and peck on the grass by day, and fly off when the player comes close.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).birds
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local LifeEvents = require(script.Parent:WaitForChild("LifeEvents"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Bird = {
	body: BasePart,
	left: BasePart,
	right: BasePart,
	-- Where it hops from and to. Nil when it isn't on the ground.
	from: Vector3?,
	to: Vector3,
	yaw: number,
	hopAt: number,
	-- Where it flies.
	way: Vector3,
	offset: number,
}
type Group = { birds: { Bird }, middle: Vector3?, fledAt: number? }

local GroundBirds = {}

local WING = Color3.fromRGB(116, 74, 48)
local WING_SIZE = Vector3.new(0.95, 0.06, 0.42)
local HOP_SECONDS = 0.22
local HOP_HEIGHT = 0.45
local HOP_LENGTH = 1.1
local SHOULDER = CFrame.new(0, 0.68, 0)
local LEAST_DAYLIGHT = 0.6

local groups: { Group } = {}

function GroundBirds.start()
	for _ = 1, Stage.amount(Config.groups, Config.phoneGroups) do
		local birds: { Bird } = {}
		for index = 1, Config.each do
			local body = Stage.copy("Bird", Stage.random:NextNumber(0.9, 1.1))
			if body then
				table.insert(birds, {
					body = body,
					left = Stage.part(WING_SIZE, WING),
					right = Stage.part(WING_SIZE, WING),
					from = nil,
					to = Vector3.zero,
					yaw = 0,
					hopAt = 0,
					way = Vector3.zero,
					offset = index * 1.7,
				})
			end
		end
		table.insert(groups, { birds = birds, middle = nil, fledAt = nil })
	end
end

local function hide(group: Group)
	group.middle = nil
	for _, bird in group.birds do
		bird.from = nil
		Stage.hide(bird.body)
		Stage.hide(bird.left)
		Stage.hide(bird.right)
	end
end

local function settle(group: Group, camera: Vector3)
	local x, z = Stage.around(camera, Config.nearest, Config.farthest)
	if not LifeRules.isMeadow(x, z) then
		return
	end
	local middle = Stage.groundAt(x, Shape.heightAt(x, z), z)
	if
		middle == nil
		or math.abs(middle.Y - camera.Y) > Config.farthest
		or Stage.isNear(middle, Config.scaredAt * 1.5)
		or Stage.isIndoors(middle)
	then
		return
	end
	group.middle = middle
	for _, bird in group.birds do
		local atX, atZ = Stage.around(middle, 0.8, Config.groupWidth)
		bird.from = Stage.groundAt(atX, middle.Y, atZ) or middle
		bird.to = bird.from :: Vector3
		bird.yaw = Stage.random:NextNumber(0, 2 * math.pi)
		bird.hopAt = os.clock() + Stage.between(Config.hopSeconds)
	end
end

local function flee(group: Group, middle: Vector3)
	group.fledAt = os.clock()
	local player = Stage.player() or middle
	local apart = Vector3.new(middle.X - player.X, 0, middle.Z - player.Z)
	local away = if apart.Magnitude > 0.1 then apart.Unit else Vector3.xAxis
	for _, bird in group.birds do
		local spread = CFrame.Angles(0, Stage.random:NextNumber(-0.6, 0.6), 0)
		bird.way = (spread * away + Vector3.yAxis * Stage.random:NextNumber(0.5, 0.9)).Unit
	end
	LifeEvents.birdsFled:fire(middle)
end

local function hop(bird: Bird, middle: Vector3, now: number)
	if bird.from == nil then
		return
	end
	if now - bird.hopAt > HOP_SECONDS then
		bird.from = bird.to
		bird.hopAt = now + Stage.between(Config.hopSeconds)
		bird.yaw += Stage.random:NextNumber(-1.4, 1.4)
		local way = CFrame.Angles(0, bird.yaw, 0).LookVector
		local goal = bird.to + way * HOP_LENGTH
		if (goal - middle).Magnitude < Config.groupWidth then
			bird.to = Stage.groundAt(goal.X, goal.Y, goal.Z) or bird.to
		end
	end
	local share = math.clamp((now - bird.hopAt) / HOP_SECONDS, 0, 1)
	local up = 4 * share * (1 - share) * HOP_HEIGHT
	local peck = if share > 0 then 0 else math.max(math.sin(now * 7 + bird.offset * 9), 0)
	-- Pecks for a while, and then looks around.
	peck *= math.max(math.sin(now * 0.8 + bird.offset), 0)
	local place = CFrame.new((bird.from :: Vector3):Lerp(bird.to, share) + Vector3.yAxis * up)
		* CFrame.Angles(0, bird.yaw, 0)
		* CFrame.Angles(-peck * 0.8, 0, 0)
	Stage.move(bird.body, place)
	-- Folded against its sides.
	for side, wing in { [-1] = bird.left, [1] = bird.right } do
		Stage.move(
			wing,
			place
				* CFrame.new(side * 0.32, 0.6, 0.12)
				* CFrame.Angles(0, math.pi / 2, 0)
				* CFrame.Angles(math.pi / 2, 0, 0)
		)
	end
end

local function fly(bird: Bird, sinceStart: number)
	local from = bird.from
	if from == nil then
		return
	end
	-- Each one leaves a moment after the other.
	local time = math.max(sinceStart - bird.offset * 0.06, 0)
	local position = from + bird.way * Config.flySpeed * time
	local place = CFrame.lookAlong(position, bird.way)
	Stage.move(bird.body, place)
	local flap = math.sin(sinceStart * 38 + bird.offset) * 0.9
	Stage.moveWings(bird.left, bird.right, place * SHOULDER, flap)
end

function GroundBirds.update(now: number)
	for _, group in groups do
		local middle, fledAt = group.middle, group.fledAt
		if middle == nil then
			continue
		elseif fledAt then
			for _, bird in group.birds do
				fly(bird, now - fledAt)
			end
			if now - fledAt > Config.flySeconds then
				hide(group)
			end
			continue
		end
		if Stage.isNear(middle, Config.scaredAt) or not Stage.isCalm() then
			flee(group, middle)
			continue
		end
		for _, bird in group.birds do
			hop(bird, middle, now)
		end
	end
end

-- About once a second.
function GroundBirds.look(camera: Vector3)
	local now = os.clock()
	local canBeHere = Stage.isCalm() and Stage.daylight() > LEAST_DAYLIGHT
	local shown = Stage.amount(Config.groups, Config.phoneGroups)
	for index, group in groups do
		local middle, fledAt = group.middle, group.fledAt
		if middle and fledAt == nil then
			if
				not canBeHere
				or index > shown
				or (middle - camera).Magnitude > Config.tooFar
				-- Someone built a house here.
				or Stage.isIndoors(middle)
			then
				hide(group)
			end
		elseif middle == nil and canBeHere and index <= shown then
			if fledAt == nil or now - fledAt > Config.awaySeconds then
				group.fledAt = nil
				settle(group, camera)
			end
		end
	end
end

return GroundBirds
