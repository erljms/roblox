--!strict
-- Everything that can happen to a player's life: hurt, knocked down, helped up, and out. All
-- changes go through here, so each one happens once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Falls = require(ReplicatedStorage.Shared.Survival.Falls)
local Run = require(ReplicatedStorage.Shared.Survival.Run)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Vitals = require(ReplicatedStorage.Shared.Survival.Vitals)

local Bodies = require(script.Parent.Bodies)
local Inventory = require(script.Parent.Parent.Inventory)
local Match = require(script.Parent.Parent.Match)
local People = require(script.Parent.People)
local Watchers = require(script.Parent.Watchers)

type Person = People.Person

local Lives = {
	died = Signal.new() :: Signal.Signal<number>,
	runOver = Signal.new() :: Signal.Signal<{ userId: number, won: boolean }>,
	-- Once the winners are known nothing may change any more.
	isFrozen = false,
}

local RETRY_SECONDS = 1

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Fires runOver, once per player.
function Lives.finishRun(person: Person, won: boolean)
	if not person.isRunOver then
		person.isRunOver = true
		Lives.runOver:fire({ userId = person.userId, won = won })
	end
end

function Lives.knockDown(person: Person)
	if person.run.state ~= "Alive" or Lives.isFrozen then
		return
	end
	person.vitals.health = 0
	Run.knockDown(person.run, now())
	Match.setCanAct(person.userId, false)
	Bodies.lieDown(person.userId)
	People.show(person)
end

function Lives.helpUp(person: Person, healBonus: number)
	if Lives.isFrozen or not Run.helpUp(person.run) then
		return
	end
	Vitals.helpUp(person.vitals, healBonus)
	Bodies.getUp(person.userId)
	local root = Bodies.root(person.userId)
	if root then
		-- Water may have carried them down while they lay there.
		Falls.reset(person.fall, root.Position.Y)
	end
	Match.setCanAct(person.userId, true)
	People.show(person)
end

-- Everyone has one life, so this ends their run.
function Lives.die(person: Person)
	if Lives.isFrozen or not People.isLiving(person) then
		return
	end
	local userId = person.userId
	Run.die(person.run)
	person.vitals.health = 0
	Match.setCanAct(userId, false)
	Inventory.clearCarried(userId)
	Bodies.vanish(userId)
	People.show(person)
	Watchers.update(person, 0)
	Lives.died:fire(userId)
	Lives.finishRun(person, false)
end

-- Takes health. Bodies that aren't there can't be hurt.
function Lives.hurt(person: Person, amount: number, cause: string)
	if Lives.isFrozen or person.run.state ~= "Alive" or not person.isHere or person.isAppearing then
		return
	end
	-- Also false for a broken number.
	if not (amount > 0) then
		return
	end
	Vitals.damage(person.vitals, amount)
	person.hurtBy = cause
	person.hurtAt = now()
	if person.vitals.health <= 0 then
		Lives.knockDown(person)
	else
		People.show(person)
	end
end

function Lives.heal(person: Person, amount: number)
	if person.run.state == "Alive" then
		Vitals.heal(person.vitals, amount)
		People.show(person)
	end
end

-- Gives a living player a body there. It takes a moment, so a lot can change meanwhile.
function Lives.appear(person: Person, at: CFrame)
	person.place = at
	person.isAppearing = true
	person.bodies += 1
	local mine = person.bodies
	task.spawn(function()
		while person.isHere and People.isLiving(person) and person.bodies == mine do
			if Bodies.make(person.userId, at) then
				break
			end
			task.wait(RETRY_SECONDS)
		end
		if person.bodies ~= mine then
			return
		end
		Falls.reset(person.fall, at.Position.Y)
		person.isAppearing = false
		if not People.isLiving(person) then
			Bodies.vanish(person.userId)
		end
	end)
end

-- "End my run". Nobody can undo it. Pressing it again only tries the trip to the lobby once more.
function Lives.endRun(person: Person)
	if Lives.isFrozen then
		return
	end
	local isFirst = not person.hasEnded
	person.hasEnded = true
	if isFirst then
		Run.die(person.run)
		Match.setCanAct(person.userId, false)
		Bodies.vanish(person.userId)
		People.show(person)
		Watchers.update(person, 0)
		Lives.finishRun(person, false)
	end
	Match.retire(person.userId)
end

return Lives
