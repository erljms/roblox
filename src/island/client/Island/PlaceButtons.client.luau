--!strict
-- Studio-only: buttons that move you to each place on the island, to check them without the long walk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local LostDogWay = require(Shared:WaitForChild("Island"):WaitForChild("LostDogWay"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SeaFloor = require(Shared:WaitForChild("Island"):WaitForChild("SeaFloor"))
local Shipwreck = require(Shared:WaitForChild("Island"):WaitForChild("Shipwreck"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))

local HEIGHT_ABOVE_GROUND = 6
local CARNATION_DISTANCE = 7
local DOG_DISTANCE = 30

if not (Debug.enabled and RunService:IsStudio() and Config.debug.showPlaceButtons) then
	return
end

type Stop = { name: string, x: number, z: number, lookX: number, lookZ: number }

local pool, door = Config.river.path[1], Config.cave.yard.path[1]
local room = Config.cave.points[4]
local wreck = Shipwreck.place()
-- Close to the shipwreck, so the same walk passes both.
local reefX, reefZ = SeaFloor.findReef(wreck.x, wreck.z)
local shoreX, shoreZ = reefX * 0.985, reefZ * 0.985

-- Each stop stands a little away from the place and looks at it.
local STOPS: { Stop } = {
	{ name = "Iron cave", x = door.x - 25, z = door.z, lookX = room.x, lookZ = room.z },
	{ name = "Waterfall", x = pool.x + 26, z = pool.z + 80, lookX = pool.x, lookZ = pool.z },
	{
		name = "Waterfall top",
		x = Config.stream.path[2].x + 25,
		z = Config.stream.path[2].z,
		lookX = pool.x,
		lookZ = pool.z,
	},
	{
		-- On the peak. Outside the fence, and far enough away to see the watchman.
		name = "Siren tower",
		x = Config.mountain.x + 25,
		z = Config.mountain.z + 60,
		lookX = Config.mountain.x,
		lookZ = Config.mountain.z,
	},
	{
		name = "Terraces",
		x = Config.terraces.x,
		z = Config.terraces.z + 150,
		lookX = Config.terraces.x,
		lookZ = Config.terraces.z,
	},
	{
		name = "Pine forest",
		x = Config.pineForest.x + 60,
		z = Config.pineForest.z,
		lookX = Config.pineForest.x,
		lookZ = Config.pineForest.z,
	},
	{
		name = "Shipwreck",
		-- Up the beach and to the side of the bow.
		x = wreck.x + wreck.bowX * 45 - wreck.bowZ * 60,
		z = wreck.z + wreck.bowZ * 45 + wreck.bowX * 60,
		lookX = wreck.x,
		lookZ = wreck.z,
	},
	{ name = "Coral reef", x = shoreX, z = shoreZ, lookX = reefX, lookZ = reefZ },
	{
		name = "Shop spot",
		-- In front of the camp, on the side of the river.
		x = Config.shop.x + 45,
		z = Config.shop.z + 8,
		lookX = Config.shop.x,
		lookZ = Config.shop.z,
	},
}

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "PlaceButtons"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local list = Instance.new("Frame")
list.AnchorPoint = Vector2.new(0, 0.5)
list.Position = UDim2.new(0, 8, 0.5, 0)
list.Size = UDim2.fromOffset(130, (#STOPS + 4) * 34)
list.BackgroundTransparency = 1
list.Parent = gui

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = list

local function addButton(name: string, press: () -> ())
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 30)
	button.BackgroundColor3 = Color3.new(0, 0, 0)
	button.BackgroundTransparency = 0.4
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 16
	button.Font = Enum.Font.GothamMedium
	button.Text = name
	button.Parent = list
	button.Activated:Connect(function()
		press()
	end)
end

local function goTo(x: number, z: number, lookX: number, lookZ: number)
	local character = player.Character
	if character then
		local y = Shape.heightAt(x, z) + HEIGHT_ABOVE_GROUND
		local target = Vector3.new(x, y, z)
		-- Load the far side first, or the player falls through ground that isn't there yet.
		pcall(function()
			player:RequestStreamAroundAsync(target, 5)
		end)
		character:PivotTo(CFrame.lookAt(target, Vector3.new(lookX, y, lookZ)))
	end
end

for _, stop in STOPS do
	addButton(stop.name, function()
		goTo(stop.x, stop.z, stop.lookX, stop.lookZ)
	end)
end

-- Only the server knows where the carnation is. It grows one first if this match has none.
local carnation = Remotes.get("CarnationTest")
carnation.OnClientEvent:Connect(function(position: Vector3)
	goTo(position.X + CARNATION_DISTANCE, position.Z, position.X, position.Z)
end)
addButton("Carnation", function()
	carnation:FireServer()
end)

-- The first press loses the merchant's small dog and goes to its first paw prints. The next one goes to the dog.
local lostDog = Remotes.get("LostDogTest")
lostDog.OnClientEvent:Connect(function(position: Vector3?)
	if position then
		goTo(position.X + DOG_DISTANCE, position.Z, position.X, position.Z)
		return
	end
	local x, z = LostDogWay.toIsland(LostDogWay.START)
	goTo(x, z, x, z - 10)
end)
addButton("Lost dog", function()
	lostDog:FireServer()
end)

-- Goes to the shop's next look: open, merchant leaving, closed, flooded, after the flood.
local shopLook = Remotes.get("ShopLookTest")
addButton("Shop weather", function()
	shopLook:FireServer()
end)

-- Gives the merchant the face of the next day.
local shopDay = Remotes.get("ShopDayTest")
addButton("Next day", function()
	shopDay:FireServer()
end)
