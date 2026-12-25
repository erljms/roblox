--!strict
-- Campfires: placing them, burning out, and finding one nearby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Messages = require(ReplicatedStorage.Shared.Resources.Messages)
local PropModels = require(script.Parent.PropModels)
local Where = require(script.Parent.Where)

type Fire = { model: Model, userId: number, position: Vector3, endsAt: number }

local Fires = {}

local LIGHT = 40
-- Looks for ground from this far above the player's middle to this far below it.
local LOOK_UP = 3
local LOOK_DOWN = 9
local FLATTEST = 0.8

local folder = Instance.new("Folder")
folder.Name = Messages.fires

local fires: { Fire } = {}

-- Typhoon puts a fire out by destroying its model, so those are forgotten here.
local function lit(): { Fire }
	local now = os.clock()
	for index = #fires, 1, -1 do
		local fire = fires[index]
		if fire.model.Parent == nil or now >= fire.endsAt then
			fire.model:Destroy()
			table.remove(fires, index)
		end
	end
	return fires
end

function Fires.list(): { Model }
	local models: { Model } = {}
	for _, fire in lit() do
		table.insert(models, fire.model)
	end
	return models
end

function Fires.isWithin(position: Vector3, distance: number): boolean
	for _, fire in lit() do
		if (fire.position - position).Magnitude <= distance then
			return true
		end
	end
	return false
end

-- Close enough to melt and cook.
function Fires.isNear(position: Vector3): boolean
	return Fires.isWithin(position, Config.fire.reach + Config.reachSlack)
end

-- Puts a lit fire in front of the player. Returns what is wrong, or nil when it worked.
function Fires.place(player: Player): string?
	local root = Where.root(player)
	if root == nil then
		return nil
	end
	local count = 0
	for _, fire in lit() do
		if fire.userId == player.UserId then
			count += 1
		end
	end
	if count >= Config.fire.perPlayer then
		return `You already have {count} lit`
	end

	local ignored: { Instance } = { folder }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignored, other.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	-- Hits the water first when there is some.
	params.IgnoreWater = false

	local forward = root.CFrame.LookVector * Config.fire.placeDistance
	-- A wall in between would put the fire in someone else's house.
	if Workspace:Raycast(root.Position, forward, params) then
		return "Something is in the way"
	end
	local above = root.Position + forward + Vector3.yAxis * LOOK_UP
	local hit = Workspace:Raycast(above, -Vector3.yAxis * (LOOK_UP + LOOK_DOWN), params)
	if hit == nil or hit.Normal.Y < FLATTEST then
		return "Find a flatter place"
	elseif hit.Material == Enum.Material.Water then
		return "A siga needs dry ground"
	end
	for _, fire in fires do
		if (fire.position - hit.Position).Magnitude < Config.fire.gap then
			return "Too close to another siga"
		end
	end

	local model = PropModels.place("Siga", CFrame.new(hit.Position))
	PropModels.addLight(model, LIGHT)
	model.Parent = folder
	table.insert(fires, {
		model = model,
		userId = player.UserId,
		position = hit.Position,
		endsAt = os.clock() + Config.fire.seconds,
	})
	return nil
end

function Fires.start()
	folder.Parent = Workspace
	task.spawn(function()
		while true do
			task.wait(1)
			lit()
		end
	end)
end

return Fires
