--!strict
-- Shows the parts of the merchant and the dogs on this screen, and fades their poses and faces. ShopPeople decides
-- where they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Island")
local CampTrips = require(Rules:WaitForChild("CampTrips"))
local PeopleRig = require(Rules:WaitForChild("PeopleRig"))

-- How quickly they change pose. Higher is quicker. Their faces change slowly.
local POSE_SPEED, FACE_SPEED = 9, 2.5

-- A copy of one model, with the parts to make see-through.
type Copy = { model: PVInstance, parts: { BasePart } }
export type Walker = {
	folder: Folder,
	-- By model name. Arms and legs need more than one copy.
	copies: { [string]: { Copy } },
	pose: PeopleRig.Pose?,
	face: PeopleRig.Pose?,
	yaw: number,
	fade: number,
}

local Walkers = {
	-- The folder with one of every part, from the server.
	models = nil :: Instance?,
}

function Walkers.new(world: Instance, name: string): Walker
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = world
	return { folder = folder, copies = {}, pose = nil, face = nil, yaw = 0, fade = 0 }
end

local function newCopy(walker: Walker, name: string): Copy?
	local models = Walkers.models
	local template = models and models:FindFirstChild(name)
	if template == nil then
		return nil
	end
	local model = template:Clone() :: PVInstance
	local parts: { BasePart } = {}
	if model:IsA("BasePart") then
		table.insert(parts, model)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	for _, part in parts do
		part.Transparency = walker.fade
	end
	return { model = model, parts = parts }
end

function Walkers.show(walker: Walker, world: Instance)
	if walker.folder.Parent ~= world then
		walker.folder.Parent = world
	end
end

-- It starts afresh the next time, so nobody slides from here to where they come back.
function Walkers.hide(walker: Walker)
	if walker.folder.Parent then
		walker.folder.Parent = nil
		walker.pose, walker.face = nil, nil
	end
end

-- Only for a model of one block. Setting the same size again would cost time in every frame.
local function setSize(copy: Copy, size: Vector3)
	for _, part in copy.parts do
		if not part.Size:FuzzyEq(size, 1e-4) then
			part.Size = size
		end
	end
end

-- Puts every part in its place. Copies that aren't used now, like another face, leave the world.
function Walkers.place(walker: Walker, root: CFrame, placed: { PeopleRig.Placed })
	local used: { [string]: number } = {}
	for _, item in placed do
		local copies = walker.copies[item.model] or {}
		walker.copies[item.model] = copies
		local index = (used[item.model] or 0) + 1
		used[item.model] = index
		local copy = copies[index] or newCopy(walker, item.model)
		if copy then
			copies[index] = copy
			local size = item.size
			if size then
				setSize(copy, Vector3.new(size[1], size[2], size[3]))
			end
			local at, turn = item.place, item.turn
			copy.model:PivotTo(
				root
					* CFrame.fromMatrix(
						Vector3.new(at[1], at[2], at[3]),
						Vector3.new(turn[1][1], turn[2][1], turn[3][1]),
						Vector3.new(turn[1][2], turn[2][2], turn[3][2]),
						Vector3.new(turn[1][3], turn[2][3], turn[3][3])
					)
			)
			if copy.model.Parent == nil then
				copy.model.Parent = walker.folder
			end
		end
	end
	for name, copies in walker.copies do
		if used[name] == nil then
			for _, copy in copies do
				copy.model.Parent = nil
			end
		end
	end
end

function Walkers.setFade(walker: Walker, at: { number })
	local fade = CampTrips.fadeAt(at)
	if fade == walker.fade then
		return
	end
	walker.fade = fade
	for _, copies in walker.copies do
		for _, copy in copies do
			for _, part in copy.parts do
				part.Transparency = fade
			end
		end
	end
end

function Walkers.fadePose(walker: Walker, target: PeopleRig.Pose, seconds: number): PeopleRig.Pose
	local pose = if walker.pose
		then PeopleRig.fade(walker.pose, target, 1 - math.exp(-seconds * POSE_SPEED))
		else target
	walker.pose = pose
	return pose
end

function Walkers.fadeFace(walker: Walker, target: PeopleRig.Pose, seconds: number): PeopleRig.Pose
	local face = if walker.face
		then PeopleRig.fade(walker.face, target, 1 - math.exp(-seconds * FACE_SPEED))
		else target
	walker.face = face
	return face
end

return Walkers
