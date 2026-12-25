--!strict
-- The RemoteEvents between a place's server and its players. The server creates them when it starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER_NAME = "Remotes"
-- The island's server first builds the island, which takes a while. Within this time that's no mistake.
local START_SECONDS = 120

local Remotes = {}

-- Server only.
function Remotes.create(name: string): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if folder == nil then
		local newFolder = Instance.new("Folder")
		newFolder.Name = FOLDER_NAME
		newFolder.Parent = ReplicatedStorage
		folder = newFolder
	end

	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

-- Client only. Waits until the server has made it.
function Remotes.get(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	-- The second wait has no time limit, so Roblox warns about a name that doesn't exist.
	local remote = folder:WaitForChild(name, START_SECONDS) or folder:WaitForChild(name)
	return remote :: RemoteEvent
end

return Remotes
