--!strict
-- The mud of a landslide, made of Roblox terrain on this player's screen, so it is one soft mass that follows
-- the ground. Afterwards the ground is exactly as it was.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local MudFlow = require(Shared:WaitForChild("Typhoon"):WaitForChild("MudFlow"))

type Layers<T> = { { { T } } }
-- One square of the ground, seen from above.
type Column = {
	i: number,
	k: number,
	along: number,
	across: number,
	height: number,
	-- 1 on flat ground, less on a slope.
	flatness: number,
	-- The blocks that mud can reach.
	lowest: number,
	highest: number,
}
type Ground = {
	region: Region3,
	bottom: number,
	solid: Layers<number>,
	material: Layers<Enum.Material>,
	columns: { Column },
}

local Mud = {}

local look = Config.look.mud
local BLOCK = 4
local MUD = Enum.Material.Mud
-- The mud can be this much thicker than normal in its front.
local THICKEST = look.thickness * 2
-- Rock this far under the surface must be there. If not, the ground hasn't loaded yet.
local CHECK_DEPTH = 7

local isPhone = DeviceSpeed.isPhone()
-- Two landslides in one place would each put back the other's mud.
local busy: { { x: number, z: number, reach: number } } = {}

local function isBusy(middle: Vector3, reach: number): boolean
	for _, other in busy do
		local apart = math.max(math.abs(other.x - middle.X), math.abs(other.z - middle.Z))
		if apart < other.reach + reach + 2 * BLOCK then
			return true
		end
	end
	return false
end

-- Nil when part of the ground isn't on this screen yet.
local function readGround(middle: Vector3, reach: number, down: Vector3): Ground?
	local cornerX = math.floor((middle.X - reach) / BLOCK) * BLOCK
	local cornerZ = math.floor((middle.Z - reach) / BLOCK) * BLOCK
	local count = math.ceil(2 * reach / BLOCK) + 1

	local columns: { Column } = {}
	local lowest, highest = math.huge, -math.huge
	for i = 1, count do
		for k = 1, count do
			local x, z = cornerX + (i - 0.5) * BLOCK, cornerZ + (k - 0.5) * BLOCK
			local height = Shape.heightAt(x, z)
			lowest = math.min(lowest, height)
			highest = math.max(highest, height)
			local fromX, fromZ = (x - middle.X) / reach, (z - middle.Z) / reach
			local column: Column = {
				i = i,
				k = k,
				along = fromX * down.X + fromZ * down.Z,
				across = fromZ * down.X - fromX * down.Z,
				height = height,
				flatness = math.cos(math.rad(Shape.slopeAt(x, z))),
				lowest = 1,
				highest = 1,
			}
			table.insert(columns, column)
		end
	end
	local bottom = (math.floor((lowest - CHECK_DEPTH) / BLOCK) - 1) * BLOCK
	local layers = math.ceil((highest + THICKEST - bottom) / BLOCK) + 1

	local corner = Vector3.new(cornerX, bottom, cornerZ)
	local region = Region3.new(corner, corner + Vector3.new(count, layers, count) * BLOCK)
	local read =
		Workspace.Terrain:ReadVoxelChannels(region, BLOCK, { "SolidOccupancy", "SolidMaterial" })
	local solid: Layers<number> = read.SolidOccupancy
	local material: Layers<Enum.Material> = read.SolidMaterial

	for _, column in columns do
		local rock = math.floor((column.height - CHECK_DEPTH - bottom) / BLOCK) + 1
		if solid[column.i][rock][column.k] < 0.5 then
			return nil
		end
		-- Never the blocks deeper down, or mud would fill caves.
		column.lowest = math.floor((column.height - bottom) / BLOCK) + 1
		column.highest =
			math.min(math.floor((column.height + THICKEST - bottom) / BLOCK) + 1, layers)
	end
	return {
		region = region,
		bottom = bottom,
		solid = solid,
		material = material,
		columns = columns,
	}
end

local function copy<T>(layers: Layers<T>): Layers<T>
	local copied: Layers<T> = {}
	for i, slice in layers do
		copied[i] = {}
		for j, row in slice do
			copied[i][j] = table.clone(row)
		end
	end
	return copied
end

local function write(ground: Ground, solid: Layers<number>, material: Layers<Enum.Material>)
	-- Only the solid part. The flood's water is in the same blocks.
	Workspace.Terrain:WriteVoxelChannels(
		ground.region,
		BLOCK,
		{ SolidOccupancy = solid, SolidMaterial = material }
	)
end

-- Lays the mud of this moment on the ground.
local function paint(
	ground: Ground,
	solid: Layers<number>,
	material: Layers<Enum.Material>,
	seconds: number,
	seed: number
)
	for _, column in ground.columns do
		local thickness = MudFlow.thickness(column.along, column.across, seconds, seed)
		local surface = column.height + thickness
		local i, k = column.i, column.k
		for j = column.lowest, column.highest do
			local before = ground.solid[i][j][k]
			local above = surface - (ground.bottom + (j - 0.5) * BLOCK)
			-- The same way the island's ground was made, so it fits without a step.
			local filled = math.clamp(above * column.flatness / BLOCK, 0, 1)
			local isMud = thickness > 0 and (filled > before or before > 0)
			solid[i][j][k] = if thickness > 0 then math.max(before, filled) else before
			material[i][j][k] = if isMud and solid[i][j][k] > 0
				then MUD
				else ground.material[i][j][k]
		end
	end
end

-- Lets mud slide through a place. Waits until it is gone.
function Mud.slide(middle: Vector3, size: number)
	local reach = size * look.spread
	if isBusy(middle, reach) then
		return
	end
	local down = Vector3.new(middle.X - Island.mountain.x, 0, middle.Z - Island.mountain.z)
	down = if down.Magnitude > 1 then down.Unit else Vector3.xAxis
	local ground = readGround(middle, reach, down)
	if ground == nil then
		return
	end
	local place = { x = middle.X, z = middle.Z, reach = reach }
	table.insert(busy, place)

	local solid, material = copy(ground.solid), copy(ground.material)
	local seed = math.random() * 100
	local startedAt = os.clock()
	local pause = if isPhone then look.phoneUpdateSeconds else look.updateSeconds
	local seconds = 0
	local wasStill = false
	while seconds < MudFlow.SECONDS do
		local isStill = MudFlow.isStill(seconds)
		-- Once more when it stops, so its last move shows.
		if not (isStill and wasStill) then
			paint(ground, solid, material, seconds, seed)
			write(ground, solid, material)
		end
		wasStill = isStill
		task.wait(pause)
		seconds = os.clock() - startedAt
	end
	write(ground, ground.solid, ground.material)
	table.remove(busy, table.find(busy, place))
end

return Mud
