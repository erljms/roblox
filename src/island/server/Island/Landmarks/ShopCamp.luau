--!strict
-- Puts the shop camp at the shop spot, and changes how it looks with the weather and the day. It is only for looks:
-- Phase 7 adds the buying and selling.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CampParts = require(ReplicatedStorage.Shared.Island.CampParts)
local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local Config = require(ReplicatedStorage.Shared.Config.Island)
local MerchantFaces = require(ReplicatedStorage.Shared.Island.MerchantFaces)
local NightFire = require(ReplicatedStorage.Shared.Island.NightFire)
local PlantShapes = require(ReplicatedStorage.Shared.Island.PlantShapes)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)

local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local ShopCamp = {}

local WOOD = Color3.fromRGB(126, 92, 64)
local PAINT = Color3.fromRGB(58, 42, 32)
local FIRE_COLOR = Color3.fromRGB(255, 140, 50)
local FIRE_EDGE = Color3.fromRGB(200, 60, 20)
local FIRE_LIGHT = Color3.fromRGB(255, 160, 90)
-- Driftwood lies this far above the ground when the water is gone.
local DRIFT_ON_GROUND = 0.6
-- A player's middle is this far above their feet.
local STANDING_HEIGHT = 3

local camp: Model? = nil
-- Every piece of every look. Only those of the current look are in the world.
local pieces: { [string]: Model } = {}
local currentLook: CampShape.LookName = "Open"
local currentDepth = 0
local currentDay = 1

-- The front of the camp is its +z side, and it has to point east, to the river.
local function campPlace(): CFrame
	local shop = Config.shop
	local ground = Vector3.new(shop.x, Shape.heightAt(shop.x, shop.z), shop.z)
	return CFrame.lookAlong(ground, -Vector3.xAxis)
end

local function solidPlace(block: CampParts.Solid): CFrame
	local at, turn = block.place, block.turn
	return campPlace()
		* CFrame.fromMatrix(
			Vector3.new(at[1], at[2], at[3]),
			Vector3.new(turn[1][1], turn[2][1], turn[3][1]),
			Vector3.new(turn[1][2], turn[2][2], turn[3][2]),
			Vector3.new(turn[1][3], turn[2][3], turn[3][3])
		)
end

local function hide(part: Part)
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

local function addFire(parent: Instance)
	local at = CampShape.fire
	local flames = PartMaker.make(
		"Flames",
		Vector3.one,
		campPlace() * CFrame.new(at.x, at.y, at.z),
		Enum.Material.SmoothPlastic,
		FIRE_COLOR,
		parent
	)
	hide(flames)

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

local function addWords(sign: CampShape.Sign, parent: Instance)
	local at = sign.place
	local board = PartMaker.make(
		"Words",
		Vector3.new(4.4, 1.9, 0.05),
		campPlace()
			* CFrame.new(at[1], at[2], at[3])
			* CFrame.Angles(0, 0, math.rad(sign.roll))
			* CFrame.new(0, 0, 0.13),
		Enum.Material.SmoothPlastic,
		WOOD,
		parent
	)
	hide(board)

	local gui = Instance.new("SurfaceGui")
	-- The camp's +z side.
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = board
	for _, line in { { "CLOSED", 0.05, 0.6 }, { "Back after the storm", 0.66, 0.24 } } do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.04, line[2] :: number)
		label.Size = UDim2.fromScale(0.92, line[3] :: number)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = PAINT
		label.Text = line[1] :: string
		label.Parent = gui
	end
end

local function makePieces(names: { string })
	local shapes: { [string]: PlantShapes.Model } = {}
	for _, name in names do
		if pieces[name] == nil then
			shapes[name] = CampShape.models[name]
		end
	end
	local folder = PlantModels.build(shapes)
	for _, child in folder:GetChildren() do
		local joined = child :: PVInstance
		local name = joined.Name
		local model = PartMaker.model(name, folder)
		if joined:IsA("BasePart") then
			joined.CastShadow = CampShape.shadows[name] == true
		end
		joined:PivotTo(campPlace())
		joined.Parent = model
		-- So setLook can move the driftwood with the water.
		model.WorldPivot = campPlace()

		for _, block in CampShape.solids[name] or {} do
			local size = Vector3.new(block.size[1], block.size[2], block.size[3])
			local solid =
				PartMaker.make("Solid", size, solidPlace(block), Enum.Material.Wood, WOOD, model)
			solid.Transparency = 1
			solid.CastShadow = false
		end
		local sign = CampShape.signs[name]
		if sign then
			addWords(sign, model)
		end
		if name == "Campfire" then
			addFire(model)
		end
		model.Parent = nil
		pieces[name] = model
	end
	folder:Destroy()
end

-- Lifts players who stand where something solid just appeared, so nobody gets stuck in it.
local function freePlayers(name: string)
	for _, block in CampShape.solids[name] or {} do
		local place = solidPlace(block)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character == nil then
				continue
			end
			local at = place:PointToObjectSpace(character:GetPivot().Position)
			if
				math.abs(at.X) < block.size[1] / 2 + 1
				and math.abs(at.Z) < block.size[3] / 2 + 1
				and at.Y > -block.size[2] / 2 - 1
				and at.Y < block.size[2] / 2 + STANDING_HEIGHT - 0.5
			then
				local lift = block.size[2] / 2 + STANDING_HEIGHT + 0.5 - at.Y
				character:PivotTo(character:GetPivot() + Vector3.new(0, lift, 0))
			end
		end
	end
end

local function show()
	local parent = camp
	if parent == nil then
		return
	end
	local isShown: { [string]: boolean } = {}
	for _, name in CampShape.looks[currentLook].models do
		isShown[name] = true
	end
	if isShown.Merchant then
		isShown[MerchantFaces.pick(currentDay, currentLook == "Leaving")] = true
	end
	for name, model in pieces do
		if not isShown[name] then
			model.Parent = nil
		elseif model.Parent == nil then
			model.Parent = parent
			freePlayers(name)
		end
	end
	local driftwood = pieces.Driftwood
	if driftwood then
		local height = if currentLook == "Flooded"
			then math.max(currentDepth, DRIFT_ON_GROUND)
			else DRIFT_ON_GROUND
		driftwood:PivotTo(campPlace() + Vector3.new(0, height, 0))
	end
end

-- `waterDepth` is how deep the flood is at the shop, for the driftwood that floats on it.
function ShopCamp.setLook(look: CampShape.LookName, waterDepth: number?)
	currentLook = look
	currentDepth = waterDepth or 0
	show()
end

-- Gives the merchant the face of this day.
function ShopCamp.setDay(day: number)
	currentDay = day
	show()
end

function ShopCamp.getLook(): CampShape.LookName
	return currentLook
end

function ShopCamp.build(parent: Instance)
	camp = PartMaker.model("ShopCamp", parent)
	makePieces(CampShape.looks.Open.models)
	makePieces({ MerchantFaces.pick(currentDay, false) })
	show()
	-- Joining takes a moment, so what isn't needed yet doesn't hold up the match.
	task.spawn(function()
		for _, look in CampShape.looks do
			makePieces(look.models)
			show()
		end
		for name in MerchantFaces.models do
			makePieces({ name })
			show()
		end
	end)
end

return ShopCamp
