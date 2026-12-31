# Phase 2 build plan: Island

Status: done. Merged into `main` on 2026-12-25.

Follows "Phase 2: Island" in [the design](../superpowers/specs/2026-12-24-baguio-survival-design.md) and
the `Island` functions in [PHASES.md](../PHASES.md). Choices the design doesn't settle are marked
**(call)**.

![Draft map of the island](phase-2-map.png)

The map is drawn from the game's own height code. Land is 51% low ground, 39% hills and 10% bundok. Real
Roblox terrain is a little smoother.

**Size:** about 2,340 studs across, 1.5 times the first design's 1,600, so walking across takes about 145
seconds. The brother asked for it after seeing the island in Studio, and told us the owner agreed.

## What gets built

- One fixed island made by code when the server starts. Only the resource spots change each match.
- The river, waterfall, iron cave, terraces, strawberry field, three ruins and marked landslide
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
| Sea floor | -5 and lower | Deep enough to swim |
| River bed | -12 in the middle, -1.5 beside the banks | The brother wanted it deep and getting shallow. About -6 in the middle at the sea |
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
| Waterfall | 375, 285 | Edge of hills | Falls about 68 studs from a stream on the hill into the river's pool |
| River | Waterfall to 300, 1185 | Low | About 25 studs wide, open to the sea |
| Pine forest | -570, -150 | Hills | About 250 studs in radius |
| Rice terraces | -271, 383 | Hills | 8-stud steps, about 630 studs along the hillside, with three dirt paths up |
| Strawberry field | -525, 720 | Low | About 90 studs in radius |
| Shop spot | 0, 780 | Low | |
| Iron cave | Entrance -330, -240 | Bundok | A tunnel and two rooms, one way in. A flat yard, wooden frame, sign without a name and dirt path show the entrance. No lamps, only stones that glow a little. Behind the last room is a tunnel "under construction" that nobody can enter |
| Ruins | -840, 225 / 720, 570 / 90, -750 | Low, low, hills | Broken walls, no roof |
| Landslide areas | Six, 80 x 80 each | Four hills, two bundok | Look like the ground around them, with no signs, because the brother wants landslides to be a surprise. The rumble before one is the warning |
| Landslide slope | All around the hills, 6.5 to 26 high | Low, edge of hills | Can be built on. Looks like the ground around it. The building preview still turns yellow there |
| Spawns | 20 groups around the beach | Low | 5 places per group, groups over 300 studs apart |

## Files

| File | Job |
| --- | --- |
| `src/shared/Config/Island.luau` | All numbers: heights, places, sizes, spot counts, fog, Studio helpers |
| `src/shared/Island/Shape.luau` | Ground height and slope anywhere |
| `src/shared/Island/Cave.luau` | The shape of the iron cave |
| `src/shared/Island/CaveStones.luau`, `.../Landmarks/CaveInside.luau` | The glowing stones, and the closed tunnel |
| `src/shared/Island/Zones.luau` | Areas, and where building is allowed |
| `src/shared/Island/Landslides.luau` | Where the landslide risk is |
| `src/shared/Island/Surface.luau` | Sand, grass, slate, soil |
| `src/shared/Island/Spawns.luau` | The 100 spawn places |
| `src/shared/Island/ResourceSpots.luau` | Shuffled spots for each resource from a match seed |
| `src/shared/Island/Voxels.luau` | Turns the shape into terrain blocks |
| `src/island/server/Island/init.luau` | The eight public functions, and starting the build |
| `.../Island/TerrainWriter.luau` | Writes the blocks into Roblox |
| `.../Island/Landmarks/*.luau` | `Ruins`, `Waterfall`, `CaveEntrance`, `LandslideAreas` |
| `.../Island/DebugView.luau` | Studio only: the flood test sheet |
| `.../Island/GroundCheck.luau` | Studio only: measures the real ground against the plan |
| `src/island/client/Island/LoadingScreen.client.luau` | Covers the screen until your character is there |
| `src/island/client/Island/Fog.client.luau` | Mountain fog by camera height |
| `src/island/client/Island/AreaReadout.client.luau` | Studio only: shows area, cave and can-build where you stand |
| `src/island/client/Island/PlaceButtons.client.luau` | Studio only: buttons that jump to each place |
| `tests/Island.spec.luau` | Tests for everything in `src/shared/Island` |

