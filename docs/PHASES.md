# Phases and who does them

The rules for working are in [CLAUDE.md](../CLAUDE.md). What each phase must do, with the numbers, is in
[the design](superpowers/specs/2026-12-24-baguio-survival-design.md).

## The split

The owner builds the player systems. The brother builds the world. Each round has one phase for each
person, so both can work at the same time.

| Round | Owner (`erljms`) | Brother |
| --- | --- | --- |
| 0 | Foundation | Read the docs, write the Phase 2 plan |
| 1 | Phase 1: Joining | Phase 2: Island |
| 2 | Phase 4: Building | Phase 3: Resources |
| 3 | Phase 6: Survival and match end | Phase 5: Typhoon |
| 4 | Phase 7: Money, shop, classes | Phase 8: Polish |
| 5 | Test and launch together | Test and launch together |

**Start a round only when both phases of the round before it are merged into `main`.** If you finish
early, write the plan for your next phase.

## Status

Use: Not started, Planning, Building, Testing, Done. Change only your own rows.

| Work | Who | Status |
| --- | --- | --- |
| Foundation | Owner | Done |
| Phase 1: Joining | Owner | Done |
| Phase 2: Island | Brother | Done |
| Phase 3: Resources | Brother | Testing |
| Phase 4: Building | Owner | Done |
| Phase 5: Typhoon | Brother | Building |
| Phase 6: Survival and match end | Owner | Done |
| Phase 7: Money, shop, classes | Owner | Building |
| Phase 8: Polish | Brother | Not started |

## What to do

### Foundation (Owner)

- Split the project into a lobby place and an island place, with the folders listed in `CLAUDE.md` and a
  Rojo project file for each.
- Add every function in "How the phases connect" as a simple stand-in, so a phase can run before the ones
  it uses are finished.
- Set up formatting, code checks and tests, and write their commands in `CLAUDE.md`. Update the README.

**Done when:** both places open in Studio through Rojo with no errors, and the checks run with one command.

### Phase 1: Joining (Owner)

- Lobby, queue pads, countdown, private match, teams of up to 5.
- Travel to a new island server, rejoin, and return to the lobby.
- Leave a place in the lobby for picking a class. Phase 7 fills it in.

**Done when:** in the published game, a solo player, a team and a public queue can each reach their own
island and return to the lobby, and a player can leave and rejoin while others are still in the match.

### Phase 2: Island (Brother)

- Generate the island: low ground, hills, bundok, river, waterfall, iron cave, terraces, strawberry field,
  and ruins.
- Area lookup, beach spawn points, resource spots that change each match, marked landslide areas.

**Done when:** the whole island can be walked across in about 145 seconds, every area lookup is right, the hills
stay above the deepest flood, and it runs smoothly on a phone.

### Phase 3: Resources (Brother)

- Trees, stone, iron, kogon and food that can be gathered and grow back.
- Tools, crafting, melting iron into pako and yero, carry limit.
- Items for food and fires. Phase 6 makes them change hunger and warmth.
- The bucket: crafted, and filled at the river. Phase 5 makes it wet pieces and put out fire.

**Done when:** two players can gather, craft every tool, and make pako and yero, and nobody can get items
by sending fake requests.

### Phase 4: Building (Owner)

- Snapping pieces, support, wall and roof levels, hammer repair and upgrade.
- Storage box, doors, team ownership, piece limit, and areas where building is blocked.
- Wet and dry pieces: which materials change, and the lower maximum HP while wet.

**Done when:** a team can build, upgrade, repair and lock a house together, unsupported pieces fall, and
another player can't change or take anything.

### Phase 5: Typhoon (Brother)

- The 50-day clock and typhoon schedule.
- Siren, wind, rain, rising and falling flood, eye, landslides, flooded caves, and damage to houses.
- Rain and floods wetting houses, the two droughts and their warning, and fire.

**Done when:** a sped-up match runs all 9 typhoons in the right order, and every signal and rain length
gives the flood depth and wind effect in the design. Both droughts come on their days, and a bucket can
stop a fire.

### Phase 6: Survival and match end (Owner)

