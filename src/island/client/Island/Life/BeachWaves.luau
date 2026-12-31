--!strict
-- Low white waves that roll onto the beach near the camera in calm weather. While the sea is pulled back before a
-- typhoon, and in a flood, the weather makes its own.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).waves
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local LifeEvents = require(script.Parent:WaitForChild("LifeEvents"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Piece = { part: Part, share: number, shown: number }
-- A part of the shore. They stay in their place when the camera moves.
type Slot = { shore: Vector3, out: Vector3, hasWaves: boolean }

local BeachWaves = {}

local COLOR = Color3.fromRGB(246, 251, 252)
local HEIGHT, DEPTH = 0.5, 2.6
local SLOT_ANGLE = Config.gap / Island.coast.radius
-- In steps, so the foam isn't changed again when nobody could see it.
local STEPS = 12
-- How much later each part of the shore gets its wave, as a share of its time. Not the same all along, or the wave
-- would be one straight line.
local LATER = 0.035
local UNEVEN = 0.07

local pieces: { Piece } = {}
local slots: { [number]: Slot } = {}
local isShown = false
-- The part of the shore nearest to the camera.
local middle = 0

function BeachWaves.start()
	for _ = 1, Stage.amount(Config.amount, Config.phoneAmount) do
		local part = Stage.part(Vector3.new(Config.width, HEIGHT, DEPTH), COLOR)
		-- Round, so it has no corners.
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		table.insert(pieces, { part = part, share = 0, shown = -1 })
	end
end

local function slotAt(index: number): Slot
	local slot = slots[index]
	if slot == nil then
		local x, z = LifeRules.shoreAt(index * SLOT_ANGLE, 0)
		local shore = Vector3.new(x, Island.seaLevel, z)
		slot = { shore = shore, out = shore.Unit, hasWaves = LifeRules.hasWaves(x, z) }
		slots[index] = slot
	end
	return slot
end

local function hide()
	for _, piece in pieces do
		Stage.hide(piece.part)
	end
	isShown = false
end

function BeachWaves.update(now: number)
	if not isShown then
		return
	end
	local amount = Stage.amount(#pieces, math.min(Config.phoneAmount, #pieces))
	for index, piece in pieces do
		local number = middle + index - math.ceil(amount / 2)
		local slot = slotAt(number)
		if index > amount or not slot.hasWaves then
			Stage.hide(piece.part)
			continue
		end
		local late = number * LATER + math.sin(number * 1.7) * UNEVEN
		local share = (now / Config.seconds + late) % 1
		local inland, transparency = LifeRules.wave(share)
		local step = math.round(transparency * STEPS)
		if step ~= piece.shown then
			piece.shown = step
			piece.part.Transparency = step / STEPS
		end
		local spot = slot.shore - slot.out * inland
		-- Up the sand, once it is on land.
		local ground = if inland > 0 then Shape.heightAt(spot.X, spot.Z) else Island.seaLevel
		Stage.move(
			piece.part,
			CFrame.lookAlong(
				Vector3.new(spot.X, math.max(ground, Island.seaLevel) + 0.1, spot.Z),
				slot.out
			)
		)
		if number == middle and LifeRules.landed(piece.share, share) then
			LifeEvents.waveLanded:fire(slot.shore)
		end
		piece.share = share
	end
end

-- About once a second.
function BeachWaves.look(camera: Vector3)
	local isNear = math.abs(Shape.distanceInland(camera.X, camera.Z)) < Config.distance
	if isNear and Stage.isCalm() then
		middle = math.round(math.atan2(camera.Z, camera.X) / SLOT_ANGLE)
		isShown = true
	elseif isShown then
		hide()
		table.clear(slots)
	end
end

return BeachWaves
