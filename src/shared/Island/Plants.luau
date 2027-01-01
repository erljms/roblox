--!strict
-- What each plant looks like, as a list of simple pieces around the point where it stands. Plain data, so
-- it can be checked and drawn outside Roblox. PlantModels turns it into Roblox parts.

local GatherPlants = require("./GatherPlants")
local PlantShapes = require("./PlantShapes")
local SceneryPlants = require("./SceneryPlants")
local SeaAnimals = require("./SeaAnimals")

export type Piece = PlantShapes.Piece
export type Model = PlantShapes.Model

-- Players bump into these. Pebbles are left out, because nobody should trip over them.
local solid: { [string]: boolean } = {
	SmallStones = true,
	MediumStones = true,
	LargeStones = true,
	GrassRock = true,
	MossSlab = true,
	MossRock = true,
	ReefRock = true,
	SeaRock = true,
}

-- Swimmers can climb onto these, so the search for a place to climb out of the water has to find them.
local climbable: { [string]: boolean } = {
	SmallStones = true,
	MediumStones = true,
	LargeStones = true,
}

return {
	solid = solid,
	climbable = climbable,
	scenery = SceneryPlants,
	markers = GatherPlants,
	seaAnimals = SeaAnimals,
}
