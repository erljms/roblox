--!strict
-- Puts the big shipwreck on the beach. It only tells the story of how players got stuck here: nothing on it
-- can be gathered or used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shipwreck = require(ReplicatedStorage.Shared.Island.Shipwreck)
local WreckShape = require(ReplicatedStorage.Shared.Island.WreckShape)

local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local WreckedShip = {}

local WOOD = Color3.fromRGB(126, 92, 64)

function WreckedShip.build(parent: Instance)
	local spot = Shipwreck.place()
	local place = CFrame.lookAlong(
		Vector3.new(spot.x, Config.seaLevel, spot.z),
		Vector3.new(spot.bowX, 0, spot.bowZ)
	)
	local model = PartMaker.model("Shipwreck", parent)
	-- Players far down the beach have to see it too, and Roblox normally hides what is far away.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local ship = PlantModels.build(WreckShape.models)
	for _, part in ship:GetChildren() do
		local piece = part :: PVInstance
		if piece:IsA("BasePart") then
			piece.CastShadow = true
		end
		piece:PivotTo(place)
		piece.Parent = model
	end
	ship:Destroy()

	for _, block in WreckShape.solids do
		local at, turn = block.place, block.turn
		local solid = PartMaker.make(
			"Hull",
			Vector3.new(block.size[1], block.size[2], block.size[3]),
			place
				* CFrame.fromMatrix(
					Vector3.new(at[1], at[2], at[3]),
					Vector3.new(turn[1][1], turn[2][1], turn[3][1]),
					Vector3.new(turn[1][2], turn[2][2], turn[3][2]),
					Vector3.new(turn[1][3], turn[2][3], turn[3][3])
				),
			Enum.Material.Wood,
			WOOD,
			model
		)
		solid.Transparency = 1
		solid.CastShadow = false
	end
end

return WreckedShip