The rules are in `src/shared/Island` because tests need relative paths to the config, and the Studio readout
uses them too. They don't touch Roblox objects.

## How each function works

| Function | Behavior |
| --- | --- |
| `getArea(position)` | From ground height: 21 or less is `Low`, 90 or more is `Bundok`, the rest is `Hills` |
| `getSpawnPoints()` | 100 places. Each block of 5 in the list is one group, so a team takes one block |
| `getResourceSpots(kind)` | All spots for that kind, already shuffled for this match |
| `getLandslideAreas()` | Six invisible boxes that nothing collides with, tall enough to cover a house |
| `isLandslideRisk(position)` | True in the six areas, and on ground steeper than 20 degrees between 6.5 and 26 high |
| `getShopSpot()` | Position on the ground, facing the river |
| `isInCave(position)` | True inside the tunnel or a room |
| `canBuildAt(position)` | False within 20 studs of a spawn group's center, 30 of the shop, in or within 15 of the cave, 25 of its entrance, 60 of the waterfall's pool, 50 of the siren tower, and where the ground is under water on a calm day **(call: river, stream and sea)** |

- **Waterfall can't be climbed (the brother's rule):** the rock walls beside it lean out over the river, so
  players can't walk or jump up them, and nobody can build stairs next to it. The way up is over the hills.
- **Waiting:** `Island.start()` returns only when the island is finished. `Main` starts the other systems
  after it, so they never see a half-built island.
- **Resource kinds:** `Kahoy`, `Bato`, `Iron`, `Kogon`, `Strawberry`, `Kamote`, `Fish`. An unknown kind raises
  an error, so a typo is noticed.
- **More players, more resources:** the list always has enough for 40 players. Phase 3 uses the first part of
  it, based on how many are playing. The number of players isn't known when the island is built.

Starting spot counts for 40 players **(call)**, to tune in Phase 3:

| Kind | Spots | Where |
| --- | --- | --- |
| Kahoy | 1,400 | 55% pine forest, 17% other hills, 28% low ground |
| Bato | 360 | Hills |
| Iron | 40 | Iron cave |
| Kogon | 450 | Low ground |
| Strawberry | 80 | Strawberry field |
| Kamote | 120 | Low ground |
| Fish | 200 | 50 in the river and 150 in the shallow sea. 3 in 10 lie on the bottom, for shellfish |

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
4. **`Surface` and landmarks.** Test: look at each one, and stand in the ruins to confirm no real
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
| Walked across in about 145 seconds | Time a walk across at normal speed, beach to beach: along the flat, and over the hills |
| Every area lookup is right | Automated tests, plus a Studio-only readout of area, height, cave and can-build while walking |
| Hills stay above the deepest flood | Automated test on the height rules, then a test sheet of water at Y = 20 in Studio, because the real ground is slightly smoothed |
| Runs smoothly on a phone | The Studio phone view first, then a real phone in a published test place. Goal is 30 frames per second or better **(call)** |

Studio's phone view doesn't show real phone speed, so the last check needs an actual phone.

## Studio check

Run `rojo serve island.project.json`, connect in Studio, and press Play.

- [x] Output shows `Island built in ... seconds`, under 15, and no errors. (13.2 seconds in
      version 7. Version 8 does the block math in about half the time.)
- [x] Output's `Ground check` line says 0 missing and 0 wet Hills, and an average close to 0. (-0.03)
- [x] Jumping at the rock beside the waterfall gets you nowhere. (tian, version 7)
- [x] Output's `Cliff check` says 0 footholds and no rock at 0.
- [x] Output's `Water check` numbers match its planned numbers. (Version 7 was 2 studs too low, now fixed.)
- [x] You land on the beach, not in the sky or under the ground.
- [x] The readout at the top is right in the low ground, hills, bundok and cave.
- [x] Output says `Cave check: open`.
- [x] The cave can be walked into and through both rooms.
- [x] The waterfall, ruins, terraces, field and warning signs look right.
- [x] Output's `Ground check` line also says almost no dry `Low` ground, so the highest flood covers the low
      ground and nothing else. (9 spots of thousands)
