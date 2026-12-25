--!strict
-- Studio-only: a button switches the shop camp to its next look, because there is no weather yet. It shows a
-- sheet of water to stand in for the flood.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local Config = require(ReplicatedStorage.Shared.Config.Island)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)

local PartMaker = require(script.Parent.PartMaker)
local ShopCamp = require(script.Parent.ShopCamp)

local ShopCampTest = {}

local WATER_SIZE = 200
local WATER_COLOR = Color3.fromRGB(125, 122, 96)
-- { look, depth of the water in studs }
type Step = { look: CampShape.LookName, depth: number }
local STEPS: { Step } = {
	{ look = "Open", depth = 0 },
	{ look = "Closed", depth = 0.65 },
	{ look = "Flooded", depth = Config.shop.goneAtDepth },
	{ look = "AfterFlood", depth = 0 },
}

function ShopCampTest.start(parent: Instance)
	if not (Debug.enabled and RunService:IsStudio()) then
		return
	end
	local shop = Config.shop
	local ground = Shape.heightAt(shop.x, shop.z)
	local water: Part? = nil
	local step = 1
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
