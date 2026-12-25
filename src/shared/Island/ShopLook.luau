--!strict
-- Decides how the shop camp looks in every kind of weather. Phase 5 knows the weather, so it asks this and
-- hands the answer to the shop camp.

local CampShape = require("./CampShape")
local Config = require("../Config/Island")

type LookName = CampShape.LookName

export type Weather = {
	-- From the siren until the typhoon ends.
	isStorm: boolean,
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
	return if weather.isStorm then "Closed" else "Open"
end

return ShopLook
