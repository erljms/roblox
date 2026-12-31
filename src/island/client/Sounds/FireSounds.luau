--!strict
-- Crackling for the closest fires: the shop's campfire, every siga, and houses that burn in a drought.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Sounds"))
local NightFire = require(Shared:WaitForChild("Island"):WaitForChild("NightFire"))
local Resources = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local Site = require(Shared:WaitForChild("Building"):WaitForChild("Site"))
local Voices = require(script.Parent:WaitForChild("Voices"))

local FireSounds = {}

local LOOK_SECONDS = 0.5
local HOUSES_WAIT = 180

-- Flames on pieces of houses. Kept up to date by events, because searching thousands of pieces is slow.
local houseFlames: { [Instance]: boolean } = {}

local function burningPlaces(): { Vector3 }
	local places: { Vector3 } = {}
	if NightFire.isLit(Lighting.ClockTime) then
		for _, fire in CollectionService:GetTagged(NightFire.TAG) do
			if fire:IsA("BasePart") and fire:FindFirstChildOfClass("Fire") then
				table.insert(places, fire.Position)
			end
		end
	end
	local sigas = Workspace:FindFirstChild(Resources.fires)
	if sigas then
		for _, siga in sigas:GetChildren() do
			if siga:IsA("Model") then
				table.insert(places, siga:GetPivot().Position)
			end
		end
	end
	for flame in houseFlames do
		local part = flame.Parent
		if part and part:IsA("BasePart") then
			table.insert(places, part.Position)
		end
	end
	return places
end

local function closest(places: { Vector3 }, to: Vector3, reach: number): { Vector3 }
	local near: { Vector3 } = {}
	for _, place in places do
		if (place - to).Magnitude < reach then
			table.insert(near, place)
		end
	end
	table.sort(near, function(a: Vector3, b: Vector3)
		return (a - to).Magnitude < (b - to).Magnitude
	end)
	return near
end

local function followHouses()
	local houses = Workspace:WaitForChild(Site.HOUSES, HOUSES_WAIT)
	if houses == nil then
		return
	end
	local function add(instance: Instance)
		if instance:IsA("Fire") then
			houseFlames[instance] = true
		end
	end
	houses.DescendantAdded:Connect(add)
	houses.DescendantRemoving:Connect(function(instance)
		houseFlames[instance] = nil
	end)
	for _, instance in houses:GetDescendants() do
		add(instance)
	end
end

function FireSounds.start()
	task.spawn(followHouses)
	local voices: { { spot: Attachment, sound: Sound } } = {}
	for index = 1, Config.firesAtOnce do
		local spot = Voices.spot(`Fire{index}`, Vector3.zero)
		voices[index] = { spot = spot, sound = Voices.loop("Fire", spot) }
	end
	local reach = Config.clips.Fire.reach or 0
	task.spawn(function()
		while true do
			local camera = Workspace.CurrentCamera
			local near = if camera
				then closest(burningPlaces(), camera.CFrame.Position, reach)
				else {}
			for index, voice in voices do
				local place = near[index]
				if place then
					voice.spot.WorldPosition = place
				end
				Voices.setLevel(voice.sound, if place then 1 else 0)
			end
			task.wait(LOOK_SECONDS)
		end
	end)
end

return FireSounds
