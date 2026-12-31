--!strict
-- Small lights that float over the grass and blink at night.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).fireflies
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Firefly = { part: Part, home: Vector3?, offset: number, shown: number }

local Fireflies = {}

-- In steps, so the part isn't changed again when nobody could see it.
local STEPS = 8

local fireflies: { Firefly } = {}

function Fireflies.start()
	local color = Color3.fromRGB(Config.color[1], Config.color[2], Config.color[3])
	for index = 1, Stage.amount(Config.amount, Config.phoneAmount) do
		local part = Stage.part(Vector3.one * Config.size, color, Enum.Material.Neon)
		part.Shape = Enum.PartType.Ball
		table.insert(fireflies, { part = part, home = nil, offset = index * 0.618, shown = -1 })
	end
end

function Fireflies.update(now: number)
	for _, firefly in fireflies do
		local home = firefly.home
		if home == nil then
			continue
		end
		local light = math.round(LifeRules.blink(now, firefly.offset) * STEPS)
		if light ~= firefly.shown then
			firefly.shown = light
			firefly.part.Transparency = 1 - light / STEPS
		end
		local time = now * 0.6 + firefly.offset * 40
		Stage.move(
			firefly.part,
			CFrame.new(
				home
					+ Vector3.new(
						math.sin(time) * 2.4 + math.sin(time * 2.7) * 0.6,
						2.4 + math.sin(time * 1.3) * 1.3,
						math.cos(time * 0.8) * 2.4
					)
			)
		)
	end
end

-- About once a second.
function Fireflies.look(camera: Vector3)
	local isOut = Stage.isCalm() and Stage.daylight() < Config.darkness
	local shown = if isOut then Stage.amount(Config.amount, Config.phoneAmount) else 0
	for index, firefly in fireflies do
		local home = firefly.home
		if home and (index > shown or (home - camera).Magnitude > Config.tooFar) then
			firefly.home = nil
			Stage.hide(firefly.part)
		elseif home == nil and index <= shown then
			local x, z = Stage.around(camera, Config.nearest, Config.farthest)
			if LifeRules.isMeadow(x, z) then
				local place = Vector3.new(x, Shape.heightAt(x, z), z)
				if
					math.abs(place.Y - camera.Y) < Config.farthest and not Stage.isIndoors(place)
				then
					firefly.home = place
				end
			end
		end
	end
end

return Fireflies
