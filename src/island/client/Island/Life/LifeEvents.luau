--!strict
-- Says when something in the small life of the island happens, and where, so sounds can follow it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Signal"))

return {
	-- A group of small birds flies off because of this player.
	birdsFled = Signal.new() :: Signal.Signal<Vector3>,
	-- A fish fell back into the water.
	fishSplashed = Signal.new() :: Signal.Signal<Vector3>,
	-- The bats of a room in the iron cave start to fly.
	batsFled = Signal.new() :: Signal.Signal<Vector3>,
	-- A wave gets to the beach, at the part of the shore nearest to the camera.
	waveLanded = Signal.new() :: Signal.Signal<Vector3>,
}
