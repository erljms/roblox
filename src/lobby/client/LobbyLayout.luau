--!strict
-- How the class cards are laid out: two rows when they fit, or one row that scrolls sideways on a phone.

local LobbyLayout = {
	CARD = { width = 150, height = 216 },
	GAP = 10,
	-- Room for the lines around the cards, which a scrolling list would cut off.
	EDGE = 4,
}

-- Between the panel and the sides of the screen, in pixels.
local MARGIN = 12

export type Grid = {
	columns: number,
	-- The part of the cards that shows, and all of them. Before scaling.
	width: number,
	height: number,
	fullWidth: number,
}

local function long(cards: number, size: number): number
	return cards * size + (cards - 1) * LobbyLayout.GAP + 2 * LobbyLayout.EDGE
end

-- `screenWidth` and `screenHeight` are in pixels. `aroundX` and `aroundY` are everything in the panel around the cards,
-- from before scaling.
function LobbyLayout.grid(
	count: number,
	screenWidth: number,
	screenHeight: number,
	scale: number,
	aroundX: number,
	aroundY: number
): Grid
	local roomX = (screenWidth - 2 * MARGIN) / scale - aroundX
	local roomY = (screenHeight - 2 * MARGIN) / scale - aroundY
	local rows = if long(2, LobbyLayout.CARD.height) <= roomY then 2 else 1
	local columns = math.ceil(count / rows)
	local fullWidth = long(columns, LobbyLayout.CARD.width)
	return {
		columns = columns,
		width = math.max(math.min(fullWidth, math.floor(roomX)), LobbyLayout.CARD.width),
		height = long(rows, LobbyLayout.CARD.height),
		fullWidth = fullWidth,
	}
end

-- The top left corner of a card. The first one is 1.
function LobbyLayout.place(index: number, columns: number): (number, number)
	local column = (index - 1) % columns
	local row = (index - 1) // columns
	return LobbyLayout.EDGE + column * (LobbyLayout.CARD.width + LobbyLayout.GAP),
		LobbyLayout.EDGE + row * (LobbyLayout.CARD.height + LobbyLayout.GAP)
end

return LobbyLayout
