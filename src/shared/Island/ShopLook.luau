--!strict
-- Decides how the shop camp looks in every kind of weather. Phase 5 knows the weather, so it asks this and
-- hands the answer to the shop camp.

local CampShape = require("./CampShape")
local Config = require("../Config/Island")

type LookName = CampShape.LookName

export type Weather = {
	-- From the siren until the typhoon ends.
	isStorm: boolean,
	-- How long ago the siren sounded.
	secondsOfStorm: number,
	-- How deep the water is at the shop, in studs.
	waterDepth: number,
	-- How long ago the last water left the shop.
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
	elseif
		wasWashedAway and (weather.isStorm or weather.secondsDry < Config.shop.returnSeconds)
	then
		return "AfterFlood"
	end
	if not weather.isStorm then
		return "Open"
	end
	local isStillThere = current == "Open" or current == "Leaving"
	return if isStillThere and weather.secondsOfStorm < Config.shop.leaveSeconds
		then "Leaving"
		else "Closed"
end

return ShopLook
