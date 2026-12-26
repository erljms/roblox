-- Tests for the shop camp in src/shared/Island/CampShape and its campfire.

local CampParts = require("../src/shared/Island/CampParts")
local CampShape = require("../src/shared/Island/CampShape")
local Config = require("../src/shared/Config/Island")
local Look = require("../src/shared/Config/Scenery")
local NightFire = require("../src/shared/Island/NightFire")
local PieceTurns = require("../src/shared/Island/PieceTurns")
local Shape = require("../src/shared/Island/Shape")
local ShopLook = require("../src/shared/Island/ShopLook")
local Soil = require("../src/shared/Island/Soil")
local Surface = require("../src/shared/Island/Surface")

-- Where a corner of a solid is, from -0.5 to 0.5 on each side.
local function corner(solid: CampParts.Solid, x: number, y: number, z: number): { number }
	return CampParts.move(
		{ place = solid.place, turn = solid.turn },
		{ solid.size[1] * x, solid.size[2] * y, solid.size[3] * z }
	)
end

return {
	["every model of the camp stays light"] = function()
		for name, model in CampShape.models do
			assert(#model > 0 and #model <= 60, `{name} has {#model} pieces`)
			for _, piece in model do
				assert(piece.shape ~= "Ball", `{name} has a ball`)
				for _, side in piece.size do
					assert(side >= 0.05, `{name} has a piece that is too thin for Roblox`)
				end
			end
		end
	end,

	["every look and every part of it exists"] = function()
		local used: { [string]: boolean } = {}
		for lookName, look in CampShape.looks do
			for _, name in look.models do
				assert(CampShape.models[name], `{lookName} needs {name}`)
				used[name] = true
			end
		end
		for name in CampShape.models do
			assert(used[name], `no look uses {name}`)
		end
		for _, list in { CampShape.solids, CampShape.shadows, CampShape.signs } :: { any } do
			for name in list do
				assert(CampShape.models[name], `there is no {name}`)
			end
		end
	end,

	["the weather picks the look of the shop"] = function()
		local gone = Config.shop.goneAtDepth
		local function next(
			current: any,
			isStorm: boolean,
			depth: number,
			dry: number,
			sinceSiren: number?
		): string
			return ShopLook.next(current, {
				isStorm = isStorm,
				secondsOfStorm = sinceSiren or 999,
				waterDepth = depth,
				secondsDry = dry,
			})
		end
		assert(next("Open", false, 0, 999) == "Open")
		local leave = Config.shop.leaveSeconds
		assert(next("Open", true, 0, 999, 0) == "Leaving", "the siren")
		assert(next("Leaving", true, 0, 999, leave - 1) == "Leaving")
		assert(next("Leaving", true, 0, 999, leave) == "Closed", "the merchant stayed")
		assert(next("Closed", true, 0, 999, 0) == "Closed", "the merchant came back in a storm")
		assert(next("Open", true, 1, 0, 0) == "Closed", "the merchant stood in the water")
		assert(next("Closed", true, gone - 0.1, 0) == "Closed", "low water")
		assert(next("Closed", true, gone, 0) == "Flooded", "deep water")
		assert(next("Flooded", false, 1, 0) == "Flooded", "the tents came back in the water")
		assert(next("Flooded", false, 0, 0) == "AfterFlood")
		local dry = Config.soil.drySeconds
		assert(next("AfterFlood", false, 0, dry - 1) == "AfterFlood", "back on wet soil")
		assert(next("AfterFlood", false, 0, dry) == "Open", "not back on dry soil")
		assert(next("AfterFlood", true, 0, 999) == "AfterFlood", "tents came back in a storm")
		assert(next("Closed", false, 1, 0) == "Closed", "it opened in the water")
		assert(next("Closed", false, 0, dry - 1) == "Closed", "back on wet soil after a low flood")
		assert(next("Closed", false, 0, dry) == "Open", "low water keeps it closed")
	end,

	["the soil is wet in rain and under water, and then dries evenly"] = function()
		assert(Soil.isSoaked("Typhoon", nil) and Soil.isSoaked("Eye", nil), "dry in the rain")
		assert(Soil.isSoaked("Receding", Soil.GROUND_Y + 0.1), "dry under water")
		assert(not Soil.isSoaked("Receding", Soil.GROUND_Y - 0.1), "wet from water below it")
		assert(not Soil.isSoaked("Siren", nil) and not Soil.isSoaked("Calm", nil))
		assert(Soil.wetness(0) == 1 and Soil.wetness(math.huge) == 0)
		assert(Soil.wetness(Config.soil.drySeconds / 2) == 0.5)
	end,

	["the camp fits in the clear circle of the shop spot"] = function()
		assert(Look.plants.clearOfShop < Config.shop.noBuildRadius, "houses could stand in it")
		for name, model in CampShape.models do
			for _, piece in model do
				assert(piece.out < Look.plants.clearOfShop - 1, `{name} reaches {piece.out}`)
			end
		end
	end,

	["the ground under the camp is flat bare soil"] = function()
		local shop = Config.shop
		local middle = Shape.heightAt(shop.x, shop.z)
		for angle = 0, 345, 15 do
			for out = 0, 24, 4 do
				local x = shop.x + math.cos(math.rad(angle)) * out
				local z = shop.z + math.sin(math.rad(angle)) * out
				local height = Shape.heightAt(x, z)
				assert(math.abs(height - middle) < 0.4, `it is {height - middle} off at {x}, {z}`)
				local material = Surface.materialAt(x, z, height, Shape.slopeAt(x, z))
				assert(out > 15 or material == "Ground", `{material} at {x}, {z}`)
			end
		end
	end,

	["the camp gives no dry place in the deepest flood"] = function()
		local ground = Shape.heightAt(Config.shop.x, Config.shop.z)
		for name, solids in CampShape.solids do
			for index, solid in solids do
				local top = ground + corner(solid, 0, 0.5, 0)[2]
				assert(top < Config.maxFloodY - 4, `{name} {index} is {top} high`)
				-- Players jump about 7 studs, so they can always climb out from between solids.
				assert(top - ground < 5, `{name} {index} is too tall to jump over`)
			end
		end
	end,

	["the shop spot itself stays free for Phase 7"] = function()
		local solids = {}
		for _, name in CampShape.looks.Open.models do
			for _, solid in CampShape.solids[name] or {} do
				table.insert(solids, solid)
			end
		end
		assert(#solids > 5, "the open camp isn't solid")
		for index, solid in solids do
			for x = -0.5, 0.5, 0.125 do
				for z = -0.5, 0.5, 0.125 do
					local at = corner(solid, x, 0, z)
					local gap = math.sqrt(at[1] ^ 2 + at[3] ^ 2)
					assert(gap > 2.5, `solid {index} is {gap} from it`)
				end
			end
		end
	end,

	["a triangle of cloth reaches its three corners"] = function()
		local model = {}
		local a, b, c = { 0, 0, 0 }, { 4, 1, 0 }, { 1, 5, 2 }
		CampParts.triangle(model, CampParts.frame(0, 0, 0), a, b, c, { 0, 0, 0 }, 0.1)
		assert(#model == 2, `{#model} pieces`)
		local area = 0
		for _, piece in model do
			area += piece.size[2] * piece.size[3] / 2
		end
		-- Half the length of the cross product of two sides.
		assert(math.abs(area - math.sqrt(4 + 64 + 361) / 2) < 1e-6, `the area is {area}`)
	end,

	["upright poles stand up, whatever way their frame is turned"] = function()
		for yaw = 0, 350, 10 do
			local model = {}
			local frame = CampParts.frame(3, -5, yaw)
			CampParts.can(model, frame, 1, 4, { 0, 0, 0 }, { 2, 0, 1 })
			local piece = model[1]
			local turn = PieceTurns.times(
				PieceTurns.times(PieceTurns.turnY(piece.yaw), PieceTurns.turnX(piece.tilt)),
				PieceTurns.times(PieceTurns.turnZ(piece.roll), PieceTurns.turnY(piece.spin or 0))
			)
			-- The long side of a cylinder is its x.
			assert(math.abs(turn[2][1]) > 0.999999, `it leans at {yaw}`)
		end
	end,

	["campfires can follow the night"] = function()
		assert(NightFire.isNight(18) and NightFire.isNight(23.9) and NightFire.isNight(0))
		assert(NightFire.isNight(5.9))
		assert(not NightFire.isNight(6) and not NightFire.isNight(12))
		assert(not NightFire.isNight(17.9))
		-- Until there is day and night, the fire burns at noon too.
		assert(NightFire.isLit(12) == not Config.nightFire.onlyAtNight)
		assert(NightFire.isLit(22))
	end,
}
