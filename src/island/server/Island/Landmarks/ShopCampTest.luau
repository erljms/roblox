--!strict
-- Studio-only: lets the shop camp follow the weather that the screens see, until both of us agree on the
-- functions for this in Contracts. One button also switches the camp to its next look, with a sheet of water as the flood,
-- and another goes to the next day.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local Config = require(ReplicatedStorage.Shared.Config.Island)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local ShopLook = require(ReplicatedStorage.Shared.Island.ShopLook)

local PartMaker = require(script.Parent.PartMaker)
local ShopCamp = require(script.Parent.ShopCamp)

local ShopCampTest = {}

local WATER_SIZE = 200
local WATER_COLOR = Color3.fromRGB(125, 122, 96)
-- { look, depth of the water in studs }
type Step = { look: CampShape.LookName, depth: number }
local STEPS: { Step } = {
	{ look = "Open", depth = 0 },
	{ look = "Leaving", depth = 0 },
	{ look = "Closed", depth = 0.65 },
	{ look = "Flooded", depth = Config.shop.goneAtDepth },
	{ look = "AfterFlood", depth = 0 },
}

local FOLLOW_SECONDS = 0.5
-- The driftwood moves when the water rose or sank this much.
local DEPTH_STEP = 0.2
local IS_STORM: { [string]: boolean } = { Siren = true, Typhoon = true, Eye = true }

local function numberOf(name: string): number
	local value = Workspace:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function depthAt(ground: number): number
	if Workspace:GetAttribute(Messages.floodY) == nil then
		return 0
	end
	local seconds = Workspace:GetServerTimeNow() - numberOf(Messages.floodAt)
	local y = numberOf(Messages.floodY) + numberOf(Messages.floodSpeed) * seconds
	return math.max(y - ground, 0)
end

-- Never returns. Rests while the button shows another look than the first one.
local function followWeather(ground: number, isResting: () -> boolean)
	local stormAt: number? = nil
	local wetAt = -math.huge
	local shownDepth, shownDay = 0, 0
	while true do
		task.wait(FOLLOW_SECONDS)
		local now = os.clock()
		local depth = depthAt(ground)
		local isStorm = IS_STORM[tostring(Workspace:GetAttribute(Messages.state))] == true
		stormAt = if isStorm then stormAt or now else nil
		if depth > 0 then
			wetAt = now
		end
		local day = numberOf(Messages.day)
		if day ~= shownDay and day > 0 then
			shownDay = day
			ShopCamp.setDay(day)
		end
		if isResting() then
			continue
		end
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

function ShopCampTest.start(parent: Instance)
	if not (Debug.enabled and RunService:IsStudio()) then
		return
	end
	local shop = Config.shop
	local ground = Shape.heightAt(shop.x, shop.z)
	local water: Part? = nil
	local step = 1
	local extraDays = 0
	Remotes.create("ShopDayTest").OnServerEvent:Connect(function()
		extraDays += 1
		ShopCamp.setDay(math.max(numberOf(Messages.day), 1) + extraDays)
	end)
	task.spawn(followWeather, ground, function()
		return step ~= 1
	end)
	Remotes.create("ShopLookTest").OnServerEvent:Connect(function()
		step = step % #STEPS + 1
		local look, depth = STEPS[step].look, STEPS[step].depth
		ShopCamp.setLook(look, depth)
		if water then
			water:Destroy()
			water = nil
		end
		if depth > 0 then
			local sheet = PartMaker.make(
				"TestFlood",
				Vector3.new(WATER_SIZE, 0.2, WATER_SIZE),
				CFrame.new(shop.x, ground + depth - 0.1, shop.z),
				Enum.Material.SmoothPlastic,
				WATER_COLOR,
				parent
			)
			sheet.Transparency = 0.25
			sheet.CanCollide = false
			sheet.CanTouch = false
			sheet.CanQuery = false
			sheet.CastShadow = false
			water = sheet
		end
	end)
end

return ShopCampTest
