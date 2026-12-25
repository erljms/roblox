--!strict
-- For testing: measures for a few seconds how smoothly the game runs, and prints what it has to draw.

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local SpeedTest = {}

local SECONDS = 10
-- What Roblox counts by itself. Studio versions differ, so one that is missing is left out.
local COUNTERS = {
	"SceneTriangleCount",
	"SceneDrawcallCount",
	"RenderCPUFrameTime",
	"RenderGPUFrameTime",
	"HeartbeatTime",
	"InstanceCount",
}

local isRunning = false

local function countParts(name: string): number
	local folder = Workspace:FindFirstChild(name)
	return if folder then #folder:GetDescendants() else 0
end

function SpeedTest.run()
	if isRunning then
		return
	end
	isRunning = true
	print(`Measuring the speed for {SECONDS} seconds. Keep walking and looking around.`)
	local frames, longest, spent = 0, 0, 0
	while spent < SECONDS do
		local delta = RunService.Heartbeat:Wait()
		frames += 1
		spent += delta
		longest = math.max(longest, delta)
	end

	local parts = {
		string.format("%.0f frames a second", frames / spent),
		string.format("longest frame %.0f ms", longest * 1000),
		string.format("memory %.0f MB", Stats:GetTotalMemoryUsageMb()),
		`{countParts("ResourceSpots")} parts to gather`,
		`{countParts("Scenery")} plants`,
	}
	for _, counter in COUNTERS do
		local ok, value = pcall(function()
			return (Stats :: any)[counter]
		end)
		if ok and type(value) == "number" then
			table.insert(parts, string.format("%s %.6g", counter, value))
		end
	end
	print(`Speed: {table.concat(parts, ", ")}`)
	isRunning = false
end

return SpeedTest
