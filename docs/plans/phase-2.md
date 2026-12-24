# Phase 2 build plan: Island

Status: waiting for the brother's OK. Coding starts after that OK and after the foundation is merged.

Follows "Phase 2: Island" in [the design](../superpowers/specs/2026-12-24-baguio-survival-design.md) and
the `Island` functions in [PHASES.md](../PHASES.md). Choices the design doesn't settle are marked
**(call)**.

![Draft map of the island](phase-2-map.png)

The map comes from a quick draft of the height rules below, not from Roblox. In that draft, land is 51% low
ground, 38% hills and 11% bundok, and the island is 1,556 studs wide. The final coast and slopes will
differ a little.

## What gets built

- One fixed island made by code when the server starts. Only the resource spots change each match.
- The river, waterfall, iron cave, terraces, strawberry field, view deck, three ruins and marked landslide
  areas.
- All seven `Island` functions, with the names and types already agreed.
- Light fog that thickens as the camera goes up the bundok.

**Not in this phase:** trees, rocks and plants you can gather (Phase 3), flood, wind and landslides
happening (Phase 5), the store itself (Phase 7). Until Phase 3 the forest and fields have no plants, only
test markers that show where they will go.

## Heights

Roblox terrain is made of 4-stud blocks. X is east, Z is south, and the sea surface is Y = 0.

| Thing | Height (Y) | Why |
| --- | --- | --- |
| River bed and sea floor | -5 and lower | Deep enough to swim |
| Beach spawns | About 3 | |
| Low ground | 6, give or take 0.5 | Flat, so an ankle-deep flood covers it evenly |
| Highest flood surface | 20 | 14 studs deep on low ground **(call)** |
| Hills start | Above 21 | Always above the deepest flood |
| Bundok starts | 90 | |
| Peak | About 240 | |

**No safe strip.** Ground above the flood that still had weak low-ground wind would be a free safe place.
So the area is decided by ground height alone, and the hills begin 1 stud above the highest flood. That
1-stud strip is on a slope of 30 degrees or more, only about 2 studs wide. A test checks this for the whole
island.

**Area is about the ground, not the player.** `getArea` uses the ground height under the position, so a tall
house on posts in the low ground still counts as `Low`, and the inside of the iron cave counts as `Bundok`.
The sea counts as `Low`.

## Places

Centers in studs as X, Z. They can move a little while building.

| Place | Center | Area | Notes |
| --- | --- | --- | --- |
| Waterfall | 250, 190 | Edge of hills | Falls about 45 studs into the river's pool |
| River | Waterfall to 200, 790 | Low | About 25 studs wide, open to the sea |
| Pine forest | -380, -100 | Hills | About 170 studs in radius |
| Rice terraces | -230, 230 | Hills | 5-stud steps |
| Strawberry field | -350, 480 | Low | About 70 studs in radius |
| Shop spot | 0, 520 | Low | |
| Iron cave | Entrance -215, -160 | Bundok | A tunnel and two rooms, one way in |
| View deck | 200, -310 | Edge of bundok | No roof or walls |
| Ruins | -560, 150 / 480, 380 / 150, -560 | Low, low, hills | Broken walls, no roof |
| Landslide areas | Six, 80 x 80 each | Four hills, two bundok | Bare brown soil and warning signs |
| Spawns | 20 groups around the beach | Low | 5 places per group, groups over 200 studs apart |

## Files

The foundation step decides where tests go. Everything else is here.

| File | Job |
| --- | --- |
| `src/shared/Config/Island.luau` | All numbers: heights, places, sizes, spot counts, fog |
| `src/island/server/Island/init.luau` | The seven public functions, and starting the build |
| `.../Island/Shape.luau` * | `heightAt(x, z)`: ground height anywhere |
| `.../Island/Zones.luau` * | `areaAt`, `isInCave`, `canBuildAt` |
| `.../Island/Surface.luau` * | `materialAt(x, z)`: sand, grass, rock, mud |
| `.../Island/Spawns.luau` * | The 100 spawn places |
| `.../Island/ResourceSpots.luau` * | Shuffled spots for each resource from a match seed |
| `.../Island/TerrainWriter.luau` | Writes the ground, water and cave into Terrain |
| `.../Island/Landmarks/*.luau` | One file each: `ViewDeck`, `Ruins`, `Waterfall`, `LandslideAreas` |
| `src/island/client/Island/Fog.luau` | Mountain fog by camera height |

Files marked * are plain math on numbers and don't touch Roblox objects, so they get automated tests.

## How each function works

