# Phase 5 build plan: Typhoon

Status: building. The brother saw the main points on 2026-12-25 and asked to go on. Tasks 1 to 5 and most of Task 6 are
written and wait for his first Studio test. Task 7 waits for the shared functions below.

**Changed on 2026-12-26:** a match now has 50 days, 9 typhoons and 2 droughts, see [the plan](fifty-days.md). Where this
file says something else, that plan wins:

- A calm day takes 120 seconds and a typhoon takes one day. There are no longer days before the last typhoon.
- Typhoons start on Days 6, 10, 14, 23, 27, 31, 35, 45 and 50, with 3 short, 3 normal and 3 long rains.
- Droughts are on Days 18-19 and 39-40 and take 240 seconds. Each house gets 7 rolls: 3%, then 0.5% more each time,
  together about 28%. An 8th would come at the moment the drought ends, so it doesn't count.
- At least 3 calm days, or 6 minutes, lie between two typhoons. The water is gone and houses are dry before the next signs,
  so the shop can also open between the last two.
- `WeatherDayShare`, `WeatherDayShareSpeed` and `WeatherDayShareAt` tell screens how much of the day is over, the way
  `FloodY` does it for the water.

**Goal:** a match runs through 300 days with 10 typhoons and 2 droughts. Wind breaks weak houses up high, floods
cover the low ground, and fire threatens dry houses.

**How:** the calendar, flood, wind and fire rules are plain math in `src/shared/Typhoon`, with automated tests. The
server runs one clock and damages houses in small batches. It shares the clock and the current weather as attributes,
and each player's screen works out the water, rain, clouds and sounds from those.

**Design:** [Phase 5, Match timeline, and Wet, dry and drought](../superpowers/specs/2026-12-24-baguio-survival-design.md).
Choices the design doesn't settle are marked **(call)**. All numbers are starting values to tune in playtests.

**Rules for every task**

- The standards in [CLAUDE.md](../../CLAUDE.md) apply. Tests for the rules come first.
- Numbers live in `src/shared/Config/Typhoon.luau`.
- No loop per piece. House pieces are handled in batches, so each piece gets its turn about every 5 seconds.
- Nothing about a coming typhoon is sent to players early, because Phase 7 sells the forecast. Its signal is shown
  when it starts **(call)**, and its rain length never.
- `Lighting.ClockTime`, `Brightness` and `Ambient` belong to Phase 6. We use `Atmosphere`, `Clouds` and color effects.

## How it plays

1. The day is shown at the top. The first typhoon comes on Day 30, about 8 minutes into the match.
2. About 40 seconds before the siren, nature warns: birds leave and the wind gets louder.
3. The siren sounds 1 minute before the typhoon. It doesn't say how strong it will be.
4. The sky gets dark, it rains, the wind slows people up high, and brown water rises over the low ground.
5. When the rain stops, the water goes down in about 2 minutes and houses dry.
6. Twice per match a drought dries kogon and kahoy. They can catch fire, and a balde of water puts it out.

## Numbers

### Calendar

| Part | Seconds |
| --- | --- |
| Calm day | 17 |
| Typhoon, 2 days | 120, 240 or 360 for short, normal and long rain |
| Days 296, 297 and 298 | 60 each |
| Nature's signs, siren | 110 and 60 before a typhoon |
| Water going down | 120 after a typhoon |
| Drought | 170, on Days 113-122 and 212-221. The warning comes 60 before |

The whole match is 277 calm days, 40 minutes of typhoon and the 3-minute break: about 2 hours and 2 minutes. The
clock starts when the first player arrives **(call)**.

### Flood

Low ground is at height 6. Depth in studs over it when the rain ends **(call)**:

| Ankle | Knee | Waist | Chest | Over your head | Roof of a low house |
| --- | --- | --- | --- | --- | --- |
| 0.7 | 2.2 | 3 | 4 | 7 | 14 |

- The water climbs from the sea to the low ground in the first 20 seconds, then rises evenly until the rain ends.
- Phase 6 counts water from 2 studs up as knee deep, so "knee" is just above that.
- The highest flood is at height 20, the limit in `Config/Island.luau`. The hills start at 21.
- **Iron cave (call):** from the start of every typhoon it fills to over the head in 60 seconds, all the way to the
  door, and the current pushes people out. Otherwise the cave would be a safe place, because Phase 6 has no wind or
  rain there. It empties together with the flood.

### Wind

`getWind` gives the signal on the hills, half a step more on bundok but never above 5 **(call)**, and two less on low
ground but never below 0. It is 0 in the eye. Phase 6 leaves out people who are indoors.

Damage per second to a wall that faces the wind **(call)**. Wet health is in brackets:

| Wind felt | Kogon (30) | Kahoy (75) | Kahoy with pako (150) | Yero (150) | Bato (400) |
| --- | --- | --- | --- | --- | --- |
| 1 | 0.6 | 0 | 0 | 0 | 0 |
| 2 | 1.5 | 0.1 | 0 | 0 | 0 |
| 3 | 3 | 1 | 0.1 | 0.1 | 0 |
| 4 | 5 | 2 | 0.2 | 0.2 | 0.1 |
| 5 | 8 | 5 | 3 | 1 | 2.7 |

- Sides that don't face the wind take 60%. After the eye the wind comes from the other side.
- Posts, floors and stairs take 20%. Pieces covered by the rest of the house take nothing until that is gone.
- Each storey above the first adds 15%.
- Every piece is a little lucky or unlucky, 0.7 to 1.3 times, so a house breaks bit by bit.
- The baul takes no wind damage.

Pieces under water lose 0.1 a second, yero 0.05 and bato 0.03 **(call)**.

**Walking in the wind (the brother, 2026-12-26):** wind never moves someone who stands still. From 2 up, walking into
it is slower and walking with it is faster, up to 50% slower and 40% faster at 5. Walkers can stumble: 3% to 18% each
second with the wind behind them, and a fifth of that otherwise. They lie down and get up in 1.5 seconds and lose no health.
The server decides who stumbles. This replaces "pushed by the wind" in the design.
`boostSide` in the config turns the directions around.

**Trees** (the brother, 2026-12-26): from strong wind on, the trees near the camera lean and swing, only on each
player's screen (`client/Island/TreeSway.client.luau`). Trees that are being chopped stand still.

**Two kinds of storm** (the brother, 2026-12-26), only looks:

- Signals 1 and 2 are plain rain: thin pale drops, almost straight down, and gray haze.
- Signals 3 to 5 are thunderstorms: a dark blue-purple sky, more and thicker drops that slant with the wind, soft
  sheets of rain, mist that drifts over the ground, puddles on flat ground, and jagged lightning 150 to 270 studs away.
  Lightning hurts nobody and starts no fire. Its flash is soft, comes at most every 9 seconds, and is off for players
  who turned on reduced motion.
- In both, drops make small rings and splashes where they land. Phones get fewer of everything.

**Harder rain, less sight** (the brother, 2026-12-26): the air gets thicker and more drops fall with each signal
(`look.fogDensity` and `look.rainDrops`). The numbers are **(call)**.

**Strong wind breaks things** (the brother, 2026-12-26), only looks, on each player's screen:

- About from Signal 3 on, some trees near the camera lose a branch, which flies off with loose leaves
  (`client/Island/TornTrees.luau`, `FlyingBranches.luau`, `BlownLeaves.luau`). The tree gives the same Kahoy. It is
  whole again after the storm, as soon as its player looks away. One that is being chopped always looks whole.
- On water, the waves get higher and foam and spray move with the wind (`client/Typhoon/WindyWater.luau`).

**Low graphics** (the brother, 2026-12-26): a button at the top, kept until the player leaves the match. Low takes away
mist, spray, puddles, leaves and broken branches, and shows less rain, foam and swaying, and plants less far away. Fog,
flood, wind on players, warnings and landslides are the same in both. A device that stays below 24 frames a second
for 20 seconds starts in Low by itself, unless its player pressed the button **(call)**. Numbers: `Config/Graphics.luau`.

**Pictures instead of shapes** (the brother, 2026-12-26), only a test: the **Our own shapes** button switches the rain,
splashes and mist to pictures from a tutorial, and adds faint raindrops on the screen. They aren't ours. Output says
who made each one and if it loads. Only Studio loads them, never a published game, until we know that we may use them.

**The river in a flood:** the streaks of foam float on top of the flood, faster and over a wider stretch, and the
waterfall lands on it. The rings of foam around stones are hidden until the water is gone.

**Water:** from waist deep it carries people, and they
can swim in it. The player's own device does both, because it moves the character. A cheater could turn that
off, but not the damage, which the server decides.

### Landslides

Only in long rain. Each marked area, and each house on the slope below the hills, has a 50% chance. It comes once,
somewhere between 30% and 80% of the typhoon **(call)**, after 10 seconds of rumble, shaking and creeping mud.
Everything built there is destroyed, and `landslideHit` fires once for each player in its way in each landslide.

### Wet, drought and fire

As in the design. Also **(call)**:

- Rain reaches roofs, outer sides, and whatever is open to the sky. A floor under a good roof stays dry.
- Pieces dry 120 seconds after rain or water last reached them. A splash also lasts 120 seconds.
- A splash lands up to 10 studs in front of the player and works for any house, so neighbors can help.
- A drought makes 5 rolls per house: 5%, 6%, 7%, 8% and 9%, together about 30%.
- Flames, smoke and a message to the team show a fire at once. The flames grow with the fire, and a second message
  comes when it starts to spread.
