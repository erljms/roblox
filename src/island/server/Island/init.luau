--!strict
-- Generates the island and answers questions about places on it.
--
-- start() returns only when the island is finished, so systems that start later can use it right away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Cave = require(ReplicatedStorage.Shared.Island.Cave)
local Landslides = require(ReplicatedStorage.Shared.Island.Landslides)
local ResourceSpots = require(ReplicatedStorage.Shared.Island.ResourceSpots)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local Spawns = require(ReplicatedStorage.Shared.Island.Spawns)
local Zones = require(ReplicatedStorage.Shared.Island.Zones)

local CaveEntrance = require(script.Landmarks.CaveEntrance)
local CaveInside = require(script.Landmarks.CaveInside)
local DebugView = require(script.DebugView)
local GroundCheck = require(script.GroundCheck)
local LandslideAreas = require(script.Landmarks.LandslideAreas)
local PlantModels = require(script.PlantModels)
local RareFlower = require(script.RareFlower)
local Ruins = require(script.Landmarks.Ruins)
local HidingRocks = require(script.Landmarks.HidingRocks)
local LostDog = require(script.Landmarks.LostDog)
local ShopCamp = require(script.Landmarks.ShopCamp)
local ShopCampTest = require(script.Landmarks.ShopCampTest)
local ShopWeather = require(script.Landmarks.ShopWeather)
local SirenTower = require(script.Landmarks.SirenTower)
local TerrainWriter = require(script.TerrainWriter)
local Waterfall = require(script.Landmarks.Waterfall)
local WreckedShip = require(script.Landmarks.WreckedShip)

local landslideAreas: { BasePart } = {}
local resourceSpots: { [string]: { CFrame } } = {}

-- Studio's Baseplate template comes with its own floor and spawn, which would stick out of ours.
local function clearTemplate()
	for _, child in Workspace:GetChildren() do
		if child.Name == "Baseplate" or child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
end

local function pickResourceSpots()
	local seed = Random.new():NextInteger(1, 1000000)
	for _, kind in ResourceSpots.kinds do
		local places: { CFrame } = {}
		for _, spot in ResourceSpots.pick(kind, seed) do
			table.insert(
				places,
				CFrame.new(spot.x, spot.y, spot.z) * CFrame.Angles(0, spot.turn, 0)
			)
		end
		resourceSpots[kind] = places
	end
end

local function getTakenSpots(): { { x: number, y: number, z: number } }
	local taken = {}
	for _, places in resourceSpots do
		for _, place in places do
			table.insert(taken, { x = place.X, y = place.Y, z = place.Z })
		end
	end
	return taken
end

local function getSpawnPoints(): { CFrame }
	local points: { CFrame } = {}
	for _, spawnPlace in Spawns.all() do
		table.insert(
			points,
			CFrame.lookAlong(
				Vector3.new(spawnPlace.x, spawnPlace.y, spawnPlace.z),
				Vector3.new(spawnPlace.facingX, 0, spawnPlace.facingZ)
			)
		)
	end
	return points
end

local Island: Contracts.Island = {
	start = function()
		local startedAt = os.clock()
		clearTemplate()

		local folder = Instance.new("Folder")
		folder.Name = "Island"
		folder.Parent = Workspace

		TerrainWriter.build(folder)
		local groundAt = os.clock()
		Ruins.build(folder)
		Waterfall.build(folder)
		CaveEntrance.build(folder)
		CaveInside.build(folder)
		WreckedShip.build(folder)
		ShopCamp.build(folder)
		HidingRocks.build(folder)
		ShopWeather.start()
		ShopCampTest.start(folder)
		SirenTower.build(folder)
		landslideAreas = LandslideAreas.build(folder)
		local modelsFrom = os.clock()
		PlantModels.share()
		local modelsAt = os.clock()
		pickResourceSpots()
		RareFlower.start(getTakenSpots(), folder)
		LostDog.start(getTakenSpots(), folder)
		DebugView.build(folder)

		if Debug.enabled then
			print(
				string.format(
					"Island built in %.1f seconds: ground %.1f, landmarks %.1f, plants %.1f, spots %.1f",
					os.clock() - startedAt,
					groundAt - startedAt,
					modelsFrom - groundAt,
					modelsAt - modelsFrom,
					os.clock() - modelsAt
				)
			)
			GroundCheck.run()
		end
	end,

	getArea = function(position)
		return Zones.areaAt(position.X, position.Z, position.Y)
	end,

	-- Every 5 in a row are next to each other, so a team can take one block of 5.
	getSpawnPoints = getSpawnPoints,

	-- Enough for a full match, already shuffled. Use only the first part when fewer people play.
	getResourceSpots = function(kind)
		local places = resourceSpots[kind]
		if places == nil then
			error(`There are no resource spots for "{kind}"`)
		end
		return table.clone(places)
	end,

	getLandslideAreas = function()
		return table.clone(landslideAreas)
	end,

	getShopSpot = function()
		local shop = Config.shop
		local ground = Vector3.new(shop.x, Shape.heightAt(shop.x, shop.z), shop.z)
		-- Faces the river, which is east of it.
		return CFrame.lookAlong(ground, Vector3.xAxis)
	end,

	isInCave = function(position)
		return Cave.contains(position.X, position.Y, position.Z)
	end,

	canBuildAt = function(position)
		return Zones.canBuildAt(position.X, position.Y, position.Z)
	end,

	isLandslideRisk = function(position)
		return Landslides.isRiskAt(position.X, position.Z)
	end,

	-- The camp is open and the merchant stands in it, not packing, away or still walking back.
	canShopSell = ShopCamp.canSell,

	dogFound = LostDog.found,
}

return Island
