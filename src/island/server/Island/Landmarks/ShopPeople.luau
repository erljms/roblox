--!strict
-- Shares the parts of the merchant and the dogs with the players, and says when they are at the shop. They walk
-- on each player's own screen, so the server only sends a few times and the day.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BigDogShape = require(ReplicatedStorage.Shared.Island.BigDogShape)
local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local CampTrips = require(ReplicatedStorage.Shared.Island.CampTrips)
local MerchantFaces = require(ReplicatedStorage.Shared.Island.MerchantFaces)
local MerchantShape = require(ReplicatedStorage.Shared.Island.MerchantShape)
local PawPrint = require(ReplicatedStorage.Shared.Island.PawPrint)
local SmallDogShape = require(ReplicatedStorage.Shared.Island.SmallDogShape)

local PlantModels = require(script.Parent.Parent.PlantModels)

local ShopPeople = {}

-- Large enough for their shadow to matter.
local SHADOWS = {
	Torso = true,
	Thigh = true,
	Shin = true,
	Head = true,
	BigDogBody = true,
	BigDogHead = true,
	SmallDogBody = true,
}
-- So long ago that they are gone, whatever they were doing.
local LONG_AGO = 1000

local folder: Folder? = nil
local isOpen = true
local cameAt = 0

-- Tells every screen, also those of players who join later.
function ShopPeople.share(name: string, value: (number | string | Vector3)?)
	if folder then
		folder:SetAttribute(name, value)
	end
end

function ShopPeople.build(day: number)
	local models = table.clone(MerchantShape.models)
	for _, more in
		{ BigDogShape.models, SmallDogShape.models, MerchantFaces.models, PawPrint.models }
	do
		for name, model in more do
			models[name] = model
		end
	end
	local made = PlantModels.build(models)
	made.Name = "ShopPeople"
	for _, part in made:GetChildren() do
		if part:IsA("BasePart") then
			part.CastShadow = SHADOWS[part.Name] == true
		end
	end
	folder = made
	-- They are already there when the match starts.
	cameAt = Workspace:GetServerTimeNow() - CampTrips.ARRIVE_SECONDS
	ShopPeople.share("CameAt", cameAt)
	if not isOpen then
		ShopPeople.share("LeftAt", cameAt - LONG_AGO)
	end
	ShopPeople.share("Day", day)
	-- Last, so a client that finds it finds everything in it.
	made.Parent = ReplicatedStorage
end

function ShopPeople.setDay(day: number)
	ShopPeople.share("Day", day)
end

-- Returns after how many seconds each stage begins: of CampShape.packing when they start to leave, and of
-- CampShape.unpacking when they set off from the hills.
function ShopPeople.setLook(before: CampShape.LookName, look: CampShape.LookName): { number }?
	if look == before then
		return nil
	end
	local now = Workspace:GetServerTimeNow()
	isOpen = look == "Open"
	if isOpen then
		cameAt = now
		-- In this order, so they are never back at the shop for a moment before they set off.
		ShopPeople.share("CameAt", now)
		ShopPeople.share("LeftAt", nil)
		return CampTrips.unpackStages
	elseif look == "Leaving" then
		ShopPeople.share("LeftAt", now)
		-- The same plan as on the screens.
		return CampTrips.plan(math.max(now - cameAt - CampTrips.ARRIVE_SECONDS, 0)).stages
	elseif not (look == "Closed" and before == "Leaving") then
		-- No time to walk away.
		ShopPeople.share("LeftAt", now - LONG_AGO)
	end
	return nil
end

-- Nobody can buy anything while the merchant is leaving, away or walking back.
function ShopPeople.canSell(): boolean
	return isOpen and Workspace:GetServerTimeNow() - cameAt >= CampTrips.ARRIVE_SECONDS
end

return ShopPeople
