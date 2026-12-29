--!strict
-- Puts the shop camp at the shop spot, and changes how it looks. ShopWeather says when. It is only for looks: Money does
-- the buying and selling.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CampParts = require(ReplicatedStorage.Shared.Island.CampParts)
local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local Config = require(ReplicatedStorage.Shared.Config.Island)
local PlantShapes = require(ReplicatedStorage.Shared.Island.PlantShapes)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)

local CampEffects = require(script.Parent.CampEffects)
local LostDog = require(script.Parent.LostDog)
local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)
local ShopPeople = require(script.Parent.ShopPeople)

local ShopCamp = {}

local WOOD = Color3.fromRGB(126, 92, 64)
local PAINT = Color3.fromRGB(58, 42, 32)
-- How long a fire steams after water went over it.
local STEAM_SECONDS = 6
-- Driftwood lies this far above the ground when the water is gone.
local DRIFT_ON_GROUND = 0.6
-- The mud after a flood is this high. It sinks into the ground while the soil dries.
local MUD_HEIGHT = 0.8
-- A player's middle is this far above their feet.
local STANDING_HEIGHT = 3

local camp: Model? = nil
-- Every piece of every look. Only those of the current look are in the world.
local pieces: { [string]: Model } = {}
local currentLook: CampShape.LookName = "Open"
-- What stands there while the merchant packs or unpacks, instead of the current look.
local passing: CampShape.Look? = nil
-- Goes up with every new look, so what was planned for an earlier one doesn't happen any more.
local lookNumber = 0
local steam: ParticleEmitter? = nil
local currentDepth = 0
-- The deepest water since the merchant left.
local deepest = 0
local wetness = 1
local currentDay = 1

-- The front of the camp is its +z side, and it has to point east, to the river.
local function campPlace(): CFrame
	local shop = Config.shop
	local ground = Vector3.new(shop.x, Shape.heightAt(shop.x, shop.z), shop.z)
	return CFrame.lookAlong(ground, -Vector3.xAxis)
end

-- The middle of the flames.
local function firePlace(): CFrame
	local at = CampShape.fire
	return campPlace() * CFrame.new(at.x, at.y, at.z)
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
	CampEffects.hide(board)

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
			CampEffects.addFire(model, firePlace())
		elseif name == "DeadFire" then
			steam = CampEffects.addSteam(model, firePlace())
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
	local look = passing or CampShape.looks[currentLook]
	local isShown: { [string]: boolean } = {}
	for _, name in look.models do
		isShown[name] = true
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

-- How wet the ground is, from 0 to 1.
function ShopCamp.setWetness(share: number)
	local mud = pieces.Mud
	if share == wetness or mud == nil then
		return
	end
	wetness = share
	mud:PivotTo(campPlace() - Vector3.new(0, MUD_HEIGHT * (1 - share), 0))
end

-- Changes the camp step by step while the merchant works, after these seconds.
local function follow(steps: { CampShape.Look }, stages: { number })
	local number = lookNumber
	for index, seconds in stages do
		task.delay(seconds, function()
			if lookNumber ~= number then
				return
			end
			passing = steps[index]
			show()
			local cloud = steam
			if steps == CampShape.packing and index == 1 and cloud then
				cloud.Enabled = true
				task.wait(STEAM_SECONDS)
				cloud.Enabled = false
			end
		end)
	end
end

-- `waterDepth` is how deep the flood is at the shop, for the driftwood that floats on it.
function ShopCamp.setLook(wanted: CampShape.LookName, waterDepth: number?)
	-- A merchant who isn't back yet has nothing to pack, and turns around.
	local look = wanted
	if wanted == "Leaving" and currentLook == "Open" and not ShopPeople.canSell() then
		-- After a heavy flood the tents aren't up yet.
		look = if passing == CampShape.looks.AfterFlood then "AfterFlood" else "Closed"
	end
	deepest = math.max(deepest, waterDepth or 0)
	if look == "Open" and look ~= currentLook then
		-- First, so no screen shows the small dog on the way down when it is lost.
		LostDog.merchantReturns(deepest)
		deepest = 0
	elseif look ~= "Open" and currentLook == "Open" then
		LostDog.stormComes()
	end
	local stages = ShopPeople.setLook(currentLook, look)
	if look ~= currentLook then
		lookNumber += 1
		-- Until the merchant is back from the hills, the camp stays as it was.
		passing = if look == "Open" then passing or CampShape.looks[currentLook] else nil
	end
	currentLook = look
	currentDepth = waterDepth or 0
	show()
	if stages then
		follow(if look == "Open" then CampShape.unpacking else CampShape.packing, stages)
	end
end

-- Gives the merchant the face of this day.
function ShopCamp.setDay(day: number)
	currentDay = day
	ShopPeople.setDay(day)
end

-- For Island.canShopSell, which Money asks before every purchase. The merchant must be there, not leaving, away or walking back.
function ShopCamp.canSell(): boolean
	return ShopPeople.canSell()
end

function ShopCamp.getLook(): CampShape.LookName
	return currentLook
end

function ShopCamp.build(parent: Instance)
	camp = PartMaker.model("ShopCamp", parent)
	makePieces(CampShape.looks.Open.models)
	show()
	ShopPeople.build(currentDay)
	-- Joining takes a moment, so what isn't needed yet doesn't hold up the match.
	task.spawn(function()
		for _, look in CampShape.looks do
			makePieces(look.models)
			show()
		end
	end)
end

return ShopCamp
