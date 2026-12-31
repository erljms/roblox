--!strict
-- Finds the nearest thing to gather, without looking at every spot on the island.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))

local NearSpots = {}

-- Larger than every reach, so only the squares around the player have to be searched.
local CELL = 16

-- Everything that can be gathered that has streamed in, by the square it stands in.
local cells: { [Vector3]: { [BasePart]: { position: Vector3, reach: number } } } = {}
local cellOfRoot: { [BasePart]: Vector3 } = {}

local function cellOf(position: Vector3): Vector3
	return Vector3.new(math.floor(position.X / CELL), 0, math.floor(position.Z / CELL))
end

function NearSpots.nearest(position: Vector3): BasePart?
	local best: BasePart?
	local bestDistance = math.huge
	local middle = cellOf(position)
	for x = -1, 1 do
		for z = -1, 1 do
			for root, near in cells[middle + Vector3.new(x, 0, z)] or {} do
				local distance = (near.position - position).Magnitude
				if
					distance <= near.reach
					and distance < bestDistance
					and root:GetAttribute(Messages.spotLeft) ~= 0
				then
					best = root
					bestDistance = distance
				end
			end
		end
	end
	return best
end

local function follow(instance: Instance)
	local kind = instance:GetAttribute(Messages.spotKind)
	local rule = if type(kind) == "string" then Config.spots[kind] else nil
	if rule and instance:IsA("BasePart") then
		-- The bottom of the part, like the server measures it. A spot never moves.
		local position = instance.Position - Vector3.yAxis * instance.Size.Y / 2
		local cell = cellOf(position)
		cells[cell] = cells[cell] or {}
		cells[cell][instance] = { position = position, reach = rule.reach }
		cellOfRoot[instance] = cell
	end
end

local function forget(instance: Instance)
	local root = instance :: BasePart
	local cell = cellOfRoot[root]
	if cell then
		cellOfRoot[root] = nil
		cells[cell][root] = nil
		if next(cells[cell]) == nil then
			cells[cell] = nil
		end
	end
end

function NearSpots.start()
	CollectionService:GetInstanceAddedSignal(Messages.spotTag):Connect(follow)
	CollectionService:GetInstanceRemovedSignal(Messages.spotTag):Connect(forget)
	for _, instance in CollectionService:GetTagged(Messages.spotTag) do
		follow(instance)
	end
end

return NearSpots
