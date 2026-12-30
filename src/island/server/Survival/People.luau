--!strict
-- What the server remembers about every player of this match, by user id, so leaving and coming back changes
-- nothing. The screens read it from attributes on the player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Falls = require(ReplicatedStorage.Shared.Survival.Falls)
local MatchEnd = require(ReplicatedStorage.Shared.Survival.MatchEnd)
local Run = require(ReplicatedStorage.Shared.Survival.Run)
local Vitals = require(ReplicatedStorage.Shared.Survival.Vitals)

export type Person = {
	userId: number,
	vitals: Vitals.Vitals,
	run: Run.Run,
	fall: Falls.Fall,
	isHere: boolean,
	-- They pressed "End my run".
	hasEnded: boolean,
	-- runOver has fired for them.
	isRunOver: boolean,
	-- Where they are, or were when they left or died.
	place: CFrame?,
	wasIndoors: boolean,
	-- Counts the bodies they got, so an old attempt to make one can tell that it is outdated.
	bodies: number,
	-- Waiting for a new body. Having none doesn't count as dying then.
	isAppearing: boolean,
	hurtBy: string,
	hurtAt: number,
	-- Who they watch while dead.
	watching: number?,
}

local People = {}

local people: { [number]: Person } = {}

function People.get(userId: number): Person?
	return people[userId]
end

-- `secondsAway` only counts for someone who wasn't here before.
function People.add(userId: number, secondsAway: number): Person
	local person = people[userId]
	if person == nil then
		local new: Person = {
			userId = userId,
			vitals = Vitals.new(),
			run = Run.new(secondsAway),
			fall = Falls.new(0),
			isHere = false,
			hasEnded = false,
			isRunOver = false,
			place = nil,
			wasIndoors = false,
			bodies = 0,
			isAppearing = false,
			hurtBy = "",
			hurtAt = 0,
			watching = nil,
		}
		people[userId] = new
		return new
	end
	return person
end

function People.all(): { [number]: Person }
	return people
end

-- Alive, also while knocked down.
function People.isLiving(person: Person): boolean
	return person.run.state == "Alive" or person.run.state == "Down"
end

-- What the rules about winning need to know.
function People.summary(): { MatchEnd.Person }
	local list: { MatchEnd.Person } = {}
	for _, person in people do
		table.insert(list, {
			userId = person.userId,
			state = person.run.state,
			isHere = person.isHere,
			hasEnded = person.hasEnded,
		})
	end
	return list
end

-- Tells the player's screens. Setting an attribute to the value it has sends nothing.
function People.show(person: Person)
	local player = Players:GetPlayerByUserId(person.userId)
	if player == nil then
		return
	end
	local vitals, run = person.vitals, person.run
	-- Rounded up, so nobody stands there with 0 health.
	player:SetAttribute("Health", math.ceil(vitals.health))
	player:SetAttribute("Hunger", math.ceil(vitals.hunger))
	player:SetAttribute("Warmth", math.ceil(vitals.warmth))
	player:SetAttribute("Air", math.ceil(vitals.air))
	player:SetAttribute("LifeState", run.state)
	player:SetAttribute("StateEnds", run.endsAt or 0)
	player:SetAttribute("HurtBy", person.hurtBy)
	player:SetAttribute("Watching", person.watching or 0)
end

return People