- [x] The slope below the hills is brown all the way around, with readable signs, and the readout says
      `landslide: yes` there but not on the flat ground above and below it.
- [x] Two players: both land on the beach and see the same island.
- [x] A real phone, in a published test place: smooth all over the island.

The owner reported on 2026-12-25 that the whole list is done on the newest version, with two players and a
phone.

Beach to beach is 2,340 studs, which is 146 seconds at Roblox's normal 16 studs a second. That is worked out,
not timed.

## After the merge

From the owner's review of this phase. It doesn't block the merge.

- **The hills are mostly flat:** about 82% is under 10 degrees. Rougher ground would make building there harder.

## Keeping it light

- Under 1,000 landmark parts in total, all anchored **(call)**.
- No loops running on the server once the island is built.
- Streaming stays on, so phones load only what is near. If it's still slow, lower the loading distance from
  Roblox's default of 1,024 studs.

## Needed from the owner

1. **Island project file:** done in Phase 1. `StreamingEnabled` is on and `CharacterAutoLoads` is off.
2. **Placing players:** done in Phase 1. `Match` puts players at `getSpawnPoints()`, one block of 5 per team.
3. **Phase 4:** the tallest posts must lift a floor more than 14 studs above low ground, and a low house's
   roof should be about 14 studs high or less. If building needs another size, agree on it before step 1.

No agreed function changes its name or types.

## Risks

- **Build time:** 13.2 seconds on 2026-12-25, and 35.5 on 2026-12-30 on the same laptop, because of all the new
  models. Joining them at the same time made it 12.8 on 2026-12-31. Output shows the time of each step: the ground
  takes 8.6.
- **Smoothing:** Roblox drew the ground 2 studs higher than written, which `Voxels.luau` now corrects.
  Roblox rounds off ground edges, so the real 1-stud strip may be a bit wider than the math
  says. The Studio check covers it. The fix is a steeper bank.
- **Hills are mostly gentle** in the draft (about three quarters is under 15 degrees). If building there feels
  too easy, add rougher ground.

## Scenery

Added after the phase was merged, because the brother asked for a livelier island. It is only for looks: nothing
here can be gathered, only stones can be bumped into, and nothing changes the ground, areas or resource spots.

- **Grass that moves:** Roblox's own terrain grass, turned on in `island.project.json`. It only grows on the
  `Grass` material, so hills are now mostly `Grass`, with darker `LeafyGrass` patches and forest floor.
- **Look:** follows the brother's style pictures: warm greens, tan stones with cool shade, dark brown cliffs.
  They are guides only, and nothing is copied from them.
- **Plants:** mostly green grasses and bushes in six shapes, a few flowers (under 5% of all plants, tested),
  reeds and shells. None in the pine forest are flowers. The grasses stay green and low, so tall straw-colored
  grass means Kogon. Slopes where a landslide can come have plants too, so nothing gives them away. Every player sees the same plants in
  the same places.
- **Terraces:** one connected set of steps that curves along the hillside, instead of a round patch. Dirt paths
  go straight up through them, because the walls would cut the hill in two. Nothing grows on the paths.
- **Peak:** the mountain top has moving grass, about twice as many plants as other places, and a few flowers. Grass also
  reaches down the bundok in patches.
- **Shipwreck:** one big sailing ship, broken in two, on the south beach between two groups of spawns. It shows
  how players got stuck here. The hull is solid up to the deck, so nobody can get trapped or shelter in it, and
  the deck is under water in the deepest flood. Nobody can build within 55 studs, and nothing on it can be used.
  It is always loaded, so its mast shows from far down the beach.
- **Shop camp:** at the shop spot, facing the river: a big red tent with a counter, a market stall, a small tent
  with a raised cover, crates, log seats and a campfire. It is only for looks. The goods are what the store will
  sell in Phase 7. The shop spot itself, right in front of the counter's tent, stays free. All of it is within
  24 studs, and no plants or rocks grow inside. Low walls keep players out of the sides of the tents.
