--!strict
-- The big rocks in the hills that the merchant and the dogs disappear behind. They are open above and at the back, so
-- they are no shelter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local PlantShapes = require(ReplicatedStorage.Shared.Island.PlantShapes)
local RockPlants = require(ReplicatedStorage.Shared.Island.RockPlants)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)

local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local HidingRocks = {}

-- Players bump into this kind: see Plants.solid.
local KIND = "GrassRock"
-- The ground isn't quite flat, so they stand a little inside it.
local SINK = 0.4

local function enlarge(model: PlantShapes.Model, scale: number): PlantShapes.Model
	local larger: PlantShapes.Model = {}
	for index, piece in model do
		local copy = table.clone(piece)
		copy.size = { piece.size[1] * scale, piece.size[2] * scale, piece.size[3] * scale }
		copy.y *= scale
		copy.out *= scale
		larger[index] = copy
	end
	return larger
end

function HidingRocks.build(parent: Instance)
	local model = PartMaker.model("HidingRocks", parent)
	for _, spot in Config.shop.hideRocks do
		local made = PlantModels.build({ [KIND] = enlarge(RockPlants[KIND], spot.scale) })
		local at = Vector3.new(spot.x, Shape.heightAt(spot.x, spot.z) - SINK, spot.z)
		for _, child in made:GetChildren() do
			local rock = child :: PVInstance
			if rock:IsA("BasePart") then
				rock.CastShadow = true
			end
			rock:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.rad(spot.turn), 0))
			rock.Parent = model
		end
		made:Destroy()
	end
end

return HidingRocks
