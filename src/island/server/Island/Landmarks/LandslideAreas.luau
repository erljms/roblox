--!strict
-- The places where landslides can happen. Each marked area gets an invisible box for Phase 5 to use.
-- Players see nothing there, because the brother wants landslides to be a surprise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local LandslideAreas = {}

local DEPTH_BELOW_GROUND = 10

function LandslideAreas.build(parent: Instance): { BasePart }
	local boxes: { BasePart } = {}
	local half = Config.landslides.size / 2

	for index, area in Config.landslides.areas do
		local model = PartMaker.model(`LandslideArea{index}`, parent)

		local lowest, highest = math.huge, -math.huge
		for x = area.x - half, area.x + half, 4 do
			for z = area.z - half, area.z + half, 4 do
				local height = Shape.heightAt(x, z)
				lowest = math.min(lowest, height)
				highest = math.max(highest, height)
			end
		end

		local bottom = lowest - DEPTH_BELOW_GROUND
		local top = highest + Config.landslides.heightAboveGround
		local center = Vector3.new(area.x, (bottom + top) / 2, area.z)
		local box = PartMaker.make(
			"Area",
			Vector3.new(half * 2, top - bottom, half * 2),
			CFrame.new(center),
			Enum.Material.SmoothPlastic,
			Color3.new(1, 1, 1),
			model
		)
		box.Transparency = 1
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		table.insert(boxes, box)
	end
	return boxes
end

return LandslideAreas
