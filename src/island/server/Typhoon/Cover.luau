--!strict
-- Finds out if rain and wind reach a piece of a house, or if the rest of the house covers it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Site = require(ReplicatedStorage.Shared.Building.Site)

export type Reach = { isReached: boolean, facesWind: boolean }

local Cover = {}

-- A side faces the wind when it is turned at least this much toward it.
local FACING = 0.3
local WALLS: { [string]: boolean } = { Wall = true, Window = true, Door = true }
local DIAGONALS = {
	Vector3.new(1, 0, 1).Unit,
	Vector3.new(1, 0, -1).Unit,
	Vector3.new(-1, 0, 1).Unit,
	Vector3.new(-1, 0, -1).Unit,
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- True when no other piece of a house is on this side.
local function isOpen(from: Vector3, direction: Vector3): boolean
	local houses = Workspace:FindFirstChild(Site.HOUSES)
	local hit = Workspace:Raycast(from, direction * Config.coverDistance, params)
	return hit == nil or houses == nil or not hit.Instance:IsDescendantOf(houses)
end

-- Whether a piece of a house is above this place.
function Cover.hasRoof(at: Vector3): boolean
	params.FilterDescendantsInstances = {}
	return not isOpen(at + Vector3.yAxis, Vector3.yAxis)
end

function Cover.of(model: Model, kind: string, windTo: Vector3): Reach
	local body = model:FindFirstChildWhichIsA("BasePart")
	if body == nil then
		return { isReached = false, facesWind = false }
	end
	params.FilterDescendantsInstances = { model }
	local place = body.CFrame

	if WALLS[kind] then
		local reach = { isReached = false, facesWind = false }
		for _, side in { place.LookVector, -place.LookVector } do
			if isOpen(place.Position, side) then
				reach.isReached = true
				reach.facesWind = reach.facesWind or side:Dot(-windTo) > FACING
			end
		end
		return reach
	elseif kind == "Post" then
		-- Posts stand where walls meet, so look between the walls.
		for _, diagonal in DIAGONALS do
			if isOpen(place.Position, place:VectorToWorldSpace(diagonal)) then
				return { isReached = true, facesWind = true }
			end
		end
		return { isReached = false, facesWind = false }
	end
	local isReached = isOpen(place.Position, Vector3.yAxis)
	return { isReached = isReached, facesWind = isReached }
end

return Cover
