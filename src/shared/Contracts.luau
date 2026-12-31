--!strict
-- The functions each island system offers to the others. The check command fails if a system stops
-- matching its type here.
--
-- Both of us must agree before changing this file. See "How the phases connect" in docs/PHASES.md.

local Signal = require("./Signal")

export type Area = "Low" | "Hills" | "Bundok"
export type RainLength = "Short" | "Normal" | "Long"
export type TyphoonInfo = { number: number, signal: number, rain: RainLength }
export type DamageCause =
	"Drowning"
	| "Wind"
	| "Collapse"
	| "Landslide"
	| "Fall"
	| "Cold"
	| "Hunger"
	| "Fire"
export type BonusId =
	"BuildCost"
	| "RepairSpeed"
	| "MiningYield"
	| "SwimSpeed"
	| "Breath"
	| "WaterWarmth"
	| "ClimbSpeed"
	| "WindResist"
	| "HealAmount"
	| "ForecastLead"

-- Every system has start(), which Main calls once. Connect to other systems' signals inside it.

-- Phase 1 (Owner)
export type Match = {
	start: () -> (),
	-- Players here now.
	getPlayers: () -> { Player },
	-- Teammates' user ids, including this one.
	getTeam: (userId: number) -> { number },
	-- "Survivor" until Phase 7.
	getClassId: (userId: number) -> string,
	-- True for a player who left but can still rejoin.
	isAway: (userId: number) -> boolean,
	-- Survival turns this off while a player is knocked down or dead. Everyone starts with it on.
	setCanAct: (userId: number, canAct: boolean) -> (),
	-- Ask this before letting a player gather, craft or build.
	canAct: (userId: number) -> boolean,
	-- This player's own place on the beach. May wait until the island is built.
	getBeach: (userId: number) -> CFrame,
	-- Gives the player a new character there. Survival decides when.
	spawn: (userId: number, at: CFrame) -> (),
	-- Sends the player to the lobby for good, without a Rejoin.
	retire: (userId: number) -> (),
	-- Ends the match and sends everyone to the lobby.
	finish: (winners: { number }) -> (),
	-- First arrival and every rejoin.
	playerJoined: Signal.Signal<Player>,
	-- Fires with the user id.
	playerAway: Signal.Signal<number>,
}

-- Phase 2 (Brother)
export type Island = {
	start: () -> (),
	getArea: (position: Vector3) -> Area,
	getSpawnPoints: () -> { CFrame },
	getResourceSpots: (kind: string) -> { CFrame },
	getLandslideAreas: () -> { BasePart },
	-- Where Phase 7 puts the sari-sari store.
	getShopSpot: () -> CFrame,
	isInCave: (position: Vector3) -> boolean,
	-- False at spawns, the shop, the siren tower and the iron cave.
	canBuildAt: (position: Vector3) -> boolean,
	-- True in the marked landslide areas and on the slope between low ground and the hills.
	isLandslideRisk: (position: Vector3) -> boolean,
	-- False from the siren until the merchant is back. Money asks it before every purchase.
	canShopSell: () -> boolean,
	-- Fires with the user id of who found the merchant's lost dog, once per match. Money pays them.
	dogFound: Signal.Signal<number>,
}

-- Phase 3 (Brother)
export type Inventory = {
	start: () -> (),
	-- Returns how many fit.
	give: (userId: number, itemId: string, amount: number) -> number,
	-- Takes all of them or none.
	take: (userId: number, itemId: string, amount: number) -> boolean,
	count: (userId: number, itemId: string) -> number,
	-- Resources and food only. Tools and gear stay.
	clearCarried: (userId: number) -> (),
	-- Every lit campfire. Typhoon puts one out by destroying it.
	getFires: () -> { Model },
	itemUsed: Signal.Signal<{ userId: number, itemId: string }>,
}

-- Phase 4 (Owner)
export type Building = {
	start: () -> (),
	-- Every standing piece. Each has these attributes to read, not write: Kind, Material, HouseId, Storey,
	-- Health, MaxHealth, Wet and Braced.
	getPieces: () -> { Model },
	damage: (piece: Model, amount: number, cause: DamageCause) -> (),
	-- Bato, yero and the storage box ignore this.
	setWet: (piece: Model, isWet: boolean) -> (),
	-- Pieces of the same house that touch this one.
	getTouching: (piece: Model) -> { Model },
	isIndoors: (position: Vector3) -> boolean,
	-- Nil if the player has no house standing.
	getHome: (userId: number) -> CFrame?,
	-- Fires when a piece loses its support, just before it falls.
	pieceFell: Signal.Signal<Model>,
	-- Fires with the user id of who finished the repair of a part of another team's house. Money pays them.
	repairedForOthers: Signal.Signal<number>,
}

-- Phase 5 (Brother)
export type Typhoon = {
	start: () -> (),
	-- 1 to 50.
	getDay: () -> number,
	-- How much of this day is over, from 0 to 1.
	getDayShare: () -> number,
	isActive: () -> boolean,
	-- How far this exact point is under the flood, in studs. 0 when it is above the water, so raised floors stay
	-- dry. Only the flood counts, not the river or the sea.
	getWaterDepth: (position: Vector3) -> number,
	-- The height of the sea at this place. It is lower than normal just before a typhoon.
	getSeaY: (position: Vector3) -> number,
	-- Signal strength felt here, 0 to 5.
	getWind: (position: Vector3) -> number,
	-- The next typhoon and the seconds until it starts. Nil and math.huge when none are left.
	getNext: () -> (TyphoonInfo?, number),
	-- The next drought's number and the seconds until it starts. Nil and math.huge when none are left.
	getNextDrought: () -> (number?, number),
	siren: Signal.Signal<TyphoonInfo>,
	started: Signal.Signal<TyphoonInfo>,
	-- With number 9, Survival ends the match.
	ended: Signal.Signal<TyphoonInfo>,
	floodGone: Signal.Signal<TyphoonInfo>,
	-- Both fire with the drought's number in this match, 1 or 2.
	droughtStarted: Signal.Signal<number>,
	droughtEnded: Signal.Signal<number>,
	-- Fires with the user id, once for each player caught in a landslide. Survival decides how much it hurts.
	landslideHit: Signal.Signal<number>,
	-- Someone found money that the flood left on the beach. Money adds it to what they have in this match.
	moneyFound: Signal.Signal<{ userId: number, amount: number }>,
}

-- Phase 6 (Owner)
export type Survival = {
	start: () -> (),
	damage: (userId: number, amount: number, cause: DamageCause) -> (),
	heal: (userId: number, amount: number) -> (),
	-- False once they are out.
	isAlive: (userId: number) -> boolean,
	-- True when they died or ended their run.
	isOut: (userId: number) -> boolean,
	-- Fires with the user id.
	died: Signal.Signal<number>,
	-- Once per player: when they are out, end their run, or the match ends. Phase 7 saves the money then.
	runOver: Signal.Signal<{ userId: number, won: boolean }>,
	-- Someone got a knocked-down player up. Money pays the helper.
	helpedUp: Signal.Signal<{ helper: number, helped: number }>,
}

-- Phase 7 (Owner)
export type Money = {
	start: () -> (),
	getBalance: (userId: number) -> number,
	-- Returns false, and takes nothing, if the player can't afford it.
	spend: (userId: number, amount: number) -> boolean,
}

-- Phase 7 (Owner)
export type Classes = {
	start: () -> (),
	-- A multiplier. 1 when there is no bonus.
	getBonus: (userId: number, bonus: BonusId) -> number,
}

-- This file only holds types, but Roblox needs every module to return something.
return {}
