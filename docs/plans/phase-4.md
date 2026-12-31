# Phase 4 build plan: Building

Status: done, merged on 2026-12-25. Approved by the owner on 2026-12-25. What changed while building is at the
end, under "Changes from this plan".

**Goal:** a team can build, upgrade, repair and lock a house together, unsupported pieces fall, and nobody
else can change it or take from it.

**How:** every house has its own grid. All rules about the grid, support, rooms, health and costs are plain
math in `src/shared/Building`, so they get automated tests. The server checks every request with them, and
the client uses the same math for its preview.

**Design:** [Phase 4 and "Wet, dry and drought"](../superpowers/specs/2026-12-24-baguio-survival-design.md).
Item names and gathering speeds come from the [Phase 3 plan](phase-3.md). Choices the design doesn't settle
are marked **(call)**. All numbers are starting values to tune in playtests.

**Rules for every task**

- The standards in [CLAUDE.md](../../CLAUDE.md) apply. Tests for the rules come first.
- Limit of 150 pieces per player. Teams share theirs, so a full match has up to 6,000.
- No loop, script or connection per piece.
- The client never sends a price, an amount of health, or whether something is allowed.

## How it plays

1. **Build** in the top bar opens a row of pieces with their costs. A see-through preview follows the
   player's aim: green fits, red doesn't and says why.
2. The first piece is a floor on the ground or a post. It sets where the house is, which way it faces, and
   how high it sits: on the ground, or 4, 8, 12 or 16 studs up. It turns in steps of 15 degrees.
3. Everything after that snaps to the house.
4. With a **martilyo**, aiming at a piece shows its health, with Repair, Upgrade and Take down.
5. A **baul** (storage box) on a floor keeps what the team can't carry.

## Choices for the owner to check

1. **One house per team at a time (call).** To move, take the old one down first and get part of it back.
2. **Up to 3 storeys (call),** plus the posts under them.
3. **Every piece starts at the weakest material** and is upgraded one step at a time (call).
4. **Taking down gives back half** of what the piece cost, less if it's damaged (call).
5. **Wet pieces are 25% weaker only while wet.** Health is kept as a share of the maximum: a kahoy wall at
   80 of 100 becomes 60 of 75 in the rain, and 80 of 100 again when dry. Phase 5 picks wind damage with
   the wet numbers in mind, so rain isn't an extra penalty.
