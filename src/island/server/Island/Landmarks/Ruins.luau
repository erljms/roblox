--!strict
-- Small stone ruins: a broken floor and pieces of wall. They have no roof and no closed corner, so they
-- never replace a house.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local Ruins = {}

local STONE = Color3.fromRGB(138, 134, 124)
local ROOTS = 5

type Wall = { x: number, z: number, width: number, height: number, turn: number }

-- Wall pieces around the middle of a ruin. Each ruin is turned differently, so they don't look copied.
local WALLS: { Wall } = {
	{ x = -9, z = -11, width = 8, height = 9, turn = 0 },
	{ x = 3, z = -11, width = 6, height = 4, turn = 0 },
	{ x = -14, z = 1, width = 7, height = 6, turn = 90 },
	{ x = 14, z = -2, width = 5, height = 3, turn = 90 },
	{ x = 14, z = 8, width = 4, height = 7, turn = 90 },
	{ x = 4, z = 11, width = 6, height = 2, turn = 0 },
}

function Ruins.build(parent: Instance)
	for index, place in Config.ruins do
		local model = PartMaker.model("Ruins", parent)
		local center = CFrame.new(place.x, 0, place.z) * CFrame.Angles(0, math.rad(index * 50), 0)

		for _, wall in WALLS do
			local spot = center * CFrame.new(wall.x, 0, wall.z)
			local ground = Shape.heightAt(spot.X, spot.Z)
			PartMaker.make(
				"BrokenWall",
				Vector3.new(wall.width, wall.height + ROOTS, 2),
				(spot + Vector3.new(0, ground + (wall.height - ROOTS) / 2, 0))
					* CFrame.Angles(0, math.rad(wall.turn), 0),
				Enum.Material.Cobblestone,
				STONE,
				model
			)
		end

		for step = 1, 7 do
			local spot = center
				* CFrame.new(math.cos(step * 2.4) * step, 0, math.sin(step * 2.4) * step)
			local ground = Shape.heightAt(spot.X, spot.Z)
			PartMaker.make(
				"FloorStone",
				Vector3.new(4, 1, 3),
				(spot + Vector3.new(0, ground, 0)) * CFrame.Angles(0, step, 0),
				Enum.Material.Slate,
				STONE,
				model
			)
		end
	end
end

return Ruins
