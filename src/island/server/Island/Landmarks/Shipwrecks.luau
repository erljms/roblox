--!strict
-- Puts a wrecked boat on the beach beside every group of spawns. They only tell the story: nothing on them
-- can be gathered or used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WreckShape = require(ReplicatedStorage.Shared.Island.WreckShape)
local Wrecks = require(ReplicatedStorage.Shared.Island.Wrecks)

local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local Shipwrecks = {}

local BURIED = 0.35
local WOOD = Color3.fromRGB(126, 92, 64)

-- Where the boat lies, tilted like the beach under it.
local function placeOf(wreck: Wrecks.Wreck): CFrame
	local ground = Wrecks.groundUnder(wreck)
	local forward = Vector3.new(wreck.bowX * 16, ground.bow - ground.stern, wreck.bowZ * 16)
	local right = Vector3.new(-wreck.bowZ * 10, ground.right - ground.left, wreck.bowX * 10)
	local middle = Vector3.new(wreck.x, (ground.bow + ground.stern) / 2 - BURIED, wreck.z)
	return CFrame.lookAlong(middle, forward, right:Cross(forward))
end

function Shipwrecks.build(parent: Instance)
	local templates = PlantModels.build({ Boat = WreckShape.model })
	local template = templates:FindFirstChild("Boat") :: PVInstance
	for _, wreck in Wrecks.all() do
		local model = PartMaker.model("Shipwreck", parent)
		local place = placeOf(wreck)

		local boat = template:Clone()
		if boat:IsA("BasePart") then
			-- Big enough that it would seem to float without a shadow.
			boat.CastShadow = true
		end
		boat:PivotTo(place)
		boat.Parent = model

		for _, block in WreckShape.solid do
			local solid = PartMaker.make(
				"Hull",
				Vector3.new(block[1], block[2], block[3]),
				place * CFrame.new(0, block[2] / 2, block[4]),
				Enum.Material.Wood,
				WOOD,
				model
			)
			solid.Transparency = 1
			solid.CastShadow = false
		end
	end
	templates:Destroy()
end

return Shipwrecks
