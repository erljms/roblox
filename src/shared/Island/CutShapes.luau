--!strict
-- Shapes that Roblox has no part for: a cone, a flattened round shape, and an oval for the bodies of fish. Each one is a block with its
-- corners cut off by flat planes, which looks smooth and still needs few triangles.

-- Everything beyond the plane goes away. The plane lies `distance` from the middle of the piece, facing the
-- way you look after turning by `yaw` and then up by `up`, both in degrees.
export type Plane = { yaw: number, up: number, distance: number }

local CutShapes = {}

local CONE_SIDES = 10
-- { how far up the planes face, how many there are around }
local ROUND_RINGS = {
	{ 0, 8 },
	{ 36, 8 },
	{ 66, 5 },
	{ -40, 8 },
}

-- The point is at the top, and the flat side is `width` across at the bottom.
local function cone(width: number, height: number): { Plane }
	local radius = width / 2
	local planes: { Plane } = {}
	for side = 1, CONE_SIDES do
		table.insert(planes, {
			yaw = side / CONE_SIDES * 360,
			up = math.deg(math.atan2(radius, height)),
			-- Goes through the point at the top and the edge at the bottom.
			distance = height / 2 * radius / math.sqrt(radius ^ 2 + height ^ 2),
		})
	end
	return planes
end

local function round(width: number, height: number): { Plane }
	local planes: { Plane } = {}
	for index, ring in ROUND_RINGS do
		local up, amount = math.rad(ring[1]), ring[2]
		-- Each plane touches the rounded shape that it stands for.
		local distance = math.sqrt((width / 2 * math.cos(up)) ^ 2 + (height / 2 * math.sin(up)) ^ 2)
		for side = 1, amount do
			-- Every second ring is turned, so the corners don't line up.
			local yaw = (side + index % 2 / 2) / amount * 360
			table.insert(planes, { yaw = yaw, up = ring[1], distance = distance })
		end
	end
	return planes
end

-- A round shape that is stretched to a different width, height and depth.
local function oval(width: number, height: number, depth: number): { Plane }
	local planes: { Plane } = {}
	for _, plane in round(1, 1) do
		local yaw, up = math.rad(plane.yaw), math.rad(plane.up)
		-- Stretching a shape turns the directions of its planes the other way around.
		local x = -math.sin(yaw) * math.cos(up) / width
		local y = math.sin(up) / height
		local z = -math.cos(yaw) * math.cos(up) / depth
		local long = math.sqrt(x * x + y * y + z * z)
		table.insert(planes, {
			yaw = math.deg(math.atan2(-x, -z)),
			up = math.deg(math.asin(y / long)),
			distance = plane.distance / long,
		})
	end
	return planes
end

-- The planes that cut a block of this size into the shape, or nil for shapes that aren't cut.
function CutShapes.planes(shape: string, width: number, height: number, depth: number): { Plane }?
	if shape == "Cone" then
		return cone(width, height)
	elseif shape == "Round" then
		return round(width, height)
	elseif shape == "Oval" then
		return oval(width, height, depth)
	end
	return nil
end

return CutShapes
