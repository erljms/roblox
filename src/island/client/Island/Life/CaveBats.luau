--!strict
-- Bats that hang from the ceiling of the iron cave's rooms, and fly around when the player walks in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).bats
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local LifeEvents = require(script.Parent:WaitForChild("LifeEvents"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Bat = { body: BasePart, left: BasePart, right: BasePart, roost: Vector3, offset: number }
type Room = {
	bats: { Bat },
	-- Where they fly around, and where players walk.
	middle: Vector3,
	floor: Vector3,
	flewAt: number,
	isShown: boolean,
}

local CaveBats = {}

local WING = Color3.fromRGB(74, 58, 62)
local WING_SIZE = Vector3.new(1.25, 0.05, 0.75)
-- Below the highest point of the ceiling, which is a dome.
local HANG = 0.9
local ROOST_CIRCLE = 3.2
-- How long they take to leave the ceiling, and to get back to it.
local BLEND_SECONDS = 1.2
-- Turns a wing so it lies flat against the side of the body.
local FOLDED = CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)

local rooms: { Room } = {}

function CaveBats.start()
	for _, place in LifeRules.rooms() do
		local bats: { Bat } = {}
		local amount = Stage.amount(Config.eachRoom, Config.phoneEachRoom)
		for index = 1, amount do
			local body = Stage.copy("Bat", Stage.random:NextNumber(0.85, 1.1))
			if body then
				local angle = index / amount * 2 * math.pi
				table.insert(bats, {
					body = body,
					left = Stage.part(WING_SIZE, WING),
					right = Stage.part(WING_SIZE, WING),
					roost = Vector3.new(
						place.x + math.cos(angle) * ROOST_CIRCLE,
						place.ceiling - HANG,
						place.z + math.sin(angle) * ROOST_CIRCLE
					),
					offset = index * 1.6,
				})
			end
		end
		table.insert(rooms, {
			bats = bats,
			middle = Vector3.new(place.x, place.floor + Config.height, place.z),
			floor = Vector3.new(place.x, place.floor, place.z),
			flewAt = -math.huge,
			isShown = false,
		})
	end
end

local function flyingPlace(bat: Bat, middle: Vector3, now: number): CFrame
	local angle = (now * Config.speed / Config.circle) + bat.offset
	local reach = Config.circle * (0.72 + 0.28 * math.sin(now * 0.9 + bat.offset * 3))
	local position = middle
		+ Vector3.new(
			math.cos(angle) * reach,
			math.sin(now * 2.3 + bat.offset * 2) * 2.5,
			math.sin(angle) * reach
		)
	return CFrame.lookAlong(position, Vector3.new(-math.sin(angle), 0, math.cos(angle)))
		* CFrame.Angles(0, 0, -0.3)
end

function CaveBats.update(now: number)
	for _, room in rooms do
		if not room.isShown then
			continue
		end
		local time = now - room.flewAt
		if
			time > Config.flySeconds + Config.restSeconds
			and Stage.isNear(room.floor, Config.scaredAt)
		then
			room.flewAt = now
			time = 0
			LifeEvents.batsFled:fire(room.middle)
		end
		-- 0 at the ceiling and 1 in the air.
		local out = math.clamp(math.min(time, Config.flySeconds - time) / BLEND_SECONDS, 0, 1)
		for _, bat in room.bats do
			if out <= 0 then
				-- Upside down, with its wings folded around it.
				local place = CFrame.new(bat.roost)
					* CFrame.Angles(0, bat.offset, 0)
					* CFrame.Angles(-math.pi / 2, 0, math.sin(now * 0.7 + bat.offset) * 0.05)
				Stage.move(bat.body, place)
				Stage.move(bat.left, place * CFrame.new(-0.3, 0, 0.05) * FOLDED)
				Stage.move(bat.right, place * CFrame.new(0.3, 0, 0.05) * FOLDED)
			else
				local flying = flyingPlace(bat, room.middle, now)
				local place = flying.Rotation + bat.roost:Lerp(flying.Position, out)
				Stage.move(bat.body, place)
				local flap = math.sin(now * 26 + bat.offset) * 0.85
				Stage.moveWings(bat.left, bat.right, place, flap)
			end
		end
	end
end

-- About once a second.
function CaveBats.look(camera: Vector3)
	-- A typhoon floods the cave.
	local isCalm = Stage.isCalm()
	for _, room in rooms do
		local isShown = isCalm and (room.middle - camera).Magnitude < Config.distance
		if room.isShown and not isShown then
			for _, bat in room.bats do
				Stage.hide(bat.body)
				Stage.hide(bat.left)
				Stage.hide(bat.right)
			end
		end
		room.isShown = isShown
	end
end

return CaveBats
