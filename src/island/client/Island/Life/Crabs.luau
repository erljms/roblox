--!strict
-- Small crabs that run sideways over the beach, and dig themselves in when the player comes close.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).crabs
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Crab = {
	body: BasePart,
	-- Nil while it is in the sand.
	at: Vector3?,
	goal: Vector3,
	yaw: number,
	waitUntil: number,
	-- When it started to run from the player.
	ranAt: number?,
	offset: number,
}

local Crabs = {}

local DIG_DEPTH = 1.1
local REACHED = 0.3

local crabs: { Crab } = {}

function Crabs.start()
	for index = 1, Stage.amount(Config.amount, Config.phoneAmount) do
		local body = Stage.copy("Crab", Stage.random:NextNumber(0.75, 1.1))
		if body then
			table.insert(crabs, {
				body = body,
				at = nil,
				goal = Vector3.zero,
				yaw = 0,
				waitUntil = 0,
				ranAt = nil,
				offset = index * 2.3,
			})
		end
	end
end

local function dig(crab: Crab, seconds: number)
	crab.at = nil
	crab.ranAt = nil
	crab.waitUntil = os.clock() + seconds
	Stage.hide(crab.body)
end

-- Crabs walk sideways, so it faces across its way.
local function setGoal(crab: Crab, at: Vector3, x: number, z: number)
	crab.goal = Vector3.new(x, at.Y, z)
	crab.yaw = math.atan2(-(x - at.X), -(z - at.Z)) + math.pi / 2
end

local function step(crab: Crab, at: Vector3, delta: number, speed: number): Vector3
	local way = Vector3.new(crab.goal.X - at.X, 0, crab.goal.Z - at.Z)
	if way.Magnitude < REACHED then
		return at
	end
	local next = at + way.Unit * math.min(speed * delta, way.Magnitude)
	return Stage.groundAt(next.X, at.Y, next.Z) or at
end

function Crabs.update(now: number, delta: number)
	for _, crab in crabs do
		local at = crab.at
		if at == nil then
			continue
		end
		local ranAt = crab.ranAt
		local sunk, legs = 0, 0
		if ranAt then
			local time = now - ranAt
			if time < Config.runSeconds then
				at = step(crab, at, delta, Config.runSpeed)
				legs = 34
			else
				sunk = (time - Config.runSeconds) / Config.digSeconds
				if sunk >= 1 then
					dig(crab, Config.awaySeconds)
					continue
				end
			end
		elseif Stage.isNear(at, Config.scaredAt) then
			crab.ranAt = now
			local player = Stage.player() or at
			local apart = Vector3.new(at.X - player.X, 0, at.Z - player.Z)
			local away = if apart.Magnitude > 0.1 then apart.Unit else Vector3.xAxis
			local goal = at + away * Config.runSpeed * Config.runSeconds
			setGoal(crab, at, goal.X, goal.Z)
		elseif now >= crab.waitUntil then
			local next = step(crab, at, delta, Config.speed)
			if next == at then
				crab.waitUntil = now + Stage.between(Config.waitSeconds)
				local x, z = Stage.around(at, 1.5, Config.walk)
				if LifeRules.isBeach(x, z) then
					setGoal(crab, at, x, z)
				end
			end
			at = next
			legs = 22
		end
		crab.at = at
		-- Wobbles while its legs move.
		local wobble = if legs > 0 then math.sin(now * legs + crab.offset) * 0.09 else 0
		Stage.move(
			crab.body,
			CFrame.new(at - Vector3.yAxis * sunk * DIG_DEPTH)
				* CFrame.Angles(0, crab.yaw, 0)
				* CFrame.Angles(0, 0, wobble)
		)
	end
end

-- About once a second.
function Crabs.look(camera: Vector3)
	local now = os.clock()
	local shown = if Stage.isCalm() then Stage.amount(Config.amount, Config.phoneAmount) else 0
	for index, crab in crabs do
		local at = crab.at
		if at then
			if index > shown or (at - camera).Magnitude > Config.tooFar then
				dig(crab, 0)
			end
		elseif index <= shown and now >= crab.waitUntil then
			local x, z = Stage.around(camera, Config.nearest, Config.farthest)
			local ground = if LifeRules.isBeach(x, z)
				then Stage.groundAt(x, Shape.heightAt(x, z), z)
				else nil
			if
				ground
				and not Stage.isNear(ground, Config.scaredAt * 1.3)
				and not Stage.isIndoors(ground)
			then
				crab.at = ground
				crab.waitUntil = now + Stage.between(Config.waitSeconds)
				setGoal(crab, ground, x + 0.1, z)
			end
		end
	end
end

return Crabs
