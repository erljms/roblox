--!strict
-- The see-through piece that shows where the next one goes: green fits, yellow fits but a landslide could
-- take it, red doesn't fit. The server checks everything again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Building"))
local Building = Shared:WaitForChild("Building")
local Aiming = require(Building:WaitForChild("Aiming"))
local Grid = require(Building:WaitForChild("Grid"))
local PieceModels = require(Building:WaitForChild("PieceModels"))
local Site = require(Building:WaitForChild("Site"))

local Aim = require(script.Parent:WaitForChild("Aim"))
local OwnHouse = require(script.Parent:WaitForChild("OwnHouse"))

export type Choice = { kind: Grid.Kind, turn: number, houseTurn: number, lift: number }
export type Result = {
	-- What to send to the server. Nil when nothing can go here.
	action: string?,
	value: any,
	problem: string?,
	isRisky: boolean,
}

local Preview = {}

local GREEN = Color3.fromRGB(90, 220, 120)
local YELLOW = Color3.fromRGB(250, 210, 60)
local RED = Color3.fromRGB(235, 80, 70)
local KEEP_SECONDS = 0.4

local ghost: Model?
-- What the ghost looks like now, to rebuild it only when that changes.
local shown = ""
-- The last answer. Checking the support of a big house takes a while on a phone, so the answer is kept for a
-- moment while the aim stays on the same slot.
local lastAnswer: Site.Answer?
local lastState: Site.HouseState?
local lastSlot = ""
local lastTime = 0

function Preview.hide()
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
	shown = ""
end

local function show(place: Grid.HousePlace, slot: Grid.Slot, length: number?, color: Color3)
	local look =
		`{place.x}|{place.y}|{place.z}|{place.turn}|{Grid.key(slot)}|{slot.kind}|{slot.turn}|{length}`
	if look ~= shown or ghost == nil then
		Preview.hide()
		shown = look
		local model = PieceModels.build(place, slot, Config.pieces[slot.kind].material, length)
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				part.Transparency = 0.45
				part.Material = Enum.Material.SmoothPlastic
			end
		end
		model.Name = "BuildPreview"
		model.Parent = Workspace
		ghost = model
	end
	if ghost then
		for _, part in ghost:GetChildren() do
			if part:IsA("BasePart") then
				part.Color = color
			end
		end
	end
end

local function isFar(place: Grid.HousePlace, slot: Grid.Slot): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return true
	end
	local at = Grid.toWorld(place, slot)
	return (root.Position - Vector3.new(at.x, at.y, at.z)).Magnitude > Config.reach
end

local function check(state: Site.HouseState, slot: Grid.Slot, own: Instance?): Site.Answer
	local slotName = `{slot.kind}|{Grid.key(slot)}|{slot.turn}`
	local isSame = lastState == state and lastSlot == slotName
	if lastAnswer and isSame and os.clock() - lastTime < KEEP_SECONDS then
		return lastAnswer
	end
	local answer = Site.check(state, slot, own)
	lastAnswer, lastState, lastSlot, lastTime = answer, state, slotName, os.clock()
	return answer
end

local function finish(
	state: Site.HouseState,
	slot: Grid.Slot,
	own: Instance?,
	action: string,
	value: any
): Result
	local answer = check(state, slot, own)
	local problem = if isFar(state.place, slot) then "Too far away" else answer.problem
	local isRisky = Site.isRisky(state.place, slot)
	-- A post that can't reach the ground still needs some length to be seen.
	local length = answer.length
	if length then
		length = math.clamp(length, Config.shortestPost, Config.longestPost)
	end
	show(state.place, slot, length, if problem then RED elseif isRisky then YELLOW else GREEN)
	return {
		action = if problem then nil else action,
		value = value,
		problem = problem,
		isRisky = isRisky,
	}
end

function Preview.update(choice: Choice): Result
	local aim = Aim.point(ghost)
	local house = OwnHouse.get()
	if house then
		local slot = Aiming.pick(house, choice.kind, aim.X, aim.Y, aim.Z, choice.turn)
		local at = Grid.toWorld(house.place, slot)
		local ground = Site.groundAt(at.x, house.place.y, at.z)
		if ground then
			slot = Aiming.postWithRoom(house, slot, house.place.y - Config.floorThickness - ground)
		end
		return finish(house, slot, house.folder, "Place", slot)
	end

	if choice.kind ~= "Floor" and choice.kind ~= "Post" then
		Preview.hide()
		return {
			action = nil,
			value = nil,
			problem = "Start with a floor on the ground, or a post",
			isRisky = false,
		}
	end
	local lift = if choice.kind == "Floor" then 0 else math.max(choice.lift, Config.lifts[2])
	local place, slot = Site.firstPlace(choice.kind, aim.X, aim.Y, aim.Z, lift, choice.houseTurn)
	if place == nil or slot == nil then
		Preview.hide()
		return { action = nil, value = nil, problem = "You can't build here", isRisky = false }
	end
	return finish(
		{ place = place, slots = {}, claimed = {}, onGround = {} },
		slot,
		nil,
		"Start",
		{ kind = choice.kind, x = aim.X, z = aim.Z, lift = lift, turn = choice.houseTurn }
	)
end

return Preview
