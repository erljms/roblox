--!strict
-- Droughts: dry houses that catch fire, fire that spreads, and the balde of water that stops it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Fire = require(ReplicatedStorage.Shared.Typhoon.Fire)

local Building = require(script.Parent.Parent.Building)
local Clock = require(script.Parent.Clock)
local HouseWeather = require(script.Parent.HouseWeather)
local Inventory = require(script.Parent.Parent.Inventory)
local Notices = require(script.Parent.Notices)

type Burning = { effects: { Instance }, nextSpreadAt: number }

local HouseFires = {}

local FULL_BUCKET = "BaldeTubig"
local UPDATE_SECONDS = 1
-- Longest side of a flame, however big the piece is.
local FLAME_SIZE = 9
local FLAME_HEAT = 12

local random = Random.new()
local burning: { [Model]: Burning } = {}
local isDrought = false
local rolls = 0
local nextRollAt = 0
local lastAt = 0

local function canBurn(model: Model): boolean
	local material = model:GetAttribute("Material")
	return type(material) == "string" and Fire.canBurn(material, model:GetAttribute("Wet") == true)
end

local function light(model: Model)
	local body = model:FindFirstChildWhichIsA("BasePart")
	if burning[model] or body == nil or not canBurn(model) then
		return
	end
	local flame = Instance.new("Fire")
	flame.Size = FLAME_SIZE
	flame.Heat = FLAME_HEAT
	flame.Parent = body
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 150, 60)
	glow.Range = 16
	glow.Brightness = 2
	glow.Parent = body
	burning[model] = {
		effects = { flame, glow },
		nextSpreadAt = Clock.now() + Config.fire.spreadSeconds,
	}
end

local function putOut(model: Model)
	local fire = burning[model]
	if fire then
		burning[model] = nil
		for _, effect in fire.effects do
			effect:Destroy()
		end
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
			Notices.sendToHouse(houseId, "Your house is on fire! Throw a balde of water on it")
		end
	end
end

local function spread(model: Model)
	for _, other in Building.getTouching(model) do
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
	for _, model in Building.getPieces() do
		standing[model] = true
	end
	for model, fire in table.clone(burning) do
		if not standing[model] or not canBurn(model) then
			putOut(model)
			continue
		end
		if now >= fire.nextSpreadAt then
			fire.nextSpreadAt = now + Config.fire.spreadSeconds
			spread(model)
		end
		Building.damage(
			model,
			Fire.damage(model:GetAttribute("MaxHealth") :: number, seconds),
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
		if
			model:GetAttribute("HouseId") == houseId
			and burning[model] == nil
			and canBurn(model)
		then
			light(model)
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