- Health, hunger, warmth, day and night, being knocked down, and one life.
- Winning, losing, and watching after being out.
- End run: leaving for good, with the money kept. Phase 7 saves the money.

**Done when:** every cause of damage works, a player can be helped up, a player who dies is out, and a
sped-up match ends in a win and in a loss.

### Phase 7: Money, shop, classes (Owner)

- Typhoon payouts, win bonus, sari-sari store, gear, radio forecast, saved money.
- All 7 classes, bought with saved money or Robux, and picked in the lobby.

**Done when:** payouts match the design, leaving or disconnecting never loses or repeats money, and each
class bonus works in a match.

### Phase 8: Polish (Brother)

- Sounds, first 5 days of tips, touch controls, lighter effects on weak phones.

**Done when:** a new player on a phone can finish the first 5 days without help from anyone.

### Test and launch (Both)

- Test with a few friends, then 10 players, then 40. Fix what breaks and adjust the numbers.
- Open the 10 and 20 queues at launch.

## How the phases connect

These are the only ways one island system uses another. Names and types are fixed so both of you can build
at the same time. To change one, both of you agree first, and the change goes to `main` by itself before
any code that needs it.

Each system is a server module in `src/island/server/<System>`. The same list lives in code as
`src/shared/Contracts.luau`, and `lune run check` fails when a system stops matching it, so change both
together. Every system also has `start()`. `Signal<T>` is a small event helper with `connect` and `fire`.

```lua
type Area = "Low" | "Hills" | "Bundok"
type RainLength = "Short" | "Normal" | "Long"
type TyphoonInfo = { number: number, signal: number, rain: RainLength }
type DamageCause = "Drowning" | "Wind" | "Collapse" | "Landslide" | "Fall" | "Cold" | "Hunger"
	| "Fire"
type BonusId = "BuildCost" | "RepairSpeed" | "MiningYield" | "SwimSpeed" | "Breath" | "WaterWarmth"
	| "ClimbSpeed" | "WindResist" | "HealAmount" | "ForecastLead"

-- Phase 1: Match (Owner)
Match.getPlayers(): { Player }                   -- players here now
Match.getTeam(userId: number): { number }        -- teammates' user ids, including this one
Match.getClassId(userId: number): string         -- "Survivor" until Phase 7
Match.isAway(userId: number): boolean            -- left, but can still rejoin
Match.setCanAct(userId: number, canAct: boolean) -- Survival turns it off while knocked down or out
Match.canAct(userId: number): boolean            -- ask before letting a player gather, craft or build
Match.getBeach(userId: number): CFrame           -- this player's own place on the beach
Match.spawn(userId: number, at: CFrame)          -- a new character there. Survival decides when
Match.retire(userId: number)                     -- to the lobby for good, without a Rejoin
Match.finish(winners: { number })                -- ends the match and sends everyone to the lobby
Match.playerJoined: Signal<Player>               -- first arrival and every rejoin
Match.playerAway: Signal<number>                 -- user id

-- Phase 2: Island (Brother)
Island.getArea(position: Vector3): Area
Island.getSpawnPoints(): { CFrame }
Island.getResourceSpots(kind: string): { CFrame }
Island.getLandslideAreas(): { BasePart }
Island.getShopSpot(): CFrame                     -- where Phase 7 puts the sari-sari store
Island.isInCave(position: Vector3): boolean
Island.canBuildAt(position: Vector3): boolean    -- false at spawns, the shop, the siren tower and the iron cave
Island.isLandslideRisk(position: Vector3): boolean -- the marked areas, and the slope below the hills
Island.canShopSell(): boolean                    -- false from the siren until the merchant is back

-- Phase 3: Inventory (Brother)
Inventory.give(userId: number, itemId: string, amount: number): number   -- how many fit
Inventory.take(userId: number, itemId: string, amount: number): boolean  -- all or nothing
Inventory.count(userId: number, itemId: string): number
Inventory.clearCarried(userId: number)           -- resources and food only; keeps tools and gear
Inventory.getFires(): { Model }                  -- lit campfires; Typhoon puts one out by destroying it
Inventory.itemUsed: Signal<{ userId: number, itemId: string }>

-- Phase 4: Building (Owner)
Building.getPieces(): { Model }                  -- every standing piece
Building.damage(piece: Model, amount: number, cause: DamageCause)
Building.setWet(piece: Model, isWet: boolean)    -- bato, yero and the storage box ignore it
Building.getTouching(piece: Model): { Model }    -- same house only
Building.isIndoors(position: Vector3): boolean
Building.getHome(userId: number): CFrame?        -- nil if no house stands
Building.pieceFell: Signal<Model>                -- lost its support, about to fall
Building.repairedForOthers: Signal<number>       -- user id of who finished a repair of another team's house

-- Phase 5: Typhoon (Brother)
Typhoon.getDay(): number                         -- 1 to 50
Typhoon.getDayShare(): number                    -- how much of this day is over, 0 to 1
Typhoon.isActive(): boolean
Typhoon.getWaterDepth(position: Vector3): number -- how far this exact point is under the flood, 0 above it
Typhoon.getWind(position: Vector3): number       -- signal strength felt here, 0 to 5
Typhoon.getNext(): (TyphoonInfo?, number)        -- next typhoon and seconds until it starts
Typhoon.getNextDrought(): (number?, number)      -- its number and the seconds until it starts
Typhoon.siren: Signal<TyphoonInfo>
Typhoon.started: Signal<TyphoonInfo>
Typhoon.ended: Signal<TyphoonInfo>
Typhoon.floodGone: Signal<TyphoonInfo>
Typhoon.droughtStarted: Signal<number>           -- the drought's number, 1 or 2
Typhoon.droughtEnded: Signal<number>
Typhoon.landslideHit: Signal<number>             -- user id, once for each player caught in a landslide
Typhoon.moneyFound: Signal<{ userId, amount }>   -- money that the flood left on the beach

-- Phase 6: Survival (Owner)
Survival.damage(userId: number, amount: number, cause: DamageCause)
Survival.heal(userId: number, amount: number)
Survival.isAlive(userId: number): boolean        -- false once they are out
Survival.isOut(userId: number): boolean          -- died or ended their run
Survival.died: Signal<number>
Survival.runOver: Signal<{ userId: number, won: boolean }>   -- once per player: out, ended their run, or match over
Survival.helpedUp: Signal<{ helper: number, helped: number }>   -- someone got a knocked-down player up

-- Phase 7: Money and Classes (Owner)
Money.getBalance(userId: number): number
Money.spend(userId: number, amount: number): boolean
Classes.getBonus(userId: number, bonus: BonusId): number   -- multiplier, 1 when there is no bonus
```

