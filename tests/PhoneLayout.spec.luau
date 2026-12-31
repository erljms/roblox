--!strict
-- Tests for how our panels fit around Roblox's jump button and our bars on a small phone.

local PhoneLayout = require("../src/shared/PhoneLayout")

-- A small phone, and what is left of its height below Roblox's own buttons at the top.
local WIDTH, HEIGHT = 667, 375
local ROOM = HEIGHT - 58

return {
	["panels shrink on a small screen and grow on a big one, within limits"] = function()
		assert(PhoneLayout.scale(HEIGHT) == 0.75)
		assert(PhoneLayout.scale(720) == 1)
		assert(PhoneLayout.scale(2160) == 1.25)
	end,

	["a panel above the jump button doesn't touch it"] = function()
		-- Roblox draws the button 70 big and 20 from the bottom on a phone, and 120 big and 90 from it on a tablet.
		assert(PhoneLayout.aboveJump(WIDTH, HEIGHT - 58) > 90)
		assert(PhoneLayout.aboveJump(1024, 710) > 210)
	end,

	["the building buttons fit between the pieces and the jump button"] = function()
		local rowBottom = 4 + (24 + 58 + 8 + 17) * 0.75
		local buttons = (24 + 52 + 8 + 44 + 8 + 44) * 0.75
		assert(ROOM - PhoneLayout.aboveJump(WIDTH, ROOM) - buttons >= rowBottom)
	end,

	["the martilyo panel fits above the jump button with all its buttons"] = function()
		-- Two lines of title and one of health.
		local panel = (24 + 2 * 18 + 16 + 4 * 44 + 5 * 8) * 0.75
		assert(ROOM - PhoneLayout.aboveJump(WIDTH, ROOM) - panel >= 0)
	end,

	["a list shrinks so its panel stays above the bars, but only when it has to"] = function()
		local OTHERS, WANTED = 160, 250
		local list = PhoneLayout.listHeight(ROOM, 0.75, OTHERS, WANTED)
		assert(list < WANTED and list > 170, `{list} high`)
		local middle = ROOM / 2 - PhoneLayout.BARS / 2
		local half = (OTHERS + list) * 0.75 / 2
		assert(middle + half <= ROOM - PhoneLayout.BARS and middle - half >= 0)
		assert(PhoneLayout.listHeight(662, 1, OTHERS, WANTED) == WANTED)
	end,

	["a list never disappears"] = function()
		assert(PhoneLayout.listHeight(1, 0.75, 160, 250) >= 60)
	end,

	["the row at the top needs room for its buttons, the gaps and both ends"] = function()
		assert(PhoneLayout.rowWidth({ 100, 50 }, 8, 10) == 100 + 8 + 50 + 20)
		assert(PhoneLayout.rowWidth({ 100 }, 8, 10) == 120)
		assert(PhoneLayout.rowWidth({}, 8, 10) == 0)
	end,

	["the buttons at the top shrink to fit, but stay big enough to tap"] = function()
		assert(PhoneLayout.fit(500, 530) == 1, "they fit")
		assert(PhoneLayout.fit(662, 530) * 662 <= 530, "they don't fit on a phone")
		assert(PhoneLayout.fit(1500, 530) == 0.6)
		-- Before the screen has loaded.
		assert(PhoneLayout.fit(0, 530) == 1 and PhoneLayout.fit(662, 0) == 1)
	end,

	["the picture buttons are above the bars on a phone, and clear of the thumb controls"] = function()
		local size = PhoneLayout.dock(true)
		assert(size.bottom >= PhoneLayout.BARS)
		assert(size.slot * 0.75 >= 44, "big enough to tap")
		local half = (4 * size.slot + 3 * size.gap) * 0.75 / 2
		local middle = PhoneLayout.dockMiddle(WIDTH, 0.75, true, 4)
		assert(middle - half > 180 and middle + half < WIDTH - 100)
	end,

	["something above the picture buttons doesn't touch them"] = function()
		for _, isPhone in { true, false } do
			local size = PhoneLayout.dock(isPhone)
			assert(PhoneLayout.aboveDock(isPhone, 1) > size.bottom + size.slot)
		end
	end,

	["the picture buttons are in the middle, but never on the bars"] = function()
		assert(PhoneLayout.dockMiddle(1280, 1, false, 4) == 640)
		local size = PhoneLayout.dock(false)
		local half = (4 * size.slot + 3 * size.gap) * 1.25 / 2
		local middle = PhoneLayout.dockMiddle(960, 1.25, false, 4)
		assert(middle - half >= PhoneLayout.BARS_REACH * 1.25)
		assert(middle + half <= 960)
	end,
}
