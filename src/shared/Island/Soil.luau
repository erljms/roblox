--!strict
-- How wet the soil is. Rain and floods soak it, and it dries after them. The server and the screens both ask this,
-- so the merchant comes back when players see dry ground.

local Config = require("../Config/Island")
local Shape = require("./Shape")

local Soil = {}

-- The low ground, where the water stays the longest.
Soil.GROUND_Y = Shape.heightAt(Config.shop.x, Config.shop.z)

local IS_RAINY: { [string]: boolean } = { Typhoon = true, Eye = true }

-- Whether the soil gets wet now. `state` is a Messages.State, and `floodY` is nil without a flood.
function Soil.isSoaked(state: string, floodY: number?): boolean
	return IS_RAINY[state] == true or (floodY ~= nil and floodY > Soil.GROUND_Y)
end

-- 1 right after rain or water, and 0 when it is dry.
function Soil.wetness(secondsDry: number): number
	return math.clamp(1 - secondsDry / Config.soil.drySeconds, 0, 1)
end

return Soil
