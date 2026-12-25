--!strict
-- Studio-only helpers for checking the island: a stand-in tree, rock or plant on every resource spot, and a
-- sheet at the height of the deepest flood. Turn them on or off in Config/Island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local Plants = require(ReplicatedStorage.Shared.Island.Plants)
local ResourceSpots = require(ReplicatedStorage.Shared.Island.ResourceSpots)
local TreePlants = require(ReplicatedStorage.Shared.Island.TreePlants)
local PartMaker = require(script.Parent.Landmarks.PartMaker)
local PlantModels = require(script.Parent.PlantModels)

local DebugView = {}

local function markerName(kind: ResourceSpots.Kind, place: CFrame, scale: number): string
	if kind == "Kahoy" then
		return TreePlants.kindFor(place.Y, scale)
	end
	return kind
end

function DebugView.build(spots: { [ResourceSpots.Kind]: { CFrame } }, parent: Instance)
	if not (Debug.enabled and RunService:IsStudio()) then
		return
	end

	if Config.debug.showResourceSpots then
		local model = PartMaker.model("SpotMarkers", parent)
		-- They give a feel for the island before Phase 3 grows the real ones.
		local markers = PlantModels.build(Plants.markers)
		for kind, places in spots do
			for index, place in places do
				local scale = if kind == "Kahoy" then 0.7 + index % 9 * 0.1 else 1
				local name = markerName(kind, place, scale)
				for _, part in { name, `{name}Roots` } do
					local template = markers:FindFirstChild(part)
					if template then
						PlantCopy.make(template :: PVInstance, place, scale).Parent = model
					end
				end
			end
		end
	end

	if Config.debug.showHighestFlood then
		-- Four sheets, because Roblox parts can't be longer than 2,048 studs.
		local size = Config.coast.radius
		for _, corner in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			local sheet = PartMaker.make(
				"HighestFlood",
				Vector3.new(size, 0.2, size),
				CFrame.new(corner[1] * size / 2, Config.maxFloodY - 0.1, corner[2] * size / 2),
				Enum.Material.SmoothPlastic,
				Color3.fromRGB(40, 90, 200),
				parent
			)
			sheet.Transparency = 0.5
			sheet.CanCollide = false
		end
	end
end

return DebugView
