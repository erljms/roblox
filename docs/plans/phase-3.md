# Phase 3 build plan: Resources

Status: approved by the brother on 2026-12-25 and built. Waiting for his Studio test.

Follows "Phase 3: Resources" in [the design](../superpowers/specs/2026-12-24-baguio-survival-design.md) and
the `Inventory` functions in [PHASES.md](../PHASES.md). Choices the design doesn't settle are marked
**(call)**. All numbers in the tables are starting values **(call)**, to tune in playtests.

It uses the tree, rock and plant models of [PR 5](https://github.com/erljms/roblox/pull/5), so that one has to
be merged first.

**Changed while building,** because Phases 1 and 4 were finished first:

- Gathering uses **F**, because doors and the baul use E. The button hides while the building, martilyo or bag
  screen is open. **C** opens the bag.
- `Match.canAct` is asked before every request.
- The shared `RateLimit`, `Remotes` and `Ui` replace what this plan wanted to make itself.
- Trees and rocks get an invisible solid part, so nobody can walk through them or build into them.
- Filling a balde uses the shape of the river instead of a new `Tubig` kind, so `Island` stays the same.
- A test button makes the bag bigger, because Phase 4's free items don't fit in 100.
- Food can only be eaten when the `Hunger` attribute from Phase 6 is below 95, or not there yet.

**Changed on 2026-12-26** ([50 days plan](fifty-days.md)):

- New item `Brace`, shown as "Bakal na brace": 2 iron at a lit siga. It takes 1 space, fits in the baul and is lost on
  death. Phase 4 puts it on pieces of a house.
- The item `Phone` is now `Radyo`, shown as "Radyo". It is still gear from the store, and players can have one.

## What gets built

- Trees, stone, iron, kogon, strawberry, kamote and fish that players gather and that grow back.
- A bag with a limit, and a bag screen that works with a thumb.
- Better axes and pickaxes, a hammer, a bucket, a torch and a campfire, all crafted.
- Melting iron into pako and yero, and cooking food, next to a lit campfire.
- The server decides everything. The client only asks and displays.

**Not in this phase:** what food and warmth do to the player (Phase 6), what the hammer does and the storage
box (Phase 4), what a splash of water does (Phase 5), the store and its prices (Phase 7).

## How it plays

1. A player lands on the beach with the basic palakol (axe).
2. Walking up to a tree shows one big **Kunin** button. Holding it, or holding F, swings until the tree is
   used up or the bag is full. Every hit takes a visible piece off.
3. A used-up tree becomes a stump and grows back later.
4. The bag screen shows what they carry, what they can craft, and what is missing.
5. For pako and yero they put down a siga (campfire), stand next to it and melt iron.

The game always uses the best tool the player has, so nobody needs to switch tools **(call)**. Tools never
break **(call)**.

## Resources

| Resource | Needs | In an average spot | Grows back after |
| --- | --- | --- | --- |
| Kahoy | Any axe | 10 | 3 minutes |
| Bato | Pickaxe, or an axe slowly | 8 | 4 minutes |
| Iron | Pickaxe | 10 | 6 minutes |
| Kogon | Hands | 5 | 2 minutes |
| Strawberry | Hands | 3 | 3 minutes |
| Kamote | Hands | 2 | 3 minutes |
| Fish | Hands | 2 | 3 minutes |

Seconds for each piece gathered:

| | Basic | Bato tool | Iron tool |
| --- | --- | --- | --- |
| Kahoy, with an axe | 1.0 | 0.7 | 0.5 |
| Bato, with an axe | 2.5 | 2.5 | 2.5 |
| Bato, with a pickaxe | No basic pickaxe | 1.0 | 0.6 |
| Iron, with a pickaxe | No basic pickaxe | 2.0 | 1.2 |

By hand: kogon 0.6, strawberry and kamote 1.0, fish 3.0.

The basic axe can chip bato, because the first pickaxe is made from bato. The Minero bonus (`MiningYield`)
adds extra bato and iron on top, and leftover fractions are saved until they make a whole piece.

**River and sea creatures** each have their own look, and are items of their own. See "Kinds of fish" below.
They live where they do in real life, and in one place only:

| Place | Swimming | On the bottom |
| --- | --- | --- |
| River | Tilapia, dalag, hito, ayungin, biya, martiniko, igat | Ulang |
| Sea | Lapu-lapu, maya-maya, loro, tuna, clownfish, bangus | Alimasag, banagan, halaan, tahong |

There are 200 spots instead of 40 **(call)**, and one player gets 60% of them, because the brother found nothing
to catch in test 10. At least 6 are always at the reef near the shipwreck. A name floats above each one,
because schools, rays and seahorses are only for looks.

### Swings and chips

The brother asked for sideways chopping, hits from many angles, and resources that go down chip by chip.

- **Swings:** trees are chopped sideways from the right. Bato and iron are hit from six angles in turn. Kogon,
  strawberries, kamote, fish and the balde are picked with a reaching hand. A player who stands still turns to
  what they hit. The angles are in the config, and `SwingView` moves the arm, so there is no animation to upload.
- **Trees** get a notch on the side of whoever hit first. It goes around the trunk and gets deeper until the tree
  becomes a stump.
- **Bato and iron** lose a corner with every hit and get lower, until the last piece takes the rest.
- **Kogon, strawberries and kamote** lose some of their leaves or berries. Fish don't change, because players catch a
  whole one each time.
- **Cooldown:** a ring of dots above what is being hit fills up until the next hit, and a yellow circle flashes when
  it's ready. It shows for chopping, mining, picking, catching and filling the balde, only to the player who does it.
  When the last hit uses something up the ring goes away at once, and it comes back above the next thing if there is
  still a wait.
- **Shaking:** what is hit shakes for half a second, away from the player and back. Meanwhile leaves fall from trees
  and plants, and small stones from bato and iron. `ShakeView` and `FallingBits` do this on each screen. Low graphics
  shows about a third of the parts, phones half, and players who turned on reduced motion see no shaking. Fish don't
  shake. A tree sways in the wind until its first hit, and only shakes once the server gave it a cut trunk, so
  the two never move the same parts.
- What a spot gives and how fast stay the same. The piece goes in the bag when the swing starts, and the chip
  comes off when the tool hits, a quarter of a second later.
- The server carves the 54 models for this once, right after the island is built. A tree that nobody touched looks
  and costs the same as before.

### Kinds of fish

Every fish and shellfish is an item with its own name since 2026-12-29, so the merchant can pay more for some and ask for
others. They are listed in `Config/Fish.luau`. `Config.items[id].fish` is the price group, and Phase 7 sets the prices:

| Group | Kinds | Agreed price |
| --- | --- | --- |
| `Common` | Tilapia, ayungin, biya, martiniko, bangus, clownfish, halaan, tahong | 5 |
| `Medium` | Dalag, hito, igat, ulang, lapu-lapu, maya-maya, loro, alimasag, banagan | 15 |
| `Big` | Tuna | 40 |
| `Golden` | Golden tilapia (`GoldenTilapia`) | 200 |

- Which kind is in which group is our choice **(call)**.
- **Golden tilapia:** each new tilapia has a chance of 2% to be a golden one **(call)**. It gives one piece, and can't be
  eaten or cooked, so nobody loses it by mistake.
- **Cooking and eating:** any other kind works as before. Cooking takes the cheapest first. `itemUsed` still says `Fish`,
  so Survival doesn't change.
- `Fish` stays as an item for whatever gives a fish without a kind.
- **For Phase 4:** the baul's list, `baulItems` in `Config/Building.luau`, needs these ids, or fish can't be stored.

### The rare carnation

Holding **Kunin** (F) for a second at the carnation picks it (`RareFind`). Whoever is first gets it, so it can be
found once per match. It goes in the bag as a keepsake: it takes no room, can't be thrown away and does nothing.
Nothing on it shines while it stands in the grass. There is one short sparkle when it is picked. The brother asked for
this after test 8, where it sparkled all the time.

Both brothers agreed on the reward on 2026-12-29: 2,000 saved money, once per player, ever. Phase 7 pays it and saves
that it was claimed. It needs no new function: `Inventory.count(userId, "Carnation")` is 1 for whoever found it, until
the end of the run, also when they died or left.

### How many spots are used

Trees are 0.7 to 1.5 times the size of their model, bato and iron 0.7 to 1.3 times, and the rest 0.6
to 1.4 times. Bigger ones give more, which the brother asked for: 6 to 14 kahoy, 6 to 10 bato, 7 to 13 iron,
3 to 7 kogon, 2 to 4 strawberries, 1 to 3 kamote and 1 to 3 fish. The Kunin button says if a spot is small,
medium or large. The average stays the number in the
table, so the island gives as much in total as before.

The island has 2,650 spots, enough for 40 players. We use only part of each list:

`share = minimum + (1 - minimum) x players / 40`, with a minimum of 60% for trees, 60% for fish, 10% for iron and
25% for the rest. The brother asked for more trees after his first test.

| Players | Trees | Bato | Iron | Kogon |
| --- | --- | --- | --- | --- |
| 1 | 854 | 97 | 5 | 121 |
| 10 | 980 | 158 | 13 | 197 |
| 20 | 1,120 | 225 | 22 | 282 |
| 40 | 1,400 | 360 | 40 | 450 |

- Spots are added as players arrive, and never removed when someone leaves.
- **Iron is meant to be scarce.** In a full match it grows back at about 1.7 per player per minute, so about
  130 each over the roughly 80 minutes without a typhoon, if nobody misses any. The cave floods in typhoons.
- **Growing back under a house:** before something grows, the server checks that the space is free. If a
  house or player is there, it moves to an unused spot. If there is none, it tries again later.

## Items

The bag holds **100**. Every resource, food, torch and campfire takes 1 space. Tools and store gear take none
and can't be thrown away. A player can throw away the rest to make room, and it disappears **(call)**.
Teammates share through the storage box from Phase 4.

| Item id | Shown as | Made from | Near a lit siga | Lost on death |
| --- | --- | --- | --- | --- |
| `Kahoy`, `Bato`, `Iron`, `Kogon` | Same | Gathered | | Yes |
| `Pako` x5 | Pako | 1 iron, 1 kahoy | Yes | Yes |
| `Yero` x1 | Yero | 2 iron, 1 kahoy | Yes | Yes |
| `Brace` x1 | Bakal na brace | 2 iron | Yes | Yes |
| `Strawberry`, `Kamote`, `Fish` | Same | Gathered | | Yes |
| `CookedKamote`, `CookedFish` | Nilagang kamote, Inihaw na isda | 1 of the raw food | Yes | Yes |
| `Sulo` | Sulo (torch) | 3 kahoy, 2 kogon | | Yes |
| `Siga` | Siga (campfire) | 10 kahoy | | Yes |
| `PalakolBasic` | Palakol | Everyone starts with it | | No |
| `PalakolBato` | Stone palakol | 10 kahoy, 10 bato | | No |
| `PalakolIron` | Iron palakol | 10 kahoy, 10 iron | Yes | No |
| `PikoBato` | Stone piko (pickaxe) | 10 kahoy, 10 bato | | No |
| `PikoIron` | Iron piko | 10 kahoy, 10 iron | Yes | No |
| `Martilyo` | Martilyo (hammer) | 10 kahoy | | No |
| `Balde`, `BaldeTubig` | Balde, empty or full | 10 kahoy | | No |
| `Radyo`, `Flashlight`, `Medkit`, `Kapote`, `Salbabida` | Same | Bought in Phase 7 | | No |

- The hammer needs only kahoy, so someone living on low ground isn't forced into the hills first.
- **Siga:** placed on the ground in front of the player. It burns for 4 minutes, about one night, and each
  player can have 2 lit. Nothing collides with it, so it can't block a door, and it never sets a house on
  fire. Anyone can cook or melt at it.
- **Sulo:** gives light in the hand for 4 minutes, then is gone.
- **Balde:** filled at the river with the same Kunin button. Using it empties it and announces it, and
  Phase 5 makes the splash work. Close to a burning house, Kunin becomes **Throw water**, and without water it says what
  to do (2026-12-31).

## Files

Files marked * don't touch Roblox objects, so they get automated tests.

| File | Job |
| --- | --- |
| `src/shared/Config/Resources.luau` * | Every number above: resources, items, recipes, limits |
| `src/shared/Resources/Bag.luau` * | Adding, taking, the limit, what is lost on death |
| `src/shared/Resources/Crafting.luau` * | Whether a recipe can be made, and its result |
| `src/shared/Resources/Gathering.luau` * | Best tool, seconds per piece, bonus fractions |
| `src/shared/Resources/ChipShapes.luau` * | What trees, rocks and plants look like after each hit |
| `src/shared/Resources/SwingPose.luau` * | How far the arm has turned at each moment of a swing |
| `src/shared/Resources/ShakePose.luau` * | How far something leans after a hit, and how its parts fall |
| `src/shared/Resources/SpotShare.luau` * | How many spots to use for a number of players |
| `src/shared/Resources/RegrowQueue.luau` * | Which spots are due to grow back |
| `src/shared/Resources/PropShapes.luau` * | What the tools, torch and campfire look like |
| `src/shared/Resources/Messages.luau` * | What the server and the screens send each other |
| `src/island/server/Inventory/init.luau` | The agreed functions, and starting everything |
| `.../Inventory/Requests.luau` | The only place that listens to clients. Checks every value |
| `.../Inventory/Bags.luau` | Everyone's bag, and telling them what is in it |
| `.../Inventory/Spots.luau` | Which spots are in use, what is left in them, growing back |
| `.../Inventory/SpotModels.luau` | Puts a tree, rock or plant on a spot, with its solid part |
| `.../Inventory/PropModels.luau` | Makes the tools, torch and campfire from their shapes |
| `.../Inventory/UseItem.luau` | What using an item does |
| `.../Inventory/Fires.luau` | Placing, burning out and removing campfires |
| `.../Inventory/HeldItem.luau` | The tool or torch in the player's hand |
| `.../Inventory/Swings.luau` | Tells players nearby that someone swings |
| `.../Inventory/RareFind.luau` | Picking the carnation |
| `.../Inventory/Where.luau` | Where a living player is |
| `.../Inventory/DebugTools.luau` | What the test buttons do |
| `src/island/client/Inventory/init.luau` | Starts the screens below, and shows notices |
| `.../client/Inventory/BagData.luau` | What this player carries |
| `.../client/Inventory/Gather.luau` | The Kunin button |
| `.../client/Inventory/NearSpots.luau`, `HouseFire.luau` | Finds the nearest spot, and a burning house close by |
| `.../client/Inventory/SwingView.luau` | Moves the arm of everyone who swings |
| `.../client/Inventory/ShakeView.luau` | Shakes what they hit |
| `.../client/Inventory/RareSparkle.luau` | The sparkle when the carnation is picked |
| `.../client/Inventory/FallingBits.luau` | Leaves and small stones that fall off it |
| `.../client/Inventory/CooldownRing.luau` | The ring that shows when the next hit is ready |
| `.../client/Inventory/ChipBits.luau` | The little pieces that fly off |
| `.../client/Inventory/BagScreen.luau` | Bag and crafting screen |
| `.../client/Inventory/SpeedTest.luau` | Testing only: measures how smoothly the game runs |
| `.../client/Inventory/TestButtons.luau` | Testing only: bigger bag, free items, fast growing, fake requests |
| `tests/Resources.spec.luau`, `tests/Chips.spec.luau` | Tests for the files marked * |

## How the agreed functions work

| Function | Behavior |
| --- | --- |
| `give` | Adds what fits and returns that number. A tool the player already has returns 0 |
| `take` | All or nothing |
| `count` | How many they carry |
| `clearCarried` | Clears everything marked "Lost on death" |
| `itemUsed` | Fires after the server accepts the use. Food is already gone from the bag by then |

An unknown item id, or an amount that isn't a whole number above 0, raises an error, so a typo is noticed.
Bags are kept by user id, so leaving and rejoining keeps everything.

## Stopping fake requests

The client can send only these. It never sends an amount gathered, a price or a position.

| Request | The server checks |
| --- | --- |
| Gather this spot | The spot exists and has some left, the player is alive and close enough (8 to 12 studs, plus 4 for a moving player), has the tool, has room, and enough time passed since the last swing |
| Fill the balde | The player stands at the river and has an empty balde |
| Craft this recipe, 1 to 10 times | The recipe exists, the count is a whole number in range, they have everything, the result fits, and a lit siga is within 12 studs if needed |
| Use this item | The item can be used and they have one. A siga also needs dry ground and a free place |
| Throw away this many | They have that many, and it isn't a tool or gear |

- A player can send at most 12 requests a second. Extra requests are ignored.
- Checking and changing the bag happen in one step with no waiting in between, so two fast requests can't
  spend the same kahoy twice.

## Order of work

Each step is one or more commits that work on their own.

1. **Config, `Bag`, `Crafting`, `Gathering`.** Tests first: full bag, not enough, tool order, every recipe
   uses real items, Minero fractions.
2. **`Inventory` functions and `Requests`.** Test: bad values are refused.
3. **`SpotShare`, `RegrowQueue`, `Spots`, `SpotModels`.** Everything appears on the island and grows back.
   Turn off the Phase 2 markers.
4. **Gathering on screen.** Test in Studio: every resource, with keyboard and with the phone view.
5. **Bag and crafting screen.**
6. **Siga, melting, cooking, sulo.**
7. **Balde.**
8. **Two-player check, fake requests, then a real phone.**
9. **Full check** against the table below, then set the status and ask before merging.

## Checking "Done when"

| Done when | How we check it |
| --- | --- |
| Two players can gather | Studio with 2 players: both gather all 7 resources, and both see a tree disappear and grow back |
| They can craft every tool | Start with only the basic axe and make all 6 others, without the free items |
| They can make pako and yero | Mine iron, place a siga, melt both |
| Nobody can get items by faking requests | Automated tests, plus a Studio button that sends about 20 bad requests: too far, too fast, negative, huge, not a number, unknown item. The bag must not change |

Also checked: rejoining keeps the bag (in the published game, because Studio can't test it), and the island
still runs smoothly on a phone.

## Keeping it light

- Two parts per spot and three per tree, so about 6,400 parts in a full match, all anchored. Streaming loads only what is near.
- One loop on the server for everything that grows, with at most 4 milliseconds of work every 0.1 seconds. No
  loop or script per tree.
- The client looks for the nearest spot 5 times a second, only in the squares around the
  player. Things further than 600 studs away aren't loaded.

## Needed from the owner

1. **New functions in `Contracts.luau`.** Agreed by both, and in `main` since 2026-12-25:
   - `Inventory.getFires(): { Model }`: every lit siga. Phase 6 uses it for warmth. Phase 5 uses it to
     put out the ones under water, by destroying them.
   - `Match.canAct(userId): boolean`: check it before letting a player gather or craft. Phase 6 turns it off
     with `Match.setCanAct` while a player is knocked down. It replaces the `Inventory.setCanAct` this plan
     asked for, because Phase 4 needs the same switch.
2. **Phase 4, item ids:** use the ids in "Items" for building costs and check for `Martilyo` with `count`. The
   storage box can read each item's group from `Config/Resources.luau`.
3. **Phase 4, costs:** with the basic axe a player cuts at most 60 kahoy a minute, before walking. There are
   about 8 minutes before the first typhoon, so a first small house should cost around 100 kahoy or less.
4. **Phase 4, placing:** treat a standing tree or rock as something in the way.
5. **Phase 6:** decide how much each food fills, and make cooked food warm the player.

## Risks

- **Amounts are guesses** until Phase 4 sets building costs. Tune both together after round 2.
- **Long walks:** the island is wider than first designed. Beach to iron cave is about 45 to 100 seconds in a
  straight line, more on the slopes. If trips feel too slow, raise the bag limit first.
- **Many parts on phones:** if the forest is slow, use 2 parts per tree and stream a shorter distance.
- **Crowded cave:** 40 players share two rooms. If it feels unfair, make iron grow back faster.
