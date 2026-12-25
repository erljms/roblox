--!strict
-- Puts the shop camp at the shop spot. It is only for looks: Phase 7 adds the buying and selling.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local Config = require(ReplicatedStorage.Shared.Config.Island)
local NightFire = require(ReplicatedStorage.Shared.Island.NightFire)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)

local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local ShopCamp = {}

local WOOD = Color3.fromRGB(126, 92, 64)
local FIRE_COLOR = Color3.fromRGB(255, 140, 50)
local FIRE_EDGE = Color3.fromRGB(200, 60, 20)
local FIRE_LIGHT = Color3.fromRGB(255, 160, 90)

local function addFire(place: CFrame, parent: Instance)
	local at = CampShape.fire
	local flames = PartMaker.make(
		"Flames",
		Vector3.one,
		place * CFrame.new(at.x, at.y, at.z),
		Enum.Material.SmoothPlastic,
		FIRE_COLOR,
		parent
	)
	flames.Transparency = 1
	flames.CanCollide = false
	flames.CanTouch = false
	flames.CanQuery = false
	flames.CastShadow = false

	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 12
	fire.Color = FIRE_COLOR
	fire.SecondaryColor = FIRE_EDGE
	fire.Parent = flames

	local light = Instance.new("PointLight")
	light.Color = FIRE_LIGHT
	light.Brightness = 2.5
	light.Range = 40
	light.Parent = flames

	CollectionService:AddTag(flames, NightFire.TAG)
end

function ShopCamp.build(parent: Instance)
	local shop = Config.shop
	local ground = Vector3.new(shop.x, Shape.heightAt(shop.x, shop.z), shop.z)
	-- The front of the camp is its +z side, and it has to point east, to the river.
	local place = CFrame.lookAlong(ground, -Vector3.xAxis)
	local model = PartMaker.model("ShopCamp", parent)

	local camp = PlantModels.build(CampShape.models)
	for _, part in camp:GetChildren() do
		local piece = part :: PVInstance
		if piece:IsA("BasePart") then
			piece.CastShadow = CampShape.shadows[piece.Name] == true
		end
		piece:PivotTo(place)
		piece.Parent = model
	end
	camp:Destroy()

	for _, block in CampShape.solids do
		local at, turn = block.place, block.turn
		local solid = PartMaker.make(
			"Solid",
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
	addFire(place, model)
end

return ShopCamp
