--!strict
-- Shows the paw prints of the merchant's lost dog near this player, and tells everybody when it is missing and when
-- it was found.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("LostDog"))
local Rules = Shared:WaitForChild("Island")
local LostDogLife = require(Rules:WaitForChild("LostDogLife"))
local LostDogWay = require(Rules:WaitForChild("LostDogWay"))
local Shape = require(Rules:WaitForChild("Shape"))
local Ui = require(Shared:WaitForChild("Ui"))

local LostDogView = require(script.Parent:WaitForChild("LostDogView"))

local MODELS_WAIT = 180
local CHECK_SECONDS = 0.4
local MESSAGE_SECONDS = 9
-- The real ground is a little smoother than the plan.
local GROUND_SEARCH = 8
-- Through grass, which would hide them.
local GLOW = Color3.fromRGB(92, 58, 34)
local GLOW_TRANSPARENCY = 0.35

type Print = { at: Vector3, yaw: number, model: PVInstance? }

local shared = ReplicatedStorage:WaitForChild("ShopPeople", MODELS_WAIT)
if shared == nil then
	return
end
local template = shared:WaitForChild("PawPrint", MODELS_WAIT) :: PVInstance?
if template == nil then
	return
end

local screen = Ui.screen("LostDog", Players.LocalPlayer:WaitForChild("PlayerGui"))
local box = Ui.panel("Message", 420, screen)
box.AnchorPoint = Vector2.new(0.5, 0)
box.Position = UDim2.fromScale(0.5, 0.24)
box.Visible = false
Ui.scale(box)
local words = Ui.text("", 18, 1, box)
local messages = 0

local function say(text: string)
	messages += 1
	local number = messages
	words.Text = text
	box.Visible = true
	task.delay(MESSAGE_SECONDS, function()
		if messages == number then
			box.Visible = false
		end
	end)
end

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
onlyTerrain.IgnoreWater = true

local folder = Instance.new("Model")
folder.Name = "PawPrints"
folder.Parent = Workspace
local glow = Instance.new("Highlight")
glow.FillColor = GLOW
glow.FillTransparency = GLOW_TRANSPARENCY
glow.OutlineTransparency = 1
glow.Enabled = false
glow.Adornee = folder
glow.Parent = folder

local prints: { Print } = {}
local printsSpot: Vector3? = nil

local function clearPrints()
	for _, print in prints do
		if print.model then
			print.model:Destroy()
		end
	end
	prints, printsSpot = {}, nil
	glow.Enabled = false
end

local function planPrints(spot: Vector3)
	clearPrints()
	printsSpot = spot
	local way = LostDogView.way(shared)
	if way == nil then
		return
	end
	-- The camp's front is east, so a turn in the camp is not a turn on the island.
	for _, print in LostDogLife.prints(way) do
		local x, z = LostDogWay.toIsland(print.at)
		table.insert(prints, { at = Vector3.new(x, Shape.heightAt(x, z), z), yaw = print.yaw })
	end
end

-- Lies flat on the ground, also on a slope. Nil while the ground there hasn't loaded.
local function placeOf(print: Print): CFrame?
	local up = Vector3.new(0, GROUND_SEARCH, 0)
	local hit = Workspace:Raycast(print.at + up, -2 * up, onlyTerrain)
	if hit == nil then
		return nil
	end
	local turn = math.rad(print.yaw)
	local ahead = Vector3.new(math.cos(turn), 0, -math.sin(turn))
	local right = hit.Normal:Cross(ahead).Unit
	return CFrame.fromMatrix(hit.Position, right, hit.Normal)
end

local function showPrints()
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local from = if character
		then character:GetPivot().Position
		elseif camera then camera.CFrame.Position
		else Vector3.zero
	local isAny = false
	for _, print in prints do
		local isNear = (print.at - from).Magnitude <= Config.prints.seenFrom
		if isNear and print.model == nil then
			local place = placeOf(print)
			if place then
				local model = template:Clone()
				model:PivotTo(place)
				model.Parent = folder
				print.model = model
			end
		elseif not isNear and print.model then
			print.model:Destroy()
			print.model = nil
		end
		isAny = isAny or print.model ~= nil
	end
	glow.Enabled = isAny
end

local before: LostDogLife.Status = "Home"
while true do
	local status = LostDogView.now(shared, Workspace:GetServerTimeNow())
	if status ~= before then
		if status == "Missing" then
			say(
				"The merchant's small dog is missing! Follow its paw prints from the shop, and listen for barking."
			)
		elseif status == "Running" then
			local finder = shared:GetAttribute("DogFoundBy")
			say(`{finder or "Somebody"} found the merchant's dog! It is running home.`)
		elseif status == "Away" and before == "Missing" then
			say(
				"The merchant's small dog ran up to the hills by itself. It is safe from the storm."
			)
		end
		before = status
	end

	local spot = shared:GetAttribute("DogSpot")
	if (status == "Missing" or status == "Running") and typeof(spot) == "Vector3" then
		if printsSpot ~= spot then
			planPrints(spot)
		end
		showPrints()
	elseif printsSpot then
		clearPrints()
	end
	task.wait(CHECK_SECONDS)
end
