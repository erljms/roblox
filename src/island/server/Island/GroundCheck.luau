--!strict
-- Studio-only: measures the finished terrain and prints how far it is from the planned heights. Roblox
-- rounds terrain off, and the rules about floods depend on the real ground matching the plan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local Zones = require(ReplicatedStorage.Shared.Island.Zones)

local GroundCheck = {}

local STEP = 16
local FROM_Y = 400
local GENTLE_SLOPE = 15

-- Looks through the cave from the yard to the last room, at the height of a player's chest.
local function checkCave(params: RaycastParams)
	local cave = Config.cave
	local outside = cave.yard.path[1]
	local from = Vector3.new(outside.x, cave.points[1].floor + 4, outside.z)
	for index, point in cave.points do
		local to = Vector3.new(point.x, point.floor + 4, point.z)
		local hit = Workspace:Raycast(from, to - from, params)
		if hit then
			warn(`Cave check: BLOCKED before point {index}, at {hit.Position}`)
			return
		end
		from = to
	end
	local roof = Workspace:Raycast(from, Vector3.new(0, 100, 0), params)
	print(
		`Cave check: open from the entrance to the last room, roof {if roof then "ok" else "MISSING"}`
	)
end

-- Looks at the rock walls around the waterfall from the middle of the pool. A wall that leans out has a
-- surface that points down, and nobody can walk or jump up that.
local function checkCliff(params: RaycastParams)
	local pool, bend = Config.river.path[1], Config.river.path[2]
	local downstream = math.atan2(bend.z - pool.z, bend.x - pool.x)
	local climbable, total = 0, 0
	-- Everything except the side where the river leaves.
	for angle = 45, 315, 5 do
		local radians = downstream + math.rad(angle)
		local direction = Vector3.new(math.cos(radians), 0, math.sin(radians)) * 60
		for y = 10, 56, 2 do
			local hit = Workspace:Raycast(Vector3.new(pool.x, y, pool.z), direction, params)
			total += 1
			if hit == nil or hit.Normal.Y > 0 then
				climbable += 1
			end
		end
	end
	print(`Cliff check: {climbable} of {total} spots beside the waterfall could be climbed`)
end

-- The water should be exactly as high as the rules say, or floods would start at the wrong height.
local function checkWater()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.IgnoreWater = false

	local function surfaceAt(x: number, z: number): string
		local hit = Workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -300, 0), params)
		if hit == nil then
			return "missing"
		end
		return string.format("%.2f (%s)", hit.Position.Y, hit.Material.Name)
	end

	local river, pond = Config.river.path[3], Config.stream.path[#Config.stream.path]
	print(
		`Water check: sea {surfaceAt(Config.coast.radius + 100, 0)}, river {surfaceAt(
			river.x,
			river.z
		)},` .. ` pond {surfaceAt(pond.x, pond.z)}. Planned: 0, 0, {Config.stream.waterY}`
	)
end

function GroundCheck.run()
	if not (RunService:IsStudio() and Config.debug.checkGround) then
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.IgnoreWater = true

	local gentle, gentleTotal, worst = 0, 0, 0
	local worstPlace = "nowhere"
	local missing, dryLow, wetHills = 0, 0, 0

	for x = -Config.coast.radius, Config.coast.radius, STEP do
		for z = -Config.coast.radius, Config.coast.radius, STEP do
			local planned = Shape.heightAt(x, z)
			if planned < 0 then
				continue
			end
			local hit =
				Workspace:Raycast(Vector3.new(x, FROM_Y, z), Vector3.new(0, -FROM_Y * 2, 0), params)
			if hit == nil then
				missing += 1
				continue
			end

			local real = hit.Position.Y
			-- On steep ground a tiny sideways shift looks like a big height error, so skip it.
			if Shape.slopeAt(x, z) < GENTLE_SLOPE then
				local difference = real - planned
				gentle += 1
				gentleTotal += difference
				if math.abs(difference) > math.abs(worst) then
					worst = difference
					worstPlace = `{x}, {z}`
				end
			end

			local isLow = Zones.areaAt(x, z) == "Low"
			if isLow and real > Config.maxFloodY then
				dryLow += 1
			elseif not isLow and real <= Config.maxFloodY then
				wetHills += 1
			end
		end
	end

	print(
		string.format(
			"Ground check: average %+.2f studs, worst %+.2f at %s, missing %d, dry Low %d, wet Hills %d",
			gentleTotal / math.max(gentle, 1),
			worst,
			worstPlace,
			missing,
			dryLow,
			wetHills
		)
	)
	checkCave(params)
	checkCliff(params)
	checkWater()
end

return GroundCheck
