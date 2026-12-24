--!strict
-- Decides which spawn place each player gets. Places come in blocks that are close together, so each
-- team gets its own block and solo players are spread over what's left.

local SpawnPlan = {}

-- Returns user id -> place number.
function SpawnPlan.assign(
	teams: { { number } },
	placeCount: number,
	blockSize: number
): { [number]: number }
	local places: { [number]: number } = {}
	local solos: { number } = {}
	local nextBlock = 0

	for _, team in teams do
		if #team == 1 then
			table.insert(solos, team[1])
			continue
		end
		for index, userId in team do
			-- The wrap-around only matters when there are too few places, like on the stand-in island.
			places[userId] = (nextBlock * blockSize + index - 1) % placeCount + 1
		end
		nextBlock += 1
	end

	-- The first place of every free block, then the second place of each, and so on. Places next to a
	-- team come last.
	local free: { number } = {}
	local nearTeams: { number } = {}
	for offset = 1, blockSize do
		for block = nextBlock, math.ceil(placeCount / blockSize) - 1 do
			local place = block * blockSize + offset
			if place <= placeCount then
				table.insert(free, place)
			end
		end
	end
	local block = 0
	for _, team in teams do
		if #team > 1 then
			for offset = #team + 1, blockSize do
				local place = block * blockSize + offset
				if place <= placeCount then
					table.insert(nearTeams, place)
				end
			end
			block += 1
		end
	end
	table.move(nearTeams, 1, #nearTeams, #free + 1, free)

	for index, userId in solos do
		places[userId] = if #free > 0 then free[(index - 1) % #free + 1] else 1
	end
	return places
end

return SpawnPlan
