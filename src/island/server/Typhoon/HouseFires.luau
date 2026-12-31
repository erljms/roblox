--!strict
-- Droughts: dry houses that catch fire, fire that grows and then spreads, and the balde of water that stops it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Fire = require(ReplicatedStorage.Shared.Typhoon.Fire)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)

local Building = require(script.Parent.Parent.Building)
local Clock = require(script.Parent.Clock)
local HouseWeather = require(script.Parent.HouseWeather)
local Inventory = require(script.Parent.Parent.Inventory)
local Notices = require(script.Parent.Notices)

type Burning = {
	flame: Fire,
	glow: PointLight,
	startedAt: number,
	nextSpreadAt: number,
}

local HouseFires = {}

local FULL_BUCKET = "BaldeTubig"
local UPDATE_SECONDS = 1
-- For a new fire and one at full strength, however big the piece is, so everyone sees how urgent it is.
local FLAME_SIZE = { 3, 14 }
local FLAME_HEAT = { 6, 16 }
local GLOW_RANGE = { 8, 24 }
-- Flames change in this many steps, because each change is sent to every player.
local LOOK_STEPS = 6

local random = Random.new()
local burning: { [Model]: Burning } = {}
local isDrought = false
-- House id -> true once its team heard that the fire spreads.
local warned: { [number]: boolean } = {}
local rolls = 0
local nextRollAt = 0
local lastAt = 0

local function canBurn(model: Model): boolean
	local material = model:GetAttribute("Material")
	return type(material) == "string" and Fire.canBurn(material, model:GetAttribute("Wet") == true)
end

local function between(limits: { number }, share: number): number
	return limits[1] + (limits[2] - limits[1]) * share
end

local function showStrength(fire: Burning, age: number)
	local share = math.floor(Fire.strength(age) * LOOK_STEPS) / LOOK_STEPS
	fire.flame.Size = between(FLAME_SIZE, share)
	fire.flame.Heat = between(FLAME_HEAT, share)
	fire.glow.Range = between(GLOW_RANGE, share)
end

-- False when it can't burn, or already does.
local function light(model: Model): boolean
	local body = model:FindFirstChildWhichIsA("BasePart")
	if burning[model] or body == nil or not canBurn(model) then
		return false
	end
	local flame = Instance.new("Fire")
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 150, 60)
	glow.Brightness = 2
	local fire: Burning = {
		flame = flame,
		glow = glow,
		startedAt = Clock.now(),
		nextSpreadAt = 0,
	}
	showStrength(fire, 0)
	flame.Parent = body
	glow.Parent = body
	burning[model] = fire
	CollectionService:AddTag(model, Messages.burning)
	return true
end

local function putOut(model: Model)
	local fire = burning[model]
	if fire then
		burning[model] = nil
		CollectionService:RemoveTag(model, Messages.burning)
		fire.flame:Destroy()
		fire.glow:Destroy()
	end
end

local function putAllOut()
	for model in table.clone(burning) do
		putOut(model)
	end
end

-- One roll for each house, however many pieces it has.
local function roll()
	rolls += 1
	local dryPieces: { [number]: { Model } } = {}
	for _, model in Building.getPieces() do
		if burning[model] == nil and canBurn(model) then
			local houseId = model:GetAttribute("HouseId") :: number
			dryPieces[houseId] = dryPieces[houseId] or {}
			table.insert(dryPieces[houseId], model)
		end
	end
	for houseId, pieces in dryPieces do
		if random:NextNumber() < Fire.chance(rolls) then
			light(pieces[random:NextInteger(1, #pieces)])
			-- Every new fire gets its own warning.
			warned[houseId] = nil
			Notices.sendToHouse(houseId, "Your house is on fire! Throw a balde of water on it")
		end
	end
end

-- Only within one house, because houses are safe from other teams.
local function spread(model: Model, house: { Model })
	local near: { [Model]: boolean } = {}
	for _, other in Building.getTouching(model) do
		near[other] = true
	end
	local middle = model:GetBoundingBox().Position
	for _, other in house do
		if
			burning[other] == nil
			and (other:GetBoundingBox().Position - middle).Magnitude <= Config.fire.spreadReach
		then
			near[other] = true
		end
	end
	for other in near do
		if random:NextNumber() < Config.fire.spreadChance then
			light(other)
		end
	end
end

local function burn(seconds: number, now: number)
	if next(burning) == nil then
		return
	end
	local standing: { [Model]: boolean } = {}
	local houses: { [number]: { Model } } = {}
	for _, model in Building.getPieces() do
		standing[model] = true
		local houseId = model:GetAttribute("HouseId") :: number
		houses[houseId] = houses[houseId] or {}
		table.insert(houses[houseId], model)
	end
	for model, fire in table.clone(burning) do
		if not standing[model] or not canBurn(model) then
			putOut(model)
			continue
		end
		local age = now - fire.startedAt
		showStrength(fire, age)
		if Fire.spreads(age) and now >= fire.nextSpreadAt then
			fire.nextSpreadAt = now + Config.fire.spreadSeconds
			local houseId = model:GetAttribute("HouseId") :: number
			spread(model, houses[houseId])
			if not warned[houseId] then
				warned[houseId] = true
				Notices.sendToHouse(houseId, "The fire is strong now, and it spreads!")
			end
		end
		Building.damage(
			model,
			Fire.damage(model:GetAttribute("MaxHealth") :: number, age, seconds),
			"Fire"
		)
	end
end

local function update()
	local now = Clock.now()
	-- Never negative, because a test can turn the clock back.
	local seconds = math.max(now - lastAt, 0)
	lastAt = now
	-- The clock can already be past the end before it tells us, and then a last roll would come too late.
	if not isDrought or Clock.state() ~= "Drought" then
		return
	end
	while now >= nextRollAt do
		nextRollAt += Config.fire.rollSeconds
		roll()
	end
	burn(seconds, now)
end

local function throwWater(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if player == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local point = root.Position + root.CFrame.LookVector * Config.fire.splashDistance
	local wasBurning = 0
	for _, model in HouseWeather.splash(point) do
		if burning[model] then
			wasBurning += 1
			putOut(model)
		end
	end
	if wasBurning > 0 then
		Notices.send(player, "You put the fire out")
	end
end

-- For the test buttons: lights one piece of this house. False when nothing in it can burn.
function HouseFires.test(houseId: number): boolean
	if not isDrought then
		return false
	end
	for _, model in Building.getPieces() do
		if model:GetAttribute("HouseId") == houseId and light(model) then
			warned[houseId] = nil
			return true
		end
	end
	return false
end

function HouseFires.start()
	Inventory.itemUsed:connect(function(used)
		if used.itemId == FULL_BUCKET then
			throwWater(used.userId)
		end
	end)
	Clock.event:connect(function(event)
		if event.kind == "DroughtStarted" then
			isDrought = true
			rolls = 0
			nextRollAt = event.at + Config.fire.rollSeconds
		elseif event.kind == "DroughtEnded" then
			isDrought = false
			putAllOut()
		end
	end)
	task.spawn(function()
		while true do
			update()
			task.wait(UPDATE_SECONDS)
		end
	end)
end

return HouseFires
