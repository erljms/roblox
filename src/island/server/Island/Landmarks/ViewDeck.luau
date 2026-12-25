--!strict
-- The old view deck: an open platform on a solid stone base. There is nothing to hide under.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local ViewDeck = {}

local WOOD = Color3.fromRGB(120, 90, 62)
local STONE = Color3.fromRGB(125, 122, 115)
local BOARD_HEIGHT = 1
local RAIL_HEIGHT = 3.5
local POST_GAP = 6

function ViewDeck.build(parent: Instance)
	local deck = Config.viewDeck
	local model = PartMaker.model("ViewDeck", parent)

	-- The back edge faces the mountain, so the deck looks out over the island.
	local ground = Vector3.new(deck.x, 0, deck.z)
	local toMountain = Vector3.new(Config.mountain.x, 0, Config.mountain.z)
	local flat = CFrame.lookAt(ground, toMountain)

	-- Level with the highest ground it touches, so players can walk straight on from the back.
	local lowest, highest = math.huge, -math.huge
	for across = -deck.width / 2, deck.width / 2, 4 do
		for along = -deck.depth / 2, deck.depth / 2, 4 do
			local corner = flat * Vector3.new(across, 0, along)
			local height = Shape.heightAt(corner.X, corner.Z)
			lowest = math.min(lowest, height)
			highest = math.max(highest, height)
		end
	end

	local floorTop = highest + 0.5
	local baseHeight = floorTop - BOARD_HEIGHT - (lowest - 4)
	PartMaker.make(
		"Base",
		Vector3.new(deck.width, baseHeight, deck.depth),
		flat + Vector3.new(0, floorTop - BOARD_HEIGHT - baseHeight / 2, 0),
		Enum.Material.Cobblestone,
		STONE,
		model
	)
	PartMaker.make(
		"Floor",
		Vector3.new(deck.width + 2, BOARD_HEIGHT, deck.depth + 2),
		flat + Vector3.new(0, floorTop - BOARD_HEIGHT / 2, 0),
		Enum.Material.WoodPlanks,
		WOOD,
		model
	)

	local onFloor = flat + Vector3.new(0, floorTop, 0)
	local function railing(from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		local along = (to - from).Unit
		for distance = 0, length, POST_GAP do
			PartMaker.make(
				"RailPost",
				Vector3.new(0.6, RAIL_HEIGHT, 0.6),
				onFloor * CFrame.new(from + along * distance + Vector3.new(0, RAIL_HEIGHT / 2, 0)),
				Enum.Material.Wood,
				WOOD,
				model
			)
		end
		local middle = (from + to) / 2 + Vector3.new(0, RAIL_HEIGHT, 0)
		PartMaker.make(
			"Rail",
			Vector3.new(0.6, 0.6, length + 0.6),
			onFloor * CFrame.lookAlong(middle, along),
			Enum.Material.Wood,
			WOOD,
			model
		)
	end

	-- Front and sides only. In the deck's own space -Z points at the mountain.
	local right, front = deck.width / 2, deck.depth / 2
	railing(Vector3.new(-right, 0, front), Vector3.new(right, 0, front))
	railing(Vector3.new(-right, 0, -front), Vector3.new(-right, 0, front))
	railing(Vector3.new(right, 0, -front), Vector3.new(right, 0, front))
end

return ViewDeck
