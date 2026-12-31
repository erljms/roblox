--!strict
-- Keeps fish in the water while the sea is pulled back before a typhoon, or lays them on the bare sand.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Tide = require(Shared:WaitForChild("Typhoon"):WaitForChild("Tide"))

local LowSea = {}

-- Water that is less deep than this leaves a fish lying on the sand.
local SWIM_DEPTH = 1
local LYING_HEIGHT = 0.35

-- The height for something that swims at `y`: at least `under` below the water, but not in the ground.
function LowSea.swimHeight(x: number, y: number, z: number, drop: number, under: number): number
	if drop <= 0 then
		return y
	end
	return math.min(y, math.max(Tide.seaY(drop, x, z) - under, Shape.heightAt(x, z) + LYING_HEIGHT))
end

-- Where a fish lies and flops when there is too little water at its spot, or nil. `own` is another number for each
-- fish.
function LowSea.lying(middle: Vector3, drop: number, own: number, now: number): CFrame?
	if drop <= 0 then
		return nil
	end
	local ground = Shape.heightAt(middle.X, middle.Z)
	if Tide.seaY(drop, middle.X, middle.Z) - ground >= SWIM_DEPTH then
		return nil
	end
	local jump = LowSea.flop(now, own)
	return CFrame.new(middle.X, ground + LYING_HEIGHT + jump * 0.5, middle.Z)
		* CFrame.Angles(0, own, math.rad(85) + jump * 0.5)
end

-- Lies still for a while, then jumps a few times. From 0 to 1.
function LowSea.flop(now: number, own: number): number
	return math.max(math.sin(now * 9 + own), 0) * math.max(math.sin(now * 0.9 + own), 0)
end

return LowSea
