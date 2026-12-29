--!strict
-- What this screen knows about the merchant's lost dog: whether it is missing, what it does now, and the way it
-- ran. ShopPeople draws the dog and LostDogTrail its paw prints.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = Shared:WaitForChild("Island")
local CampLife = require(Rules:WaitForChild("CampLife"))
local CampPaths = require(Rules:WaitForChild("CampPaths"))
local CampTrips = require(Rules:WaitForChild("CampTrips"))
local LostDogLife = require(Rules:WaitForChild("LostDogLife"))
local LostDogWay = require(Rules:WaitForChild("LostDogWay"))

local LostDogView = {}

local way: CampPaths.Path? = nil
local waySpot: Vector3? = nil
local home: LostDogLife.Homecoming? = nil
local homeFoundAt = 0

local function numberOf(shared: Instance, name: string): number?
	local value = shared:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- Finding the way is slow, so it happens once for every place.
function LostDogView.way(shared: Instance): CampPaths.Path?
	local spot = shared:GetAttribute("DogSpot")
	if typeof(spot) ~= "Vector3" then
		return nil
	end
	if waySpot ~= spot then
		way, waySpot, home = LostDogWay.find(spot.X, spot.Z), spot, nil
	end
	return way
end

-- What it does now is nil when it is nowhere to be seen, or does what CampLife and CampTrips say.
function LostDogView.now(shared: Instance, now: number): (LostDogLife.Status, CampLife.State?)
	local lostAt, foundAt = numberOf(shared, "DogLostAt"), numberOf(shared, "DogFoundAt")
	local path = if lostAt then LostDogView.way(shared) else nil
	if lostAt == nil or path == nil then
		return "Home", nil
	end
	local plan = home
	if foundAt and (plan == nil or homeFoundAt ~= foundAt) then
		local cameAt = numberOf(shared, "CameAt") or 0
		plan = LostDogLife.homecoming(path, foundAt - cameAt - CampTrips.ARRIVE_SECONDS)
		home, homeFoundAt = plan, foundAt
	end
	local status = LostDogLife.status(
		lostAt,
		foundAt,
		if plan then plan.seconds else 0,
		numberOf(shared, "LeftAt"),
		now
	)
	if status == "Missing" then
		return status, LostDogLife.missing(path, now - lostAt)
	elseif status == "Running" and plan and foundAt then
		return status, LostDogLife.running(plan, math.max(now - foundAt, 0))
	end
	return status, nil
end

return LostDogView