- **Shop in bad weather:** the camp has five looks. "Open" is the normal one. "Leaving" is the first
  56 seconds after the siren: nothing is sold any more, and the merchant packs up. "Closed" is for a storm: goods packed
  away, tents tied shut, crates covered, fire out, and a CLOSED sign. "Flooded" is for water of chest depth or more:
  only bare poles, the sign on a post and floating driftwood. "AfterFlood" adds mud and puddles, until the
  merchant is back and has put up the tents. While the soil is wet it is dark, and
  the mud and puddles shrink as it dries. The merchant sets off as soon as it is dry (the brother, 2026-12-26), 20
  seconds after the last water. The numbers are in `Config.shop` and `Config.soil`. In Studio, the **Shop
  weather** button goes to the next look, with a sheet of water in place of a flood.
- **Shop hours** (both brothers, 2026-12-26): the camp follows the weather in every match, not only in Studio.
  `ShopWeather` reads the weather that the screens also see. `Island.canShopSell()` is true only while the merchant is
  at the open camp, so not from the siren until the merchant has walked back and unpacked. The Studio buttons stay in
  `ShopCampTest`.
- **Siren tower** (the owner, 2026-12-26): a red and white steel tower of about 80 studs on the peak, always loaded, with a
  cabin, four horns and a red light. A watchman walks around the platform and looks out with binoculars. From the
  siren until the typhoon he cranks a hand siren and the light blinks fast, and in the typhoon he crouches in the
  cabin. What he does depends only on the weather and the time, so the server sends nothing for it.
- **No way into the tower:** a fence with "BAWAL PUMASOK" signs, and an invisible solid block that fills everything inside
  it up to 400 studs. So nobody can climb it, stand under it or get stuck in it. No building within 50 studs, and no
  plants inside. Only house pieces count as indoors, so standing next to it gives no shelter.
- **Siren sound:** heard on the whole island, about half as loud on the furthest beach. `sirenSound` in
  `Config.sirenTower` is a short ping that comes with Roblox, played over and over. Pick a longer, steady tone in Studio;
  the game makes it rise and fall. The siren's speed, loudness and blinking are there too.
- **Merchant and dogs:** the merchant walks around the camp and feeds the dogs, strolls along the front with the big
  dog, sweeps, waves, arranges the goods, checks a crate, tends the fire and sits on a log. It takes about 85 seconds
  and then starts again. The merchant also waves at a player who comes close. Two dogs live there without a leash (the
  brother, 2026-12-26; they replaced a pig). The big one is calm: it sits, rests and naps, carries a saddle with bags,
  and comes to the merchant's side when it is called. The small one runs around, sniffs, barks and plays. All three
  are only for looks, and players can walk through them. What they do depends only on the time, so all players see
  the same and the server sends nothing for it.
- **Merchant's face:** another one every day: cheerful, winking, shy, sleepy, curious, and then again from the start.
  There is no angry face (the brother, 2026-12-26). In Studio, the **Next day** button changes it.
- **Faces that move:** the merchant and both dogs blink softly and slowly move their mouth and brows, and the dogs also
  their ears and tongue. A face is a list of numbers, so one face slowly fades into the next. The merchant's face and
  the small dog's eyelids are plain blocks that change their size.
- **Merchant in a storm:** the shop closes the moment the siren sounds ("Leaving"). The merchant, now worried, pours water
  on the campfire, packs the stall and shuts the tent, and the camp changes at each step. Then the merchant loads packs
  on the big dog, and the two walk up a trail to the hills side by side (the brother, 2026-12-26). The small dog runs
  ahead and around them. They fade away behind big rocks. All of it takes about 48 seconds,
  and the storm comes a minute after the siren. If the shop opens again, a bell rings for everybody, they walk down, and the
  merchant unloads, opens the tent, unpacks the stall and lights the fire. The shop sells again after that, about 48
  seconds after the bell. The times are in `CampTrips.luau`.
