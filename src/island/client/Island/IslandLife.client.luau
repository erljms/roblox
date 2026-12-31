--!strict
-- Runs the small life of the island: birds, crabs, fireflies, dragonflies, jumping fish, bats, waves on the beach and
-- dust behind players. It exists only on this player's screen, and one loop moves all of it.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Life = script.Parent:WaitForChild("Life")
local Stage = require(Life:WaitForChild("Stage"))

type Kind = {
	start: () -> (),
	update: (now: number, delta: number, camera: Vector3) -> (),
	-- Finds new places near the camera, about once a second.
	look: (camera: Vector3) -> (),
}

local kinds: { Kind } = {
	require(Life:WaitForChild("GroundBirds")) :: any,
	require(Life:WaitForChild("Crabs")) :: any,
	require(Life:WaitForChild("Fireflies")) :: any,
	require(Life:WaitForChild("Dragonflies")) :: any,
	require(Life:WaitForChild("Jumpers")) :: any,
	require(Life:WaitForChild("BeachWaves")) :: any,
	require(Life:WaitForChild("CaveBats")) :: any,
	require(Life:WaitForChild("Steps")) :: any,
}
-- A long frame would make everything jump.
local LONGEST_STEP = 0.1
local LOOK_SECONDS = 1

if Stage.waitForModels() == nil then
	return
end
for _, kind in kinds do
	kind.start()
end

RunService.Heartbeat:Connect(function(delta)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local now = os.clock()
	local step = math.min(delta, LONGEST_STEP)
	for _, kind in kinds do
		kind.update(now, step, camera.CFrame.Position)
	end
	Stage.finish()
end)

while true do
	for _, kind in kinds do
		local camera = Workspace.CurrentCamera
		if camera then
			kind.look(camera.CFrame.Position)
		end
		-- One after the other, so they don't all search in the same frame.
		task.wait(LOOK_SECONDS / #kinds)
	end
end
