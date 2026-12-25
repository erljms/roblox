--!strict
-- What this player's client knows about their own house, read from the attributes the server puts on it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Building = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Building")
local Grid = require(Building:WaitForChild("Grid"))
local Site = require(Building:WaitForChild("Site"))
local Support = require(Building:WaitForChild("Support"))

export type OwnHouse = Site.HouseState & { folder: Instance }

local OwnHouse = {}

local cached: OwnHouse?
local connections: { RBXScriptConnection } = {}

local function forget()
	cached = nil
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

function OwnHouse.id(): number?
	return Players.LocalPlayer:GetAttribute("HouseId") :: number?
end

function OwnHouse.owns(model: Instance): boolean
	local id = OwnHouse.id()
	return id ~= nil and model:GetAttribute("HouseId") == id
end

function OwnHouse.slotOf(model: Instance): Grid.Slot?
	return Grid.fromClient({
		kind = model:GetAttribute("Kind"),
		x = model:GetAttribute("SquareX"),
		z = model:GetAttribute("SquareZ"),
		storey = model:GetAttribute("Storey"),
		side = model:GetAttribute("Side"),
		turn = model:GetAttribute("QuarterTurn"),
	})
end

-- Nil while the team has no house. The same table comes back until a piece is added or removed.
function OwnHouse.get(): OwnHouse?
	if cached and cached.folder.Parent then
		return cached
	end
	forget()

	local id = OwnHouse.id()
	local houses = Workspace:FindFirstChild(Site.HOUSES)
	local folder = if id and houses then houses:FindFirstChild(tostring(id)) else nil
	if folder == nil then
		return nil
	end

	local house: OwnHouse = {
		folder = folder,
		place = {
			x = folder:GetAttribute("X") :: number,
			y = folder:GetAttribute("Y") :: number,
			z = folder:GetAttribute("Z") :: number,
			turn = folder:GetAttribute("Turn") :: number,
		},
		slots = {},
		claimed = {},
		onGround = {},
	}
	for _, model in folder:GetChildren() do
		local slot = OwnHouse.slotOf(model)
		if slot then
			local key = Grid.key(slot)
			house.slots[key] = slot
			for _, claim in Grid.claims(slot) do
				house.claimed[claim] = true
			end
			if model:GetAttribute("OnGround") then
				house.onGround[key] = true
			end
		end
	end
	table.insert(connections, folder.ChildAdded:Connect(forget))
	table.insert(connections, folder.ChildRemoved:Connect(forget))
	cached = house
	return house
end

-- How many other pieces would fall if this one was taken down.
function OwnHouse.countFalling(model: Instance): number
	local house = OwnHouse.get()
	local slot = OwnHouse.slotOf(model)
	-- A baul on the ground isn't part of the house anymore.
	if house == nil or slot == nil or model.Parent ~= house.folder then
		return 0
	end
	local slots = table.clone(house.slots)
	slots[Grid.key(slot)] = nil
	local standing = Support.standing(slots, house.onGround)
	local falling = 0
	for key in slots do
		if not standing[key] then
			falling += 1
		end
	end
	return falling
end

return OwnHouse
