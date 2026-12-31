--!strict
-- Dragonflies that dart over the river by day and hang still in between.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).dragonflies
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Dragonfly = {
	body: BasePart,
	left: BasePart,
	right: BasePart,
	at: Vector3?,
	goal: Vector3,
	facing: Vector3,
	waitUntil: number,
	offset: number,
}

local Dragonflies = {}

local WING = Color3.fromRGB(214, 236, 244)
local WING_SIZE = Vector3.new(0.95, 0.03, 0.5)
local WING_PLACE = CFrame.new(0, 0.1, -0.22)
local LEAST_DAYLIGHT = 0.6
local REACHED = 0.2
-- The furthest they go in one dart.
local DART = 12

local dragonflies: { Dragonfly } = {}

local function makeWing(): Part
	local wing = Stage.part(WING_SIZE, WING)
	wing.Transparency = 0.45
	return wing
end

function Dragonflies.start()
	for index = 1, Stage.amount(Config.amount, Config.phoneAmount) do
		local body = Stage.copy("Dragonfly", 1)
		if body then
			table.insert(dragonflies, {
				body = body,
				left = makeWing(),
				right = makeWing(),
				at = nil,
				goal = Vector3.zero,
				facing = Vector3.xAxis,
				waitUntil = 0,
				offset = index * 1.9,
			})
		end
	end
end

local function pickPlace(near: Vector3): Vector3?
	local random = Stage.random
	local x, y, z = LifeRules.overRiver(
		near.X,
		near.Z,
		random:NextNumber(),
		random:NextNumber(),
		random:NextNumber()
	)
	return if x then Vector3.new(x, y, z) else nil
end

function Dragonflies.update(now: number, delta: number)
	for _, dragonfly in dragonflies do
		local at = dragonfly.at
		if at == nil then
			continue
		end
		local way = dragonfly.goal - at
		if way.Magnitude < REACHED then
			if now > dragonfly.waitUntil then
				local next = pickPlace(at)
				if next then
					local dart = next - at
					dragonfly.goal = at + dart.Unit * math.min(dart.Magnitude, DART)
				end
				dragonfly.waitUntil = now + Stage.between(Config.waitSeconds)
			end
		else
			at += way.Unit * math.min(Config.speed * delta, way.Magnitude)
			-- It waits from the moment it gets there.
			dragonfly.waitUntil = math.max(dragonfly.waitUntil, now + 0.4)
			local flat = Vector3.new(way.X, 0, way.Z)
			if flat.Magnitude > 0.05 then
				dragonfly.facing = dragonfly.facing:Lerp(flat.Unit, math.min(delta * 12, 1))
			end
		end
		dragonfly.at = at
		local hover = Vector3.new(0, math.sin(now * 3 + dragonfly.offset) * 0.12, 0)
		local facing = dragonfly.facing
		if facing.Magnitude < 0.01 then
			facing = Vector3.xAxis
		end
		local place = CFrame.lookAlong(at + hover, facing)
		Stage.move(dragonfly.body, place)
		Stage.moveWings(
			dragonfly.left,
			dragonfly.right,
			place * WING_PLACE,
			math.sin(now * 55 + dragonfly.offset) * 0.35
		)
	end
end

-- About once a second.
function Dragonflies.look(camera: Vector3)
	local isOut = Stage.isCalm() and Stage.daylight() > LEAST_DAYLIGHT
	local shown = if isOut then Stage.amount(Config.amount, Config.phoneAmount) else 0
	for index, dragonfly in dragonflies do
		local at = dragonfly.at
		if at and (index > shown or (at - camera).Magnitude > Config.tooFar) then
			dragonfly.at = nil
			Stage.hide(dragonfly.body)
			Stage.hide(dragonfly.left)
			Stage.hide(dragonfly.right)
		elseif at == nil and index <= shown then
			local place = pickPlace(camera)
			if place and (place - camera).Magnitude < Config.tooFar then
				dragonfly.at = place
				dragonfly.goal = place
			end
		end
	end
end

return Dragonflies
