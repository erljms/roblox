--!strict
-- Lets the shop camp follow the weather: the merchant leaves at the siren and comes back when the soil is dry. It reads
-- the attributes that Typhoon writes for the screens, so Island doesn't need Typhoon, which starts after it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local ShopLook = require(ReplicatedStorage.Shared.Island.ShopLook)
local Soil = require(ReplicatedStorage.Shared.Island.Soil)

local ShopCamp = require(script.Parent.ShopCamp)

local ShopWeather = {}

local FOLLOW_SECONDS = 0.5
-- The driftwood moves when the water rose or sank this much.
local DEPTH_STEP = 0.2
local IS_STORM: { [string]: boolean } = { Siren = true, Typhoon = true, Eye = true }

local isPaused = false

local function numberOf(name: string): number
	local value = Workspace:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function floodY(): number?
	if Workspace:GetAttribute(Messages.floodY) == nil then
		return nil
	end
	local seconds = Workspace:GetServerTimeNow() - numberOf(Messages.floodAt)
	return numberOf(Messages.floodY) + numberOf(Messages.floodSpeed) * seconds
end

local function follow()
	local stormAt: number? = nil
	local wetAt = -math.huge
	local shownDepth, shownDay = 0, 0
	while true do
		task.wait(FOLLOW_SECONDS)
		local now = os.clock()
		local water = floodY()
		local depth = if water then math.max(water - Soil.GROUND_Y, 0) else 0
		local state = tostring(Workspace:GetAttribute(Messages.state))
		local isStorm = IS_STORM[state] == true
		stormAt = if isStorm then stormAt or now else nil
		if Soil.isSoaked(state, water) then
			wetAt = now
		end
		local day = ShopWeather.day()
		if day ~= shownDay and day > 0 then
			shownDay = day
			ShopCamp.setDay(day)
		end
		if isPaused then
			continue
		end
		ShopCamp.setWetness(Soil.wetness(now - wetAt))
		local current = ShopCamp.getLook()
		local look = ShopLook.next(current, {
			isStorm = isStorm,
			secondsOfStorm = if stormAt then now - stormAt else 0,
			waterDepth = depth,
			secondsDry = now - wetAt,
		})
		if look ~= current or math.abs(depth - shownDepth) >= DEPTH_STEP then
			shownDepth = depth
			ShopCamp.setLook(look, depth)
		end
	end
end

-- 0 until the match's clock has started.
function ShopWeather.day(): number
	return numberOf(Messages.day)
end

-- Only for the test buttons, which show a look of their own.
function ShopWeather.setPaused(paused: boolean)
	isPaused = paused
end

function ShopWeather.start()
	task.spawn(follow)
end

return ShopWeather
