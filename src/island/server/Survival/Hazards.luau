--!strict
-- Falling pieces of houses, and landslides.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Collapse = require(ReplicatedStorage.Shared.Survival.Collapse)
local Config = require(ReplicatedStorage.Shared.Config.Survival)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)

local Around = require(script.Parent.Around)
local Bodies = require(script.Parent.Bodies)
local Building = require(script.Parent.Parent.Building)
local Lives = require(script.Parent.Lives)
local Match = require(script.Parent.Parent.Match)
local People = require(script.Parent.People)
local Typhoon = require(script.Parent.Parent.Typhoon)

local Hazards = {}

local rule = Config.collapse
-- A whole house can come down at once.
local limit = RateLimit.new(math.floor(rule.most / rule.damage), rule.mostSeconds)

local function measure(model: Model): Collapse.Piece
	local frame, size = model:GetBoundingBox()
	local right, up, look = frame.RightVector, frame.UpVector, frame.LookVector
	return {
		x = frame.X,
		y = frame.Y,
		z = frame.Z,
		halfX = (math.abs(right.X) * size.X + math.abs(up.X) * size.Y + math.abs(look.X) * size.Z)
			/ 2,
		halfZ = (math.abs(right.Z) * size.X + math.abs(up.Z) * size.Y + math.abs(look.Z) * size.Z)
			/ 2,
	}
end

local function onPieceFell(model: Model)
	local piece = measure(model)
	local houseId = model:GetAttribute("HouseId")
	local isTyphoon = Around.calendar().isTyphoon
	for userId, person in People.all() do
		local root = if person.isHere then Bodies.root(userId) else nil
		if root == nil or person.run.state ~= "Alive" then
			continue
		end
		local at = root.Position
		if not Collapse.isUnder(piece, at.X, at.Y, at.Z) then
			continue
		end
		-- On a calm day a team could otherwise drop its own roof on a visitor.
		local isOwn = type(houseId) == "number"
			and table.find(Match.getTeam(userId), houseId) ~= nil
		if (isTyphoon or isOwn) and limit:allow(userId, Workspace:GetServerTimeNow()) then
			Lives.hurt(person, rule.damage, "Collapse")
		end
	end
end

function Hazards.start()
	Building.pieceFell:connect(onPieceFell)
	Typhoon.landslideHit:connect(function(userId)
		local person = People.get(userId)
		if person then
			Lives.hurt(person, Config.landslideDamage, "Landslide")
		end
	end)
end

return Hazards