- **Lost dog** (both brothers, 2026-12-29): once per match, after one of the first three floods, the merchant comes back
  without the small dog. It hides on gentle ground in the hills, up to 420 studs from the shop. Paw prints lead there
  from the camp and stop 45 studs before it; from there players follow its barking. Whoever pets it first found it: everybody
  sees the name, and the dog runs home. At the next siren a dog that nobody found runs to the hills by itself. The numbers are in
  `Config/LostDog.luau` and are Claude's. `Island.dogFound` fires with the finder's user id. The ₱200 and the discount are Phase 7's,
  which still has to connect to it in `Rewards.start()`. The merchant's requests are built in Phase 7, see its plan.
- **Merchant's trail:** `Config.shop.trail`, straight north to the first hills, with the rocks at its end in
  `hideRocks`. They can't walk around anything, so nothing grows on it and nobody can build within 6 studs, or 18 around its
  end. The rocks are open above and behind, so they are no shelter.
- **Campfire:** always burns for now, except when the shop is closed or gone. When Phase 6 has added day and night, set `nightFire.onlyAtNight` to
  true in `Config/Island.luau`, and it burns from 18:00 to 6:00 and goes out at sunrise, as the brother wants.
- **Rocks:** dark, flat-topped rocks with grass or moss on top, mostly around the ruins, the shop spot and the
  edges of the cave path. Rocks that are only for looks are green on top or in the river, so bare stone means
  Bato. They replaced the stone tiles, which the brother didn't want.
- **Trees:** pines are about 30 studs tall at size 1. Leafy trees of size 1.1 and up are a taller kind, whose
  side branches carry their own leaves. Pine layers are cones and leaf clumps are round, with no corners that
  poke through each other, because the brother asked for smooth trees. `CutShapes` cuts them out of blocks. Bark has
  Roblox's `Wood` material and leaves have `Grass`, both chosen in `TreePlants.luau`. A joined part has one
  material, so a tree is two parts, plus its roots.
- **Solid stones:** players bump into every stone except pebbles, because the brother asked. They exist only on
  each player's screen, so the server doesn't know about them. They don't block building: they hide
  while a house touches them. Tree roots are separate models, so an outline can leave them out.
- **Carnation:** one open flower, a smaller one and a bud, deep blue in the middle and white at the edges. At most one plant on the island, with a chance of 0.01% per match. The server decides if and where
  it grows, so everyone sees the same one. Players can pick it (Phase 3). In Studio, the **Carnation** button grows it if needed and takes you there.
- **River:** blue-green water with small, medium and large stones across its whole width. They stand on the bed,
  and those that reach out of the water have foam around them. Grass grows on the bed and along the edges, and
  streaks of foam float downstream, up to four times as fast near the waterfall. This doesn't push players. The stream and pond above the waterfall look the same.
- **Speed:** joined pieces that cross each other need up to four times as many triangles, and a ball as many as
  30 blocks. So models have at most 60 pieces and no balls (tested, except the one carnation and the wreck).
  Grass and flowers show up to 130 studs away, bushes and rocks up to 220. New plants take at most about 2
  milliseconds of a frame. In Studio, the bar at the top shows frames per second, triangles and draw calls.
- **Sea floor:** patches of reef with seven kinds of coral, rocks, kelp and sea grass, around the whole island.
  They start 28 studs from the shore and stay under water. Rocks always carry coral or weed, so bare stone still
  means Bato. Two kinds of rock are solid, and none comes near the surface.
- **Sea animals:** schools of galunggong and dalagang bukid that flee from players, rays, a manta ray and
  seahorses. They are only for looks. Fish that can be caught are bigger, swim alone in small circles, and are
  the only ones with a small ring above them, an outline and a Kunin button. Names aren't shown anywhere, because the brother asked. In Studio, the **Coral reef** button goes to a reef.
- **Waterfall:** tall rocks with straight sides stand beside it. The shortest reaches 35 studs up, so they
  don't give players a way to climb.
- **Darker sea:** under water, everything gets darker the deeper a player goes or looks. It hides at most half of
  the view, so corals and fish stay visible. Above the water nothing changes.
- **Clear river** (the brother, 2026-12-26): near the river the water is clearer and mirrors less sky, so the fish show.
  All water in Roblox shares one look, so it slowly turns back into the sea's as the camera moves away. A flood
  is murky, and the river clears up after it.