- A siga under water goes out, as agreed in the Phase 3 plan.

## The beach

All numbers are in `Config/Beach.luau` **(call)**.

- **The sea goes out** 5 studs over 30 seconds, from the first signs. That bares about 17 studs of sand. It never sinks
  more than 5, because Survival counts someone whose head is below the normal sea as drowning.
- **Fish** lie on the bare sand near the players: 3 for each, 8 to 60 in all. Each gives 2 isda.
- **It comes back** 12 seconds after the siren, within 14 seconds. Whoever still stands there falls and is carried out
  for 4 seconds. It takes no health: that would need a new function in `Contracts.luau`.
- **Crates** come when the flood was chest deep or more: 1 for every 4 players, 2 to 10, on the beach near players.
  They hold 2 to 4 kinds of things, and more after stronger typhoons. What doesn't fit in the bag stays inside. The
  next siren clears them.
- **Money:** 10 to 30 in each crate, and a rare **treasure** of 150 to 300 from Signal 3 on. Both brothers agreed on
  2026-12-29. Typhoon fires `moneyFound`, and Phase 7 adds the money. On since 2026-12-30.
- Screens lower the water themselves, like the flood: up to 4 blocks of 128 studs around the camera, 2 on a phone.

## tian's extra wishes

| Wish | In this phase |
| --- | --- |
| Birds leave and wind gets louder before the siren | Built. The wind is `action_falling.ogg`, which comes with every Roblox client, so any game may use it |
| The sea pulls back before a storm | Built, see "The beach" |
| Floods wash crates and treasure onto the beach | Built, see "The beach". Phase 7 pays the money |
| Merchant and dogs leave in storms | Task 7, once the brothers agree on the shop functions below |
| A different merchant face every day | Same |

Prices, merchant requests, the lost dog and helper bonuses are about money, so they wait for Phase 7.

## To agree with the owner first

These change `Contracts.luau`, so both say yes first. Tasks 1 to 6 don't need them.

```lua
Island.setShopLook(look: string, waterDepth: number)  -- Typhoon calls it in bad weather
Island.setShopDay(day: number)                        -- Typhoon calls it every new day
Island.canShopSell(): boolean                         -- Money asks it before every purchase
Typhoon.getNextDrought(): (number?, number)           -- its number and the seconds until it starts, for the phone
```

Two things to talk about:

1. **A siga in the rain.** Phase 6 lets a siga keep people warm in the rain. In Signals 1 and 2 nothing else hurts
   someone on the hills, so a siga outside can replace a house. Built on 2026-12-26: rain puts out a siga that has no
   roof after 5 seconds. After 30 seconds it would already have warmed people for 3 more minutes.
2. **The shop in the last week.** After the flood of typhoon 9 the merchant is back about 1 minute after the water is
   gone, and that is after the next siren. So the shop stays closed from Day 294. Phase 7 should tell players to buy
   before that.

## What players' screens can read

Attributes on `Workspace`, written only by Typhoon:

| Attribute | Value |
| --- | --- |
| `WeatherDay` | 1 to 300 |
| `Weather` | `Calm`, `Signs`, `Siren`, `Typhoon`, `Eye`, `Receding`, `DroughtWarning` or `Drought` |
| `WeatherSignal` | 0 until a typhoon starts |
| `FloodY`, `FloodAt`, `FloodSpeed` | Height of the water, the server time that belongs to it, and how fast it changes. No `FloodY` means no flood |
| `WindX`, `WindZ` | Direction |

Each player also has `WindFelt`, 0 to 5 and 0 indoors, already multiplied by the `WindResist` bonus.

## Files

Files marked * don't touch Roblox objects and get automated tests.

