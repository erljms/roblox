--!strict
-- What rain, wind and flood do to houses. All pieces get their turn in small batches, so a full island of
-- 6,000 pieces never stops the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Flood = require(ReplicatedStorage.Shared.Typhoon.Flood)
local Wind = require(ReplicatedStorage.Shared.Typhoon.Wind)

local Building = require(script.Parent.Parent.Building)
local Clock = require(script.Parent.Clock)
local Cover = require(script.Parent.Cover)
local Island = require(script.Parent.Parent.Island)

type Record = {
	position: Vector3,
	area: string,
	luck: number,
	-- Match seconds. Nil when the piece is dry.
	wetUntil: number?,
	-- When it last had its turn.
	lastAt: number,
}

local HouseWeather = {}

local random = Random.new()
local records: { [Model]: Record } = {}
-- The pieces of this round, and how far it is.
local round: { Model } = {}
local index = 0
local batch = 1

local function recordOf(model: Model): Record
	local known = records[model]
	if known then
		return known
	end
	local position = model:GetBoundingBox().Position
	local record: Record = {
		position = position,
		area = Island.getArea(position) :: string,
		luck = Wind.luck(random:NextNumber()),
		wetUntil = nil :: number?,
		lastAt = Clock.now(),
	}
	records[model] = record
	return record
end

local function setWet(model: Model, record: Record, now: number)
	record.wetUntil = now + Config.drySeconds
	Building.setWet(model, true)
end

local function update(model: Model, now: number)
	local kind = model:GetAttribute("Kind") :: string?
	local material = model:GetAttribute("Material") :: string?
	if kind == nil or material == nil then
		return
	end
	local record = recordOf(model)
	-- Never more than two rounds: a jump of the test clock must not break everything at once.
	local seconds = math.clamp(now - record.lastAt, 0, batch * 2)
	record.lastAt = now

	local damage = 0
	if Flood.depth(Clock.flood(), record.position.Y) > 0 then
		setWet(model, record, now)
		damage += Config.materials[material].inWater * seconds
	end
	if Clock.typhoon() then
		local reach = Cover.of(model, kind, Clock.windTo())
		if reach.isReached then
			setWet(model, record, now)
			damage += Wind.damage({
				kind = kind,
				material = material,
				storey = model:GetAttribute("Storey") :: number,
				luck = record.luck,
				facesWind = reach.facesWind,
				isBraced = model:GetAttribute("Braced") == true,
			}, Wind.strength(Clock.windSignal(), record.area)) * seconds
		end
	end
	if record.wetUntil and now >= record.wetUntil then
		record.wetUntil = nil
		Building.setWet(model, false)
	end
	if damage > 0 then
		Building.damage(model, damage, if Clock.windSignal() > 0 then "Wind" else "Drowning")
	end
end

local function startRound()
	round = Building.getPieces()
	index = 0
	local standing: { [Model]: boolean } = {}
	for _, model in round do
		standing[model] = true
	end
	for model in records do
		if not standing[model] then
			records[model] = nil
		end
	end
end

-- Wets every piece close to a point, and returns them.
function HouseWeather.splash(point: Vector3): { Model }
	local now = Clock.now()
	local hit: { Model } = {}
	for _, model in Building.getPieces() do
		local record = recordOf(model)
		if (record.position - point).Magnitude <= Config.fire.splashRadius then
			setWet(model, record, now)
			table.insert(hit, model)
		end
	end
	return hit
end

function HouseWeather.start()
	task.spawn(function()
		while true do
			if index >= #round then
				startRound()
			end
			-- Match seconds that one round takes. Longer while a test makes the clock run faster.
			batch = Config.roundSeconds * Clock.speed()
			local now = Clock.now()
			local steps = Config.roundSeconds / Config.stepSeconds
			for _ = 1, math.ceil(#round / steps) do
				index += 1
				local model = round[index]
				if model == nil then
					break
				end
				-- It may have fallen since the round began.
				if model.Parent then
					update(model, now)
				end
			end
			task.wait(Config.stepSeconds)
		end
	end)
end

return HouseWeather