- **Steam:** a white cloud rises where the waterfall lands.
- **Animals and leaves:** butterflies, circling birds, and falling leaves in the pine forest.
- **Small life** (the brother, 2026-12-29: "things that could make the game look more lively"; what to add was Claude's
  choice). Only for looks, near the camera, and moved by one loop. Phones and low graphics get fewer.
  - Small brown birds peck on the grass by day. They fly off when a player comes within 15 studs, and when the first
    signs of a typhoon come. Pale little crabs run over the beach and dig themselves in.
  - Fireflies blink over the grass at night. Dragonflies dart over the river by day.
  - Now and then a fish jumps out of the river or the sea. Low waves roll onto the beach, only in calm weather.
  - Bats hang in both rooms of the iron cave, and fly around for 7 seconds when a player walks in.
  - Running makes dust on dry sand and soil, and drops in shallow water.
  - None of these animals can be caught, so they have no ring, outline or button. `LifeEvents.luau` tells the sounds when
    birds flee, a fish splashes, bats fly or a wave lands.
- **Sky:** clouds, slightly warmer colors, and wind that comes in gusts.
- **Studio markers** now look like trees, rocks and plants. Phase 3 still makes the real ones.

| File | Job |
| --- | --- |
| `src/shared/Config/Scenery.luau` | All numbers for the scenery |
| `src/shared/Island/Plants.luau` | What each plant looks like: `SceneryPlants`, `GrassPlants`, `RockPlants` and `WaterPlants` for looks, `GatherPlants` for Phase 3, both made with `PlantShapes` |
| `src/shared/Island/Scenery.luau` | Which plant grows where |
| `src/shared/Island/WaterScenery.luau` | Which stones and grass stand in the river and the stream |
| `src/shared/Island/SeaPlants.luau` | How corals, sea rocks and seaweed look |
| `src/shared/Island/SeaFloor.luau` | Where they grow, and where the sea is free to swim in |
| `src/shared/Island/SeaCreatures.luau` | Fish and shellfish players can catch, and which live in the river or the sea |
| `src/shared/Island/SeaAnimals.luau` | Animals in the sea that are only for looks |
| `src/shared/Island/SeaPieces.luau` | Fish bodies and branches, which the files above are made of |
| `src/shared/Island/SeaSwim.luau` | How schools, rays and seahorses find their way |
| `src/island/client/Island/SeaLife.client.luau` | Moves everything that swims |
| `src/shared/Island/SeaShade.luau`, `src/island/client/Island/SeaShade.client.luau` | Makes the water darker with depth |
| `src/shared/Island/WreckShape.luau`, `WreckParts.luau` | How the shipwreck looks |
| `src/shared/Island/Shipwreck.luau` | Where the shipwreck lies |
| `src/island/server/Island/Landmarks/WreckedShip.luau` | Puts the shipwreck on the beach |
| `src/shared/Island/CampShape.luau` | The five looks of the shop camp, made of `CampTents`, `CampStall`, `CampClosed`, `CampFlooded` and `CampParts` |
| `src/shared/Island/MerchantShape.luau`, `MerchantFaces.luau`, `DogFace.luau`, `FaceParts.luau` | The parts of the merchant, the face of each day, and how the faces of the merchant and the dogs move |
| `src/shared/Island/BigDogShape.luau`, `SmallDogShape.luau`, `DogParts.luau` | The parts and faces of the two dogs |
| `src/shared/Island/CampLife.luau`, `CampTrips.luau`, `CampTrail.luau`, `SmallDogTrip.luau`, `CampRoom.luau`, `CampPaths.luau` | What the merchant and the dogs do and where, how they pack up, leave and come back, and the way around the tents |
| `src/shared/Island/PeopleRig.luau`, `DogRig.luau` | How their arms, legs, heads and tails move |
| `src/island/server/Island/Landmarks/ShopPeople.luau`, `src/island/client/Island/ShopPeople.client.luau` | Shares the merchant and the dogs, and moves them on each screen |
| `src/shared/Island/ShopLook.luau` | Which look belongs to which weather |
| `src/shared/Island/LostDogWay.luau`, `LostDogLife.luau`, `PawPrint.luau` | Where the lost dog hides, the way it ran, what it does, and its paw prints |
| `src/island/server/Island/Landmarks/LostDog.luau` | When the dog is lost, and who found it |
| `src/island/client/Island/LostDogView.luau`, `LostDogTrail.client.luau`, `DogVoice.luau` | The dog, its paw prints, the messages and the barking on each screen |
| `src/island/server/Island/Landmarks/ShopWeather.luau` | Lets the shop camp follow the weather |
| `src/shared/Island/SirenTower.luau` | Where the siren tower stands, what it keeps away, its sound and its light |
| `src/shared/Island/SirenTowerShape.luau`, `SirenFence.luau` | How the tower, the fence and the signs look |
| `src/shared/Island/Watchman.luau`, `WatchmanShape.luau` | What the watchman does, and his parts |
| `src/island/server/Island/Landmarks/SirenTower.luau`, `src/island/client/Island/SirenTower.client.luau` | Builds the tower, and brings it to life on each screen |
| `src/island/server/Island/Landmarks/ShopCampTest.luau` | The **Shop weather** and **Next day** buttons |
| `src/island/server/Island/Landmarks/ShopCamp.luau` | Puts the shop camp at the shop spot |
| `src/shared/Island/NightFire.luau`, `src/island/client/Island/NightFire.client.luau` | Lights campfires and puts them out |
| `src/shared/Island/PieceTurns.luau` | Puts a piece of a model at any place and turn |
| `src/shared/Island/TreePlants.luau` | Trees, roots and stumps: how they look, which grows where, and how thick the trunks are |
| `src/shared/Island/CutShapes.luau` | Where to cut a block to make a cone or a round clump |
| `src/shared/Island/CarnationShape.luau` | How the carnation looks |
| `src/shared/Island/Carnation.luau` | The carnation's chance, and where it can stand |
| `src/island/server/Island/RareFlower.luau` | Puts the carnation in the world |
| `src/shared/Island/PlantCopy.luau` | Copies a plant onto the ground |
| `src/shared/Island/NumberStream.luau` | Random numbers that repeat for the same seed |
| `src/shared/DeviceSpeed.luau` | Tells phones from computers |
| `src/island/server/Island/PlantModels.luau` | Joins each plant into one part and shares it |
| `src/island/client/Island/Plants.client.luau` | Plants near the camera, and leaning with the wind |
| `src/island/client/Island/Animals.client.luau` | Butterflies, birds and leaves |
| `src/shared/Config/Life.luau` | All numbers for the small life |
| `src/shared/Island/LifeShapes.luau`, `LifeRules.luau` | How those animals look, and where they and the waves can be |
| `src/island/client/Island/IslandLife.client.luau`, `Life/` | Moves the small life, with one file for each kind |
| `src/shared/Island/RiverFlow.luau` | Finds places along the river and the stream |
| `src/island/client/Island/River.client.luau` | Foam that floats down the river and the stream |
| `src/island/client/Island/Sky.client.luau` | Clouds, colors, water and wind |