Every piece from `Building.getPieces` has these attributes to read, not write: `Kind`, `Material`,
`HouseId`, `Storey`, `Health`, `MaxHealth`, `Wet` and `Braced`.

Who does what where two phases meet:

- **Typhoon** decides damage to houses and calls `Building.damage`. **Building** decides what then falls.
- **Typhoon** reports wind and water depth. **Survival** decides how much they hurt players. **Typhoon**
  pushes players with wind and water.
- **Survival** owns match end. It calls `Match.finish` after the last `Typhoon.ended`, or when nobody is
  left. **Money** pays each typhoon to players who are alive and not away.
- **Typhoon** fires `ended` with `number = 9` for the last typhoon, and **Survival** ends the match 3 seconds later.
- **`Typhoon.getWaterDepth`** covers only the flood. **Survival** asks at a player's knees and head, and looks for
  the river and sea itself.
- **Typhoon** fires `landslideHit` when a landslide catches a player. **Survival** takes the health.
- **Typhoon** fires `moneyFound` when a player opens a crate or treasure with money in it. **Money** adds it.
- **Building** fires `repairedForOthers` and **Survival** fires `helpedUp`. **Money** pays the helper, up to a limit.
- **Survival** sets `Lighting.ClockTime`, `Brightness` and `Ambient`. **Typhoon** uses `Atmosphere`, `Clouds` and
  color effects for dark clouds and rain, so the two don't fight.
- **Survival** decides when players spawn, with `Match.spawn`.
- Phases 3 to 6 call `Classes.getBonus` wherever a class bonus applies, so Phase 7 only fills in the values.
