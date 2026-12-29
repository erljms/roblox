--!strict
-- Once per match, after a flood, the merchant comes back without the small dog. This picks when and where, and says
-- who found it first. The screens show the dog, its paw prints and its barking.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CampTrips = require(ReplicatedStorage.Shared.Island.CampTrips)
local Carnation = require(ReplicatedStorage.Shared.Island.Carnation)
local Config = require(ReplicatedStorage.Shared.Config.LostDog)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local LostDogLife = require(ReplicatedStorage.Shared.Island.LostDogLife)
local LostDogWay = require(ReplicatedStorage.Shared.Island.LostDogWay)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Signal = require(ReplicatedStorage.Shared.Signal)

local PartMaker = require(script.Parent.PartMaker)
local ShopPeople = require(script.Parent.ShopPeople)

local LostDog = {
	-- Fires with the user id of the player who found it. Money pays them when both brothers have added this to
	-- Contracts.Island.
	found = Signal.new() :: Signal.Signal<number>,
}

-- Room for the dog, without a house, tree or rock in it.
local ROOM = Vector3.new(7, 6, 7)
local ROOM_ABOVE = 4
local TRIES = 12
local PROMPT_HEIGHT = 1.5

local random = Random.new()
local taken: { Carnation.Spot } = {}
local world: Instance? = nil
local floods = 0
local wasLost = false
-- The place to find it, while it is missing.
local finder: Part? = nil
local lostSpot: Vector3? = nil

local function clearFinder()
	if finder then
		finder:Destroy()
		finder = nil
	end
end

local function isFree(at: Vector3): boolean
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { Workspace.Terrain }
	return #Workspace:GetPartBoundsInBox(
		CFrame.new(at + Vector3.new(0, ROOM_ABOVE, 0)),
		ROOM,
		overlap
	) == 0
end

local function pickSpot(): Vector3?
	for _ = 1, TRIES do
		local spot = LostDogWay.pickSpot(random:NextInteger(1, 1000000), taken)
		if spot then
			local at = Vector3.new(spot.x, spot.y, spot.z)
			if isFree(at) and LostDogWay.find(spot.x, spot.z) then
				return at
			end
		end
	end
	return nil
end

local function canFind(player: Player, at: Vector3): boolean
	local character = player.Character
	if character == nil then
		return false
	end
	-- Survival writes this for the screens. Players who are down or out can't look for a dog.
	local state = player:GetAttribute("LifeState")
	if state ~= nil and state ~= "Alive" then
		return false
	end
	local away = (character:GetPivot().Position - at).Magnitude
	return away <= Config.find.distance + Config.find.slack
end

local function addFinder(at: Vector3)
	local part = PartMaker.make(
		"LostDog",
		Vector3.new(2, 2, 2),
		CFrame.new(at + Vector3.new(0, PROMPT_HEIGHT, 0)),
		Enum.Material.SmoothPlastic,
		Color3.new(1, 1, 1),
		world :: Instance
	)
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Lost dog"
	prompt.ActionText = "Pet"
	prompt.HoldDuration = Config.find.holdSeconds
	prompt.MaxActivationDistance = Config.find.distance
	-- Nobody can keep the dog for themselves by building around it.
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		-- Two players can finish at the same moment.
		if finder ~= part or not canFind(player, at) then
			return
		end
		clearFinder()
		ShopPeople.share("DogFoundBy", player.DisplayName)
		ShopPeople.share("DogFoundAt", Workspace:GetServerTimeNow())
		LostDog.found:fire(player.UserId)
	end)
	finder = part
end

local function bringHome()
	clearFinder()
	lostSpot = nil
	ShopPeople.share("DogLostAt", nil)
	ShopPeople.share("DogFoundAt", nil)
	ShopPeople.share("DogFoundBy", nil)
	ShopPeople.share("DogSpot", nil)
end

-- `lostAt` is when everybody hears about it, in the server's time. False if there is no good place.
local function lose(lostAt: number): boolean
	local at = pickSpot()
	if at == nil then
		return false
	end
	bringHome()
	lostSpot = at
	ShopPeople.share("DogSpot", at)
	-- Last, so a screen that sees it knows where.
	ShopPeople.share("DogLostAt", lostAt)
	addFinder(at)
	return true
end

-- The merchant sets off from the hills. `depth` is how deep the water was at the shop.
function LostDog.merchantReturns(depth: number)
	bringHome()
	if wasLost or depth < Config.floodDepth then
		return
	end
	if LostDogLife.goesMissing(floods, random:NextNumber()) then
		-- Without a good place, the next flood gets another chance.
		wasLost = lose(Workspace:GetServerTimeNow() + CampTrips.ARRIVE_SECONDS)
	end
	floods += 1
end

-- At the siren a dog that nobody found runs to the hills by itself, and comes back with the merchant.
function LostDog.stormComes()
	clearFinder()
end

-- `spots` holds the places of trees, rocks and other things players gather.
function LostDog.start(spots: { Carnation.Spot }, parent: Instance)
	taken, world = spots, parent

	-- In Studio a button loses the dog, and another press goes to it.
	if Debug.enabled and RunService:IsStudio() then
		local remote = Remotes.create("LostDogTest")
		remote.OnServerEvent:Connect(function(player)
			local at = lostSpot
			if finder and at then
				remote:FireClient(player, at)
			elseif lose(Workspace:GetServerTimeNow()) then
				remote:FireClient(player, nil)
			end
		end)
	end
end

return LostDog
