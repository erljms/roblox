--!strict
-- Makes the iron cave easy to find: a wooden frame with a blank sign at the entrance. It has no lamps, because
-- the brother wants the cave dark, with only the stones of CaveInside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local PartMaker = require(script.Parent.PartMaker)

local CaveEntrance = {}

local WOOD = Color3.fromRGB(104, 76, 50)
local HALF_WIDTH = 10
local HEIGHT = 13
local ROOTS = 3

function CaveEntrance.build(parent: Instance)
	local model = PartMaker.model("CaveEntrance", parent)
	local cave = Config.cave
	local first = cave.points[1]
	local door = Vector3.new(cave.doorX, first.floor, first.z)

	for _, side in { -1, 1 } do
		PartMaker.make(
			"Post",
			Vector3.new(2, HEIGHT + ROOTS, 2),
			CFrame.new(door + Vector3.new(0, (HEIGHT - ROOTS) / 2, side * HALF_WIDTH)),
			Enum.Material.Wood,
			WOOD,
			model
		)
	end
	PartMaker.make(
		"Beam",
		Vector3.new(2.4, 2, HALF_WIDTH * 2 + 6),
		CFrame.new(door + Vector3.new(0, HEIGHT + 1, 0)),
		Enum.Material.Wood,
		WOOD,
		model
	)

	-- A plain board, because the brother wanted no name on it.
	PartMaker.make(
		"Sign",
		Vector3.new(14, 4, 0.6),
		CFrame.lookAlong(door + Vector3.new(-2, HEIGHT + 3, 0), -Vector3.xAxis),
		Enum.Material.WoodPlanks,
		WOOD,
		model
	)
end

return CaveEntrance