| File | Job |
| --- | --- |
| `src/shared/Config/Typhoon.luau` * | Every number above |
| `src/shared/Typhoon/Calendar.luau` * | Shuffles rain lengths, and lists every event of a match with its time |
| `src/shared/Typhoon/Flood.luau` * | Height of the water at any moment, and in the cave |
| `src/shared/Typhoon/Wind.luau` * | Wind felt in each area, the eye, and damage to a piece |
| `src/shared/Typhoon/Fire.luau` * | Chances to start, burn and spread |
| `src/shared/Typhoon/Wetness.luau` * | When a piece is wet, dry, or drying |
| `src/shared/Typhoon/Messages.luau` | Names that the server and the screens share |
| `src/island/server/Typhoon/init.luau` | The agreed functions, and starting everything |
| `.../Typhoon/Clock.luau` | Runs the calendar, fires the events and shares the weather |
| `.../Typhoon/HouseWeather.luau`, `Cover.luau` | Batches of pieces: covered or not, wet, wind and water damage |
| `.../Typhoon/HouseFires.luau` | Droughts, burning, spreading, and the balde |
| `.../Typhoon/Slides.luau` | Landslides |
| `.../Typhoon/CaveWater.luau` | Water in the iron cave |
| `.../Typhoon/Outdoors.luau` | Wind and water at a point, and sigas under water |
| `.../Typhoon/Notices.luau` | Short messages to a player or a house |
| `.../Typhoon/Crates.luau`, `BeachFinds.luau` | What the flood washes ashore, and taking it |
| `.../Typhoon/Sea.luau` | Stranded fish, and people whom the sea sweeps away when it comes back |
| `.../Typhoon/DebugTools.luau` | Test buttons, only while `Debug.enabled` is on |
| `src/island/client/Typhoon/` | `init`, `Weather`, `FloodWater`, `Pushing`, `Rain`, `Splashes`, `Mist`, `Puddles`, `Lightning`, `Notices`, `Slides`, `Mud`, `Stumbling`, `SeaWater`, `SeaEdge`, `WindVoice`, `TestButtons` |
| Changed: `client/Island/Sky`, `Fog`, `Animals`, `SeaShade` | Follow the weather instead of always being calm |

## Tasks

1. **Calendar and clock.** `Calendar`, `Clock`, `init`, the day on screen, and test buttons: next event, 10 and 60
   times speed, any signal with any rain.
   Tests: 3 short, 4 normal and 3 long in each of 1,000 matches, with a long one in the last two; every start day;
   signals 1, 1, 2, 2, 3, 3, 4, 4, 5, 5; droughts start after everything has dried and end before the next siren;
   `floodGone` of typhoon 9 comes before the siren of typhoon 10; `ended` with number 10 fires once.
2. **Flood.** `Flood`, `getWaterDepth`, the water on screen, swimming, being carried, the cave, and sigas under water.
   Tests: all 15 depths of the design's table; never above 20; 0 on a raised floor above the water; a house without
   posts is covered at the deepest flood and the tallest posts are not; no dry spot in the cave.
3. **Wind and wet houses.** `Wind`, `Wetness`, `HouseWeather`, `getWind`, walking in the wind.
   Tests: kogon falls at 1; the unluckiest kahoy wall on the third storey stands at 2 in long rain; kahoy falls at 3
   in normal rain; pako, yero and bato stand at 4 in long rain; bato falls at 5 in normal rain without repairs and
   stands with them; Signals 1 and 2 do nothing on low ground; no wind in the eye.
4. **Landslides.** Tests: only in long rain, about half the time, never without the rumble first.
   Studio: a house on the slope is destroyed, and a house next to it stays.
5. **Drought, fire and balde.** Tests: about 30% per house for any size; wet pieces, bato and yero never burn; fire
   stays in its house; a splash stops it.
6. **How it looks.** Rain, clouds, fog, lightning, water color and nature's signs. Fewer drops on phones, and no rain
   indoors. Sounds come in Phase 8, which lists them, because we have to pick them in Studio by ear.
7. **Crates and the shop.**
8. **Full check:** the table below, 6,000 pieces, 2 players, then a phone.

After Task 3 the brother gets a first test file, and another after Tasks 5 and 7.

## Checking "Done when"

| Done when | How we check it |
| --- | --- |
| A sped-up match runs all 10 typhoons in the right order | Test from Task 1, then once in Studio at 60 times speed |
| Every signal and rain length gives the right flood and wind effect | Tests from Tasks 2 and 3, then a few in Studio |
| Both droughts come on their days | Test from Task 1 |
| A bucket can stop a fire | Test from Task 5, then in Studio |

## No jumping in deep water

In water 2.5 studs deep or more (sea, river and flood) people can only swim (`Swimming`, `NoWaterJump`). Holding jump
still swims up to breathe. Within 3.5 studs of land, a rock or a floor they can jump, so nobody gets stuck in the water.

## Not included

How much weather hurts players, night, and dying (Phase 6). Money, the forecast, kapote and salbabida (Phase 7).
Final sounds, tips and lighter effects (Phase 8). Trees don't fall or burn.

## Risks

- **The flood is the hardest part.** Real Roblox water over the whole island would be too slow to change. So each
  player's screen makes real water around its camera, and a flat sheet shows the rest. The server works out depths from
  the same height. Roblox has a known problem with water made on the screen that streams out and back in, so we take it
  away before that distance. If swimming still fails in Studio, we make characters float ourselves.
- **Wind numbers are guesses** until people have lived through a storm. Change `Config/Typhoon.luau` first.
- **Phase 6 isn't merged yet.** Until then nobody gets cold or drowns, and test files show only the weather.
- **6,000 pieces in a storm:** if it slows the server, look at each piece every 10 seconds instead of 5.