| Function | Behavior |
| --- | --- |
| `getArea(position)` | From ground height: 21 or less is `Low`, 90 or more is `Bundok`, the rest is `Hills` |
| `getSpawnPoints()` | 100 places. Each block of 5 in the list is one group, so a team takes one block |
| `getResourceSpots(kind)` | All spots for that kind, already shuffled for this match |
| `getLandslideAreas()` | Six invisible boxes that nothing collides with, tall enough to cover a house |
| `getShopSpot()` | Position on the ground, facing the river |
| `isInCave(position)` | True inside the tunnel or a room |
| `canBuildAt(position)` | False within 20 studs of a spawn group's center, 30 of the shop, in or within 15 of the cave, and where the ground is under water on a calm day **(call: river and sea)** |

- **Waiting:** every function waits until the island is built. Whoever places players calls
  `getSpawnPoints()` first, so nobody falls through missing ground. If building fails, the functions raise an
  error instead of waiting forever.
- **Resource kinds:** `Kahoy`, `Bato`, `Iron`, `Kogon`, `Strawberry`, `Kamote`, `Fish`. An unknown kind raises
  an error, so a typo is noticed.
- **More players, more resources:** the list always has enough for 40 players. Phase 3 uses the first part of
  it, based on how many are playing. The number of players isn't known when the island is built.

Starting spot counts for 40 players **(call)**, to tune in Phase 3:

| Kind | Spots | Where |
| --- | --- | --- |
| Kahoy | 600 | 65% pine forest, 35% low ground |
| Bato | 240 | Hills |
| Iron | 40 | Iron cave |
| Kogon | 300 | Low ground |
| Strawberry | 60 | Strawberry field |
| Kamote | 80 | Low ground |
| Fish | 30 | River and shallow sea |

Spots keep a minimum distance from each other, and stay off spawns, the shop, landmarks and very steep
ground.

## Order of work

Each step is one or more commits that work on their own.

1. **Config, `Shape`, `Zones`.** Test: area shares, highest flood against hills, no flat dry strip, every
   place in its right area.
2. **`TerrainWriter`: ground and water.** Written in chunks with pauses, because Roblox limits one write to
   4,194,304 blocks and a long loop freezes the server. Test: walk it in Studio; time the build, aiming for
   under 15 seconds.
3. **Cave.** Carved while writing the ground. Test: walk every part, `isInCave` right inside and outside.
4. **`Surface` and landmarks.** Test: look at each one, and stand in the ruins and deck to confirm no real
   shelter.
5. **`Spawns` and `canBuildAt`.** Test: 100 spots on dry sand, groups together, blocked areas correct.
6. **`ResourceSpots`.** Test: same seed gives the same spots, different seeds differ, all spots are in the
   right area.
7. **Landslide areas.** Test: six boxes on the marked slopes.
8. **Fog, then phone check.** Fix slow parts.
9. **Full check** against the table below, then set the status and ask before merging.

## Checking "Done when"

| Done when | How we check it |
| --- | --- |
| Walked in about 100 seconds | Time a walk across at normal speed, beach to beach: along the flat, and over the hills |
| Every area lookup is right | Automated tests, plus a Studio-only readout of area, height, cave and can-build while walking |
| Hills stay above the deepest flood | Automated test on the height rules, then a test sheet of water at Y = 20 in Studio, because the real ground is slightly smoothed |
| Runs smoothly on a phone | The Studio phone view first, then a real phone in a published test place. Goal is 30 frames per second or better **(call)** |

Studio's phone view doesn't show real phone speed, so the last check needs an actual phone.

## Keeping it light

- Under 1,000 landmark parts in total, all anchored **(call)**.
- No loops running on the server once the island is built.
- Streaming stays on, so phones load only what is near. If it's still slow, lower the loading distance from
  Roblox's default of 1,024 studs.

## Needed from the owner

1. **Foundation:** turn on `StreamingEnabled` for the island place in its Rojo project file, since scripts
   can't change it. Also turn off automatic character spawning there, so players appear only after the island
   is built.
2. **Phases 1 and 6:** place players with `getSpawnPoints()`. Give each team one block of 5, then fill the
   remaining places with solo players.
3. **Phase 4:** the tallest posts must lift a floor more than 14 studs above low ground, and a low house's
   roof should be about 14 studs high or less. If building needs another size, agree on it before step 1.

No agreed function changes its name or types.

## Risks

- **Build time:** the 15-second goal is a guess until step 2 measures it. If it's slow, skip empty air and
  shrink the sea around the island.
- **Smoothing:** Roblox rounds off ground edges, so the real 1-stud strip may be a bit wider than the math
  says. Step 2 checks it early. The fix is a steeper bank.
- **Hills are mostly gentle** in the draft (about three quarters is under 15 degrees). If building there feels
  too easy, add rougher ground.
