--!strict
-- Lights campfires and puts them out. It runs on each player's screen, because Phase 6 lets each client work
-- out the time of day.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NightFire = require(Shared:WaitForChild("Island"):WaitForChild("NightFire"))

local isLit = NightFire.isLit(Lighting.ClockTime)

local function updateEffect(effect: Instance)
	if effect:IsA("Fire") or effect:IsA("Light") then
		effect.Enabled = isLit
	end
end

local function updateFire(fire: Instance)
	for _, effect in fire:GetChildren() do
		updateEffect(effect)
	end
end

-- Fires far away load later, and their flames can load after the fire itself.
local function addFire(fire: Instance)
	fire.ChildAdded:Connect(updateEffect)
	updateFire(fire)
end

CollectionService:GetInstanceAddedSignal(NightFire.TAG):Connect(addFire)
for _, fire in CollectionService:GetTagged(NightFire.TAG) do
	addFire(fire)
end

Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
	local shouldBurn = NightFire.isLit(Lighting.ClockTime)
	if shouldBurn == isLit then
		return
	end
	isLit = shouldBurn
	for _, fire in CollectionService:GetTagged(NightFire.TAG) do
		updateFire(fire)
	end
end)
