--!strict
-- Health, hunger, cold, and who is still in the match. This file has the functions other systems use and
-- the loops that let time pass. The work is in the modules inside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Falls = require(ReplicatedStorage.Shared.Survival.Falls)
local Run = require(ReplicatedStorage.Shared.Survival.Run)
local Vitals = require(ReplicatedStorage.Shared.Survival.Vitals)

local Around = require(script.Around)
local Bodies = require(script.Bodies)
local Building = require(script.Parent.Building)
local Classes = require(script.Parent.Classes)
local Ending = require(script.Ending)
local Hazards = require(script.Hazards)
local Helping = require(script.Helping)
local Inventory = require(script.Parent.Inventory)
local Lives = require(script.Lives)
local Match = require(script.Parent.Match)
local Money = require(ReplicatedStorage.Shared.Config.Money)
local People = require(script.People)
local Requests = require(script.Requests)
local Watchers = require(script.Watchers)

-- How long last-week typhoons have lasted so far. Someone who only comes now missed all of that.
local lastWeekSeconds = 0

-- The reason for losing health stays on screen this long.
local HURT_SECONDS = 2

local function liveOn(person: People.Person, root: BasePart, round: Around.Round, seconds: number)
	local around = Around.look(root.Position, round)
	person.wasIndoors = around.isIndoors
	local userId, now = person.userId, Workspace:GetServerTimeNow()
	local cause = Vitals.step(person.vitals, around, {
		waterWarmth = Classes.getBonus(userId, "WaterWarmth"),
		rainWarmth = if Inventory.count(userId, Money.kapote.item) > 0
			then Money.kapote.rainWarmth
			else 1,
		windResist = Classes.getBonus(userId, "WindResist"),
		breath = Classes.getBonus(userId, "Breath"),
	}, seconds)
	if cause then
		person.hurtBy = cause
		person.hurtAt = now
	elseif now - person.hurtAt > HURT_SECONDS then
		person.hurtBy = ""
	end
	if person.vitals.health <= 0 then
		Lives.knockDown(person)
	else
		People.show(person)
	end
end

local function update(person: People.Person, round: Around.Round, seconds: number)
	if not person.isHere then
		if Run.away(person.run, seconds, Around.calendar()) then
			Lives.die(person)
		end
		return
	end
	if Run.isTimeUp(person.run, Workspace:GetServerTimeNow()) then
		Lives.die(person)
	end
	if not People.isLiving(person) then
		Watchers.update(person, 0)
		return
	elseif person.isAppearing then
		return
	end

	local root = Bodies.root(person.userId)
	if root == nil then
		-- The body died by itself, such as by falling out of the world.
		Lives.die(person)
		return
	end
	person.place = root.CFrame
	if person.run.state == "Alive" then
		liveOn(person, root, round, seconds)
	end
end

local function updateAll(seconds: number)
	local round = Around.round()
	if Run.countsAway(Around.calendar()) then
		lastWeekSeconds += seconds
	end
	for _, person in People.all() do
		if Lives.isFrozen then
			return
		end
		update(person, round, seconds)
	end
	Ending.update(seconds)
end

local function updateFalls(seconds: number)
	for userId, person in People.all() do
		if not person.isHere or person.isAppearing or person.run.state ~= "Alive" then
			continue
		end
		local root = Bodies.root(userId)
		if root then
			local y = root.Position.Y
			local taken = Falls.step(person.fall, y, seconds, Around.isWading(root.Position))
			if taken > 0 then
				Lives.hurt(person, taken, "Fall")
			end
		end
	end
end

local function onJoined(player: Player)
	local person = People.add(player.UserId, lastWeekSeconds)
	person.isHere = true
	-- Or friends could skip the match, come in at the end, and win.
	if Run.isGone(person.run) then
		Lives.die(person)
	end
	People.show(person)
	if not People.isLiving(person) then
		Watchers.update(person, 0)
		return
	end
	local place = person.place
	-- Someone may have built a house there meanwhile, and its door could be locked.
	if place and not person.wasIndoors and Building.isIndoors(place.Position) then
		place = nil
	end
	Lives.appear(person, place or Match.getBeach(player.UserId))
end

local function onAway(userId: number)
	local person = People.get(userId)
	if person == nil then
		return
	end
	-- Or leaving would be a way to escape being knocked down.
	if person.run.state == "Down" then
		Lives.die(person)
	end
	person.isHere = false
	person.isAppearing = false
	Watchers.stop(person)
end

local function every(interval: number, action: (seconds: number) -> ())
	task.spawn(function()
		while not Lives.isFrozen do
			action(task.wait(interval))
		end
	end)
end

local Survival: Contracts.Survival = {
	start = function()
		Around.start()
		Helping.start()
		Hazards.start()
		Ending.start()
		Requests.start()
		Match.playerJoined:connect(onJoined)
		Match.playerAway:connect(onAway)
		every(Config.updateSeconds, updateAll)
		every(Config.fallSeconds, updateFalls)
	end,

	damage = function(userId, amount, cause)
		local person = People.get(userId)
		if person then
			Lives.hurt(person, amount, cause)
		end
	end,

	heal = function(userId, amount)
		local person = People.get(userId)
		if person then
			Lives.heal(person, amount)
		end
	end,

	isAlive = function(userId)
		local person = People.get(userId)
		return person ~= nil and People.isLiving(person)
	end,

	isOut = function(userId)
		local person = People.get(userId)
		return person ~= nil and person.run.state == "Out"
	end,

	died = Lives.died,
	runOver = Lives.runOver,
	helpedUp = Helping.helpedUp,
}

return Survival