**For other phases:**

- Phase 4: plants disappear under anything anchored that players can't walk through, and solid rocks also when any
  piece in the `Houses` folder touches them (`HouseCover.luau`). Roblox's own grass
  can't be hidden that way, so floors close to the ground may show blades through them.
- Phase 5: `Sky.client.luau` sets `Workspace.GlobalWind`, which typhoons have to take over.
- Phase 5: `SeaShade.client.luau` only knows the calm sea at height 0. A flood needs to tell it how high the water is,
  and it sets `Terrain.WaterColor` while the camera is under water.
- Phases 5 and 7, not agreed yet: both brothers have to OK three new functions in `Contracts`. `ShopCamp.setLook`,
  `canSell` and `setDay` already do the work.
  - `Island.setShopLook(look, waterDepth)`: Phase 5 calls it about once a second in bad weather, with the answer of
    `ShopLook.next`, so the driftwood floats with the water.
  - `Island.setShopDay(day)`: Phase 5 calls it every new day.
  - `Island.canShopSell()`: Phase 7 asks it on the server before every purchase. It is false from the siren until the
    merchant is back, so nobody can buy from a merchant who is leaving or gone.
- Phase 5: the shop camp's cloth is not solid and doesn't count for raycasts, so its tents give no shelter from wind or
  rain. Its solid blocks end below 5 studs, so the flood covers them. Its campfire doesn't go out in rain or under
  water yet.
