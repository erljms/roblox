--!strict
-- Shares the parts of the merchant and the pig with the players, and says when they are at the shop. They walk
-- on each player's own screen, so the server only sends a few times and the day.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CampLife = require(ReplicatedStorage.Shared.Island.CampLife)
local CampShape = require(ReplicatedStorage.Shared.Island.CampShape)
local MerchantFaces = require(ReplicatedStorage.Shared.Island.MerchantFaces)
local MerchantShape = require(ReplicatedStorage.Shared.Island.MerchantShape)
local PigFaces = require(ReplicatedStorage.Shared.Island.PigFaces)
local PigShape = require(ReplicatedStorage.Shared.Island.PigShape)

local PlantModels = require(script.Parent.Parent.PlantModels)

local ShopPeople = {}

-- Large enough for their shadow to matter.
local SHADOWS =
	{ Torso = true, Thigh = true, Shin = true, Head = true, PigBody = true, PigStall = true }
-- So long ago that they are gone, whatever they were doing.
local LONG_AGO = 1000

local folder: Folder? = nil
local isOpen = true
local cameAt = 0

local function share(name: string, value: number?)
	if folder then
		folder:SetAttribute(name, value)
	end
end

function ShopPeople.build(day: number)
	local models = table.clone(MerchantShape.models)
	for _, more in { PigShape.models, PigFaces.models, MerchantFaces.models } do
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
	cameAt = Workspace:GetServerTimeNow() - CampLife.ARRIVE_SECONDS
	share("CameAt", cameAt)
	if not isOpen then
		share("LeftAt", cameAt - LONG_AGO)
	end
	share("Day", day)
	-- Last, so a client that finds it finds everything in it.
	made.Parent = ReplicatedStorage
end

function ShopPeople.setDay(day: number)
	share("Day", day)
end

function ShopPeople.setLook(before: CampShape.LookName, look: CampShape.LookName)
	if look == before then
		return
	end
	local now = Workspace:GetServerTimeNow()
	isOpen = look == "Open"
	if isOpen then
		cameAt = now
		share("CameAt", now)
		share("LeftAt", nil)
	elseif look == "Leaving" then
		share("LeftAt", now)
	elseif not (look == "Closed" and before == "Leaving") then
		-- No time to walk away.
		share("LeftAt", now - LONG_AGO)
	end
end

-- Nobody can buy anything while the merchant is leaving, away or walking back.
function ShopPeople.canSell(): boolean
	return isOpen and Workspace:GetServerTimeNow() - cameAt >= CampLife.ARRIVE_SECONDS
end

return ShopPeople
