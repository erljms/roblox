--!strict
-- Everything that can happen to a player's life: hurt, knocked down, helped up, dead, back again and out. All
-- changes go through here, so each one happens once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Falls = require(ReplicatedStorage.Shared.Survival.Falls)
local Run = require(ReplicatedStorage.Shared.Survival.Run)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Vitals = require(ReplicatedStorage.Shared.Survival.Vitals)

local Around = require(script.Parent.Around)
local Bodies = require(script.Parent.Bodies)
local Building = require(script.Parent.Parent.Building)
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

function Lives.die(person: Person)
	if Lives.isFrozen or not People.isLiving(person) then
		return
	end
	local userId = person.userId
	Run.die(person.run, now(), Around.calendar())
	person.vitals.health = 0
	Match.setCanAct(userId, false)
	Inventory.clearCarried(userId)
	Bodies.vanish(userId)
	People.show(person)
	Watchers.update(person, 0)
	Lives.died:fire(userId)
	if person.run.state == "Out" then
		Lives.finishRun(person, false)
	end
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

-- Brings a dead player back at home or on the beach. Does nothing while both are under water.
function Lives.comeBack(person: Person)
	local home = Building.getHome(person.userId)
	local beach = Match.getBeach(person.userId)
	local isHomeWet = home ~= nil and Around.isWading(home.Position)
	local where = Run.canReturn(home ~= nil, isHomeWet, Around.isWading(beach.Position))
	if where == nil or Lives.isFrozen or person.run.state ~= "Dead" then
		return
	end
	Run.comeBack(person.run)
	Vitals.comeBack(person.vitals)
	person.hurtBy = ""
	Watchers.stop(person)
	Match.setCanAct(person.userId, true)
	People.show(person)
	Lives.appear(person, if where == "Home" and home then home else beach)
end

-- "End my run". Nobody can undo it. Pressing it again only tries the trip to the lobby once more.
function Lives.endRun(person: Person)
	if Lives.isFrozen then
		return
	end
	local isFirst = not person.hasEnded
	person.hasEnded = true
	if isFirst then
		person.run.state = "Out"
		person.run.lives = 0
		person.run.endsAt = nil
		Match.setCanAct(person.userId, false)
		Bodies.vanish(person.userId)
		People.show(person)
		Watchers.update(person, 0)
		Lives.finishRun(person, false)
	end
	Match.retire(person.userId)
end

return Lives
