--!strict
-- Decides how the shop camp looks in every kind of weather. Phase 5 knows the weather, so it asks this and
-- hands the answer to the shop camp.

local CampShape = require("./CampShape")
local Config = require("../Config/Island")
local Soil = require("./Soil")

type LookName = CampShape.LookName

export type Weather = {
	-- From the siren until the typhoon ends.
	isStorm: boolean,
	-- How long ago the siren sounded.
	secondsOfStorm: number,
	-- How deep the water is at the shop, in studs.
	waterDepth: number,
	-- How long ago the last rain or water wet the soil at the shop.
	secondsDry: number,
}

local ShopLook = {}

function ShopLook.next(current: LookName, weather: Weather): LookName
	local wasWashedAway = current == "Flooded" or current == "AfterFlood"
	if weather.waterDepth >= Config.shop.goneAtDepth then
		return "Flooded"
	elseif weather.waterDepth > 0 then
		-- Tents don't come back while the water goes down.
		return if wasWashedAway then "Flooded" else "Closed"
	end
	local isStillThere = current == "Open" or current == "Leaving"
	if not weather.isStorm and (isStillThere or Soil.wetness(weather.secondsDry) == 0) then
		-- The merchant comes back as soon as the soil is dry.
		return "Open"
	elseif wasWashedAway then
		return "AfterFlood"
	end
	return if isStillThere and weather.secondsOfStorm < Config.shop.leaveSeconds
		then "Leaving"
		else "Closed"
end

return ShopLook