- Phase 6: nothing here sets the time of day. The shop's campfire is only for looks and warms nobody unless you
  add it. It can follow `Lighting.ClockTime`; see **Campfire** above.
- Phase 7: `getShopSpot()` is the free place in front of the counter's tent.
- Phase 7, later: players can pick the carnation. Both brothers agreed that it pays 2,000 saved money, once per
  player, ever. See "The rare carnation" in the Phase 3 plan.

**Studio check:**

- [ ] No red text in Output, and no `Could not join the plant` line.
- [ ] Grass moves, and plants stand on the ground instead of floating.
- [ ] Nobody can climb the tall rocks beside the waterfall.
- [ ] The three paths through the terraces can be walked up, and the steps look like one set.
- [ ] The peak has grass with a few flowers, and is still smooth.
- [ ] The **Shipwreck** button takes you to one big wreck. You can walk around it and between its halves.
- [ ] The **Shop spot** button takes you in front of the camp. The cloth has no holes or pieces sticking out (its
      triangles are wedges, and only Studio shows if they face the right way), and the campfire burns.
- [ ] You can walk between the tents and up to the counter and the stall without getting stuck.
- [ ] The **Shop weather** button goes through all five looks, and the CLOSED sign can be read. Standing where a tent
      comes back puts you on top of it, not inside.
- [ ] The merchant and the dogs walk on the ground, not above or in it, and no arm, leg or head comes loose.
- [ ] The big dog lies, sits and naps with its paws on the ground, and the small dog runs around the campfire.
- [ ] The merchant turns and waves when you come close.
- [ ] **Shop weather**: at "Leaving" the fire goes out in steam, the stall is packed, the tent shuts, the big dog gets its packs, and they walk up to the hills. At
      "Open" the bell rings, they walk back and unpack.
- [ ] **Lost dog**: the first press loses it and goes to its paw prints, the next one goes near it. The prints can be seen in
      the grass, the barking sounds like a small dog, and petting it sends it home. The merchant looks worried until then.
- [ ] After a real flood in a match the dog goes missing too, and never twice.
- [ ] The big dog doesn't sink into the slope on its trail, and nobody sees them disappear from the camp.
- [ ] The **Next day** button changes the face of the merchant each time, without a flicker.
- [ ] Green rocks are easy to tell apart from Bato.
- [ ] The **Carnation** button takes you to one flower, and pressing it again goes to the same one, or to a new one
      after someone picked it.
- [ ] Butterflies, birds, clouds and falling leaves show up.
- [ ] Stones in the river and the stream stand on the bed, and foam floats down both.
- [ ] Trees are smooth: no dark corners poke through their leaves, and Output says nothing about "Could not cut".
- [ ] Players can't walk through any stone, in the river, the stream, the forest or at the camp, and never get stuck.
- [ ] Standing on the stones doesn't help to climb the waterfall.
- [ ] Trees have a soft texture on the bark and the leaves.
- [ ] No lag when running through the pine forest, past the waterfall and along the terraces. Write down the
      numbers in the bar at the top.
- [ ] The **Coral reef** button: corals stand on the sand, schools flee when you swim close, and it is smooth.
- [ ] The middle of the river is too deep to stand in, and players can walk out at both sides.
- [ ] The foam rushes away from the waterfall and slows down further on.
- [ ] No lamps in the cave. The stones glow a little, and iron can be found without a torch.
- [ ] The boards and the sign in the last room can be seen, and nobody can get past them. In a typhoon the water fills
      the tunnel behind them too.
- [ ] Nothing on the ground shows where a landslide can come.
- [ ] Fish in the river and near the beach swim in circles, have a small ring above them, and the Kunin button says Isda.
- [ ] A real phone: still smooth in the meadow and the pine forest.