6. **Slopes can be built on, but long rain can bring a landslide (the owner's decision).** The slope between
   low ground and the hills has weak wind and little flood, so without a danger of its own it would be the
   best place on the island. The preview turns yellow there and says "Landslide risk". The details are
   under "Agreed with the brother".
7. **Doors open only for the team unless unlocked.** From the inside, anyone can open them, so a stranger
   can't be locked in (call).
8. **If a house falls, its baul drops to the ground and keeps everything.** If the baul itself is destroyed,
   what's inside is lost (call).

## Sizes

| Thing | Size |
| --- | --- |
| Grid square | 8 x 8 studs |
| Storey | 10 studs: a 1-stud floor and a 9-stud wall |
| Roof | Rises 4 studs, or flat |
| Low house, no posts | 14 studs to the top of the roof: the deepest flood just covers it |
| Tallest posts | Floor 16 studs up, with its underside 1 stud above the deepest flood |
| Longest single post | 18 studs, which limits building on steep ground |
| Gap to another team's house | 12 studs (call) |
| Reach | 24 studs from the player |

## Pieces and costs

| Piece | Cost | Stands on |
| --- | --- | --- |
| Post | 4 kahoy | The ground, or a floor |
| Floor | 8 kahoy | The ground, or 2 posts or walls below it, or a standing floor next to it |
| Wall, window | 8 kahoy | A floor beside it |
| Door | 10 kahoy | A floor beside it |
| Stairs | 8 kahoy | A floor. On the outer edge of a raised house it is a ladder down to the ground |
| Roof | 10 kogon, 2 kahoy | 2 posts or walls below it, or a standing roof next to it |
| Baul | 15 kahoy | A floor. Holds 400, one per team member |

A floor or roof held up only by its neighbor can't hold up another one, so they reach 1 square past
their support.

| Material | For | Health | Upgrade cost | One repair hit (20% back) |
| --- | --- | --- | --- | --- |
| Kahoy | All but roofs | 100 | | 1 kahoy |
| Kahoy with pako | All but roofs | 200 | 4 pako | 1 kahoy |
| Bato | All but roofs | 400 | 12 bato, 2 pako | 2 bato |
| Kogon | Roofs | 40 | | 1 kogon |
| Yero | Roofs | 150 | 2 yero, 2 pako | 1 pako |
| Baul | Baul only | 300 | | 1 kahoy |

- A house of 2 squares on posts, with a door and ladder, costs **102 kahoy and 20 kogon**. That is under 2
  minutes of cutting, inside the 100 or so the Phase 3 plan asks for. Straight on the ground it's 70 kahoy.
- Making that whole house bato and yero takes about 27 iron and 180 bato. A solo player gets roughly 130 iron
  in a match, so nobody can max out a 150-piece house alone.
- One repair hit takes 1 second. The Karpintero bonuses, `BuildCost` and `RepairSpeed`, multiply the cost and
  that second. Costs are rounded, and never go below 1.

## Agreed with the brother

Agreed by both on 2026-12-25 and added to `Contracts.luau`, with empty stand-ins for now. The brother also
asked for the two drought events.

```lua
type DamageCause = ... | "Fire"

Building.setWet(piece: Model, isWet: boolean)        -- Typhoon calls it; bato, yero and baul ignore it
Building.getTouching(piece: Model): { Model }        -- same house only, so fire can't reach another team
Building.pieceFell: Signal<Model>                    -- Survival uses it to hurt players underneath

Match.setCanAct(userId: number, canAct: boolean)     -- Survival turns it off while knocked down or dead
Match.canAct(userId: number): boolean                -- Inventory and Building both ask this

Inventory.getFires(): { Model }                      -- as the Phase 3 plan asks

Island.isLandslideRisk(position: Vector3): boolean   -- the marked areas, and the slope below the hills

Typhoon.droughtStarted: Signal<number>               -- the drought's number, 1 or 2
Typhoon.droughtEnded: Signal<number>
```

- `Match.setCanAct` replaces the `Inventory.setCanAct` in the Phase 3 plan. Knocked-down players shouldn't
  build either, and this way there's one switch instead of two.
- **Typhoon reads these attributes on each piece:** `Kind`, `Material`, `HouseId`, `Storey`, `Health`,
  `MaxHealth` and `Wet`. It never writes them.
- **Landslides on the slope below the hills** add to the design's rule, which covered only the six marked
  areas. Numbers are **(call)**:
  - It covers ground steeper than 20 degrees between the flat low ground and the top of that slope. The rest
    of the hills and bundok keep their marked areas only.
  - In a typhoon with long rain, each house standing there has a 50% chance of a landslide, after the same
    10-second rumble. It destroys the pieces on the slope, and whatever they held up falls.
  - Three typhoons per match have long rain, so a house that stays there for the whole match has about a
    7 in 8 chance of being hit.
  - The slope gets the brown soil and warning signs of the other areas, because dangers must be marked.
  - Phase 2 marks it and answers `isLandslideRisk`. Phase 5 makes it happen. Phase 4 only shows the warning.
- **Phase 5 decides damage.** Taller houses are hit harder by using the piece's height above the ground.

## Files

Files marked * don't touch Roblox objects and get automated tests.

| File | Job |
| --- | --- |
| `src/shared/Config/Building.luau` * | Every number above |
| `src/shared/Building/Grid.luau` * | Where pieces go, and snapping |
| `src/shared/Building/Aiming.luau` * | Which place the player means when they point at something |
| `src/shared/Building/Support.luau` * | Which pieces stand and which fall |
| `src/shared/Building/Rooms.luau` * | Which squares are indoors |
| `src/shared/Building/Health.luau` * | Damage, wet and repair |
| `src/shared/Building/Costs.luau` * | Costs, bonuses and what taking down gives back |
| `src/shared/Building/Storage.luau` * | What's in a baul |
| `src/shared/Building/Touching.luau` * | Which pieces touch, for fire |
| `src/shared/Building/PieceModels.luau` | What each piece looks like |
| `src/shared/Building/Site.luau` | Whether a piece may go somewhere: ground, distance, things in the way |
| `src/shared/Building/Messages.luau` | What the server and screens send each other |
| `src/island/server/Building/init.luau` | The agreed functions, and starting everything |
| `.../Building/Houses.luau`, `Falling.luau` | All houses: adding, removing, falling |
| `.../Building/Homes.luau`, `Team.luau` | Who is indoors and where home is; whose house is whose |
| `.../Building/Placement.luau`, `Payment.luau` | Placing a piece, and paying for it |
| `.../Building/Hammer.luau`, `Doors.luau`, `Bauls.luau` | Repair, upgrade, take down; locking; putting in and taking out |
| `.../Building/Requests.luau` | The only place that listens to clients. Checks every value |
| `.../Building/DebugTools.luau` | The test buttons, only while `Debug.enabled` is on |
| `src/island/client/Building/` | `init` (start), `Aim`, `OwnHouse`, `Preview`, `BuildScreen`, `HammerScreen`, `BaulScreen`, `TestButtons` |

## Task 1: Grid

`Config/Building.luau`, `Grid.luau`, `tests/Grid.spec.luau`

```lua
type Kind = "Post" | "Floor" | "Wall" | "Window" | "Door" | "Stairs" | "Roof" | "Baul"
type Side = "X" | "Z"                                -- the edge on the low-x or low-z side of a square
type Slot = { kind: Kind, x: number, z: number, storey: number, side: Side?, turn: number? }
type HousePlace = { x: number, y: number, z: number, turn: number }   -- y is the top of the first floor

Grid.key(slot: Slot): string                         -- pieces with the same key can't both exist
Grid.isValid(slot: Slot): boolean                    -- whole numbers, in range, right storey for its kind
Grid.toWorld(house: HousePlace, slot: Slot): HousePlace                -- middle of the piece
Grid.nearest(house: HousePlace, kind: Kind, x: number, y: number, z: number, turn: number): Slot
Grid.neighbors(slot: Slot): { string }               -- keys of slots it can touch
```

Posts use the low corner of their square. Storey 0 is under the house and only takes posts and the ladder.
Storeys 1 to 3 are the rooms.

Tests: a wall, window and door on one edge share a key; the east edge of square 0 is the west edge of
square 1; `nearest` of `toWorld` gives the same slot for every kind, also in a house turned 45 degrees; NaN,
0.5, storey 4 and a wall on storey 0 are invalid; stairs block the floor right above them.

## Task 2: Support and rooms

`Support.luau`, `Rooms.luau` and a spec for each

```lua
type Pieces = { [string]: Slot }                     -- by Grid.key
Support.standing(pieces: Pieces, onGround: { [string]: boolean }): { [string]: boolean }
Rooms.indoors(pieces: Pieces): { [string]: boolean } -- keys like "x:z:storey"
```

A square is indoors when a roof or floor covers it, and walls, windows or doors close off every way from it
to a square that isn't covered. An open door still counts, so opening it doesn't freeze anyone. Stairs join
their square to the one above, so both are indoors or neither is.

Tests for support:

- removing 1 of 4 corner posts keeps a floor; with only 1 left it falls, and its walls and roof with it
- a floor 1 square past its support stands; one 2 squares past doesn't
- a floor on the ground needs no posts
- two floors that only hold up each other both fall
- removing a wall on storey 1 drops the storey 2 floor only if fewer than 2 supports are left

Tests for rooms: a closed room is indoors; without its roof, or with one wall missing, it isn't; two joined
squares are both indoors, and both outdoors when either has a gap; storey 2 can be indoors while storey 1
is open; a gap on storey 2 makes the stairs square below it outdoors too.

## Task 3: Health, costs and storage

`Health.luau`, `Costs.luau`, `Storage.luau` and a spec for each. Health is a share from 0 to 1.

```lua
Health.max(material: Material, isWet: boolean): number
Health.damage(share: number, amount: number, material: Material, isWet: boolean): number
Health.repair(share: number): number

Costs.toBuild(kind: Kind, bonus: number): { [string]: number }
Costs.toUpgrade(material: Material, bonus: number): { [string]: number }?   -- nil when it's the best
Costs.toRepair(material: Material): { [string]: number }
Costs.refund(kind: Kind, material: Material, share: number): { [string]: number }

Storage.new(limit: number): Storage                  -- put, take, count, space, contents
```

Tests: wet kahoy is 75 and wet bato still 400; 15 damage on full wet kahoy leaves 0.8, which is 80 when dry;
repair stops at 1; a wall costs 7 kahoy with a 0.85 bonus; taking down a full kahoy wall gives 4 and one at
half health gives 2; the 2-square house above costs exactly 102 kahoy and 20 kogon; a baul with 390 inside
takes 10 of 25; taking more than it has takes nothing; tools are refused.

## Task 4: Houses on the server

`Houses.luau`, `PieceModels.luau`, `init.luau`

- Houses are kept by team, using the lowest user id in `Match.getTeam`, so rejoining changes nothing.
- One loop, 5 times a second, looks only at houses that changed. It works out what stands, and drops the
  rest: `pieceFell` fires, the piece falls and is removed after 3 seconds. At most 60 fall at once. More
  than that vanish right away.
- `isIndoors` finds the house and square, then looks in the saved result of `Rooms`.
- `getHome` gives an indoor square if there is one, otherwise any standing floor, otherwise nil.
- At most 2 parts per piece on average, all anchored.

Studio test: a debug button builds a house, then removes a post. The right part falls, and Output shows the
functions' answers where the player stands.

## Task 5: Placing

`Placement.luau`, `Requests.luau`, `Preview`, `BuildScreen`

The client sends the kind and slot, or a spot and height for a first piece. The server checks, in this order:

| Check | Message when it fails |
| --- | --- |
| Known kind, valid slot, not too many requests, `Match.canAct` | None |
| Within 24 studs | Too far away |
| The team's piece limit, one house, one baul per member | You've reached the limit |
| The slot is free, and the piece would stand | Needs support. For a floor or roof: Needs 2 posts or walls under it |
| `Island.canBuildAt` at its middle and corners, 12 studs from other houses | You can't build here |
| The real ground isn't above the floor, and no post is over 18 studs | The ground is in the way / Too high |
| No tree, rock or player in the way, and no stranger in a square it touches | Something is in the way |
| `Inventory.take` for every material, or none at all | You need 8 kahoy |

- Everything from the first check to placing happens with no waiting in between. Two teammates who place in
  the same slot at once can't both pay.
- On ground where `Island.isLandslideRisk` is true, the piece is allowed and the preview turns yellow.
- On a phone: aim with the middle of the screen, with big Place, Turn, Higher and Close buttons.
- Test items come from a button that exists only while `Debug.enabled` is true. The server checks that too.

## Task 6: Martilyo, doors and baul

`HammerScreen`, `Doors.luau`, `Bauls.luau`, `BaulScreen`

- Repair, Upgrade and Take down need `Martilyo` in the bag, the same team, and reach. Repair is held down.
- What taking down gives back goes into the bag. What doesn't fit goes into a baul, and the rest is lost.
- Doors use a prompt. The team gets a second one for Lock and Unlock.
- Only the team can open a baul. Moving items takes from one side and gives to the other in one step. If the
  bag has room for only 3 of 10, 7 stay in the baul.

## Task 7: Full check

- **Fake requests:** a debug button sends about 20 bad ones: too far, NaN, storey 99, another team's piece,
  a huge amount, no materials. Nothing may change.
- **6,000 pieces:** a debug button builds them as 40 houses, damages them all, and prints how long it took.
  Aim for under 5 milliseconds for each update of the loop, and 30 frames per second on a phone.
- Studio with 2 players on one team, then on two teams, then the published game and a real phone.

## Checking "Done when"

| Done when | How we check it |
| --- | --- |
| Build, upgrade, repair and lock together | Two teammates finish a 2-square house, make it bato, and lock it |
| Unsupported pieces fall | Tests from Task 2, then remove posts in Studio with someone upstairs and a full baul |
| Nobody else can change or take anything | A second team tries every button on it, then the fake requests |

## Easy to miss

Each of these has a check in the task named.

1. Two teammates place or upgrade the same piece at once: only one pays (Task 5).
2. The bag is full when taking items out: nothing disappears (Tasks 3 and 6).
3. A post under a full baul breaks: the baul lands on the ground with everything in it (Task 7).
4. A stranger is inside when the walls go up: they can always get out (Tasks 5 and 6).
5. A builder leaves and rejoins: the house, limit and baul are still theirs (Task 4, in the published game).

## Not included

Wind, flood, rain and fire (Phase 5), being hurt by falling pieces (Phase 6), paint and other decorations
(not decided in the design), and furniture besides the baul.

## Risks

- **Phase 3 is built at the same time.** Until it merges, the stand-in `Inventory` holds the test items. The
  item names must match its plan. A test compares them once `Config/Resources.luau` exists.
- **Real ground is a bit uneven,** so floors on the ground need a small allowance: up to 2 studs of air under
  the middle.
- **Phones:** if 6,000 pieces are too slow, first use fewer parts for windows and stairs.

## Changes from this plan

1. **The preview and the server share one set of placing rules** (`Site`), so green always means the same.
2. **Nobody can be walled in.** The last wall around anyone, the builder too, is refused until there is a door. The
   plan only said "no stranger in a square it touches", which would let a stranger stop a team by standing there.
3. **A post on an edge also holds the next square.** That makes a floor stand on any 2 of its 4 corners.
4. **Stairs and ladders keep their opening free,** so a floor can't close it later.
5. **A baul on the ground** can still be opened, still counts for the limit, and disappears once it's empty. A
   baul must be empty before it can be taken down.
6. **The update loop** runs 10 times a second and stops after 4 milliseconds. The rest waits for the next round.
7. `Grid.neighbors` became `Touching.touches(a, b)`.

## Changed on 2026-12-26: the brace

From the [50 days plan](fifty-days.md). Asked for by the owner.

- The martilyo puts one `Brace` on a piece of kahoy with pako, bato or yero. Not on the baul. For weaker material the
  button says what the piece needs first.
- It makes the wind hurt the piece less: `wind.braced` in `Config/Typhoon`, now 0.4 of the damage. Flood, fire,
  landslides and lost support ignore it. The screen never says which wind a piece can take.
- The piece gets the attribute `Braced` and two thin steel straps. Both stay through repairs and upgrades, and are gone
  with the piece.
- It costs one brace, without a bonus. Taking down gives back half of everything, rounded down, so **one brace gives
  nothing back**.
- `Building/Brace.luau` has the rule, for the server and the screen. Costs now show the names of items, not their ids.
- Checked with automated tests and the server code outside Studio. **Not yet in Studio:** the look of the straps, the
  button on a phone, and braced houses in a real Signal No. 5.

## Tested so far

- The automated tests: every rule in Tasks 1 to 3.
- The server and preview code in a simulated Roblox, outside Studio: a whole house from first post to roof,
  falling, repair, upgrades, locks, the baul, bad requests and 6,000 pieces.
- Studio: the owner went through the test list on 2026-12-25 and reported that it all works. The list covered
  building, repairing, falling, the baul, 40 big houses, two teams, one team, and a phone.
- **Not yet:** the published game, including leaving and rejoining (number 5 under "Easy to miss").
