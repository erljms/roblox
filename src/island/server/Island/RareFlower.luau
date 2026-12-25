--!strict
-- Puts the carnation on the island in very few matches. The server picks, so everyone finds it in the same
-- place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Carnation = require(ReplicatedStorage.Shared.Island.Carnation)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local PlantModels = require(script.Parent.PlantModels)

local RareFlower = {}

local GROUND_SEARCH = 8

local function place(taken: { Carnation.Spot }, parent: Instance): Vector3?
	local spot = Carnation.pickSpot(Random.new():NextInteger(1, 1000000), taken)
	if spot == nil then
		return nil
	end
	-- The real ground is a little smoother than the plan.
	local onlyTerrain = RaycastParams.new()
	onlyTerrain.FilterType = Enum.RaycastFilterType.Include
	onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
	onlyTerrain.IgnoreWater = true
	local planned = Vector3.new(spot.x, spot.y, spot.z)
	local up = Vector3.new(0, GROUND_SEARCH, 0)
	local hit = Workspace:Raycast(planned + up, -2 * up, onlyTerrain)
	local position = if hit then hit.Position else planned

	local folder = PlantModels.build({ Carnation = Carnation.model })
	local flower = folder:FindFirstChild("Carnation") :: PVInstance
	flower:PivotTo(CFrame.new(position))
	flower.Parent = parent
	folder:Destroy()
	return position
end

-- `taken` holds the places of trees, rocks and other things players gather.
function RareFlower.start(taken: { Carnation.Spot }, parent: Instance)
	local position: Vector3? = nil
	if Carnation.appears(Random.new():NextNumber()) then
		position = place(taken, parent)
	end

	-- A chance of 1 in 10,000 can't be tested by waiting, so a button in Studio asks for the flower.
	if Debug.enabled and RunService:IsStudio() then
		local remote = Remotes.create("CarnationTest")
		local isPlacing = false
		remote.OnServerEvent:Connect(function(player)
			-- Making the model takes a moment, and a second press must not make a second flower.
			if isPlacing then
				return
			end
			isPlacing = true
			position = position or place(taken, parent)
			isPlacing = false
			if position then
				remote:FireClient(player, position)
			end
		end)
	end
end

return RareFlower
