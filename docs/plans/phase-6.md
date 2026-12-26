# Phase 6 build plan: Survival and match end

Status: approved by the owner on 2026-12-25, and the brother agreed to the shared functions below. They are in
`Contracts.luau`, and Phase 3 is merged, so building has started.

**Changed on 2026-12-26:** a match now has 50 days, see [the plan](fifty-days.md). The last week starts on Day 43 and the
last typhoon is number 9. The sky no longer has its own 10 minutes: it follows the calendar, so every day is light for 60%
and then dark, and goes by slowly in a typhoon. `Sky.hourAt` and `Sky.isNight` take the share of the day that is over.
`MatchStartedAt` is gone.

**Goal:** players can get hungry, cold and hurt, be helped up, die and be out, and the match ends in
a win or a loss.

**How:** the rules (hunger, warmth, falls, lives, sky) are plain math in `src/shared/Survival` with automated
tests. One server loop asks what is around each player, such as water, wind or a roof, and feeds it to those
rules. The results are attributes on each player, which the screens read.

**Design:** [Phase 6, Match timeline, and Phase 1's rejoining and End run](../superpowers/specs/2026-12-24-baguio-survival-design.md).
Choices the design doesn't settle are marked **(call)**. All numbers are starting values to tune in playtests.

**Rules for every task**

- The standards in [CLAUDE.md](../../CLAUDE.md) apply. Tests for the rules come first.
- The server decides health, lives and who wins. The client never sends an amount.
- One loop for all players, twice a second. Falls are checked 10 times a second. Nothing runs per item or piece.
- Everything is kept by user id, so leaving and coming back changes nothing.

## How it plays

1. A small row at the top shows health, hunger and lives. Warmth and air appear only when they aren't full.
2. At zero health a player falls down for 30 seconds. Anyone can hold **Tulungan** (help) for 3 seconds to get
   them up. **Give up** skips the wait, which helps solo players **(call)**.
3. Without help they lose a life. They watch others until they come back at their house or the beach.
4. After the third life, or any death from Day 294, they are out. They can keep watching or go to the lobby.
5. Whoever is alive when the last typhoon ends wins.

## Choices the owner approved

1. **Rain makes you cold too, only slower than water (call).** The design says only water does. But then
   standing outside in a weak typhoon would be safe, and nobody would need a house for Signals 1 and 2.
2. **Coming back:** at home if it stands and is above the water, otherwise at the beach. If the beach is still
   flooded, the player waits until the water is gone (call).
3. **Leaving while knocked down counts as dying (call),** so nobody can escape it by leaving.
4. **Rejoining puts you where you left (call),** not at home, so leaving isn't a free trip.
5. **You must be in the match when it ends to win (call).** Someone knocked down at that moment still wins.
6. **Falling pieces hurt only your own team on a calm day (call).** In a typhoon they hurt everyone. Otherwise
   a team could drop its own roof on a visitor.
7. **"End my run"** sits next to "Back to lobby" and asks again before it does anything. Nobody can undo it.

## Numbers

Health, hunger, warmth and air go from 0 to 100. Losses add up.

| What | Effect |
| --- | --- |
| Hunger | Full to empty in 15 minutes |
| Empty hunger | Health from full to empty in 5 minutes |
| Water at the knees or higher | Warmth gone in 30 seconds |
| Typhoon rain, outside (call) | Warmth gone in 3 minutes |
| Night, or bundok | Warmth goes 1.5 times as fast. Both together: 2.25 times |
| Empty warmth | Health from full to empty in 3 minutes |
| Indoors, or within 12 studs of a lit siga, and out of the water | Warmth full in 20 seconds |
| Dry, but outside | Warmth full in 40 seconds |
| Head under water | Air gone in 20 seconds, then 10 health a second. Air is back 5 seconds after coming up |
| Wind outside, strength 3 / 4 / 5 | 0.5 / 1 / 2 health a second. Nothing at 1 and 2 |
| Falling | The first 16 studs are free, then 2.5 health for each stud. Nothing when landing in water |
| A falling piece above you | 20 health, at most 60 every 3 seconds |
| Landslide | 80 health |
| Getting better | 1 health a second, while indoors, with hunger above 25 and warmth above 0 |
| Helped up | 30 health, and at least 30 warmth and full air |
| Coming back after dying | Full health and warmth, hunger at least 50 |
| Return on a calm day | 30 seconds |
| Away during last-week typhoons | More than 60 seconds in total counts as dying |
| Day and night | 6 and 4 minutes. A match starts in the morning |

"Outside" for rain and wind means not indoors and not in the cave. A siga keeps you warm, but not in the
water, and since 2026-12-26 rain puts it out when it has no roof.

| Used | Hunger | Also |
| --- | --- | --- |
| Strawberry | 5 | |
| Fish, raw | 8 | |
| Kamote, raw | 12 | |
| `CookedKamote` | 30 | 50 warmth |
| `CookedFish` | 35 | 50 warmth |
| `Medkit` | | 60 health, for whoever within 10 studs has the least, or yourself |

A match uses up about 800 hunger, or about 25 cooked meals.

**Class bonuses** are multipliers from `Classes.getBonus`, 1 without a bonus. `WaterWarmth` multiplies how fast
water cools, `WindResist` multiplies wind damage, `Breath` multiplies how long air lasts, and `HealAmount`
multiplies what a medkit or helping up gives. Phase 7 picks the values.

## To agree with the brother first

These change `Contracts.luau`, so both of you say yes first. They go into `main` by themselves.

```lua
Match.getBeach(userId: number): CFrame               -- this player's place on the beach
Match.spawn(userId: number, at: CFrame)              -- Survival decides when. Match stops spawning by itself
Match.retire(userId: number)                         -- to the lobby for good, no Rejoin

Typhoon.landslideHit: Signal<number>                 -- user id, once for each player caught in a landslide

Survival.runOver: Signal<{ userId: number, won: boolean }>   -- once per player. Phase 7 saves the money then
```

- **`Typhoon.getWaterDepth(position)`** should mean: how far that exact point is under the flood, 0 if it's above
  the water. Survival asks at the knees and the head, and Building's raised floors must count as dry. It covers
  only the flood. Survival looks for the river and sea itself.
- **Phase 3, food:** let players eat only when the player's `Hunger` attribute is below 95, so food isn't wasted.
  `Medkit` should be used up like food and fire `itemUsed`.
- **Phase 5, sky:** Phase 6 sets `Lighting.ClockTime`, `Brightness` and `Ambient`. For dark clouds and rain, use
  `Atmosphere`, clouds and color effects, so the two don't fight.
- **Phase 5, last typhoon:** `Typhoon.ended` fires with `number = 10` for it. That ends the match.

**For Phase 7 (owner):** pay each typhoon inside `Typhoon.ended` without waiting. Survival brings dead players
back and ends the match 3 seconds after it, so they aren't paid for a typhoon they died in.

## What other systems can read

Attributes on each `Player`, written only by Survival:

| Attribute | Value |
| --- | --- |
| `Health`, `Hunger`, `Warmth`, `Air` | 0 to 100, whole numbers |
| `LifeState` | `Alive`, `Down`, `Dead` or `Out` |
| `Lives` | 3 to 0 |
| `StateEnds` | Server time when being down, or waiting to come back, ends. 0 when that isn't known yet |
| `HurtBy` | What took the most health lately, as a `DamageCause`. Empty when nothing did |

`Survival.isAlive` is true for Alive and Down.

## Files

Files marked * don't touch Roblox objects and get automated tests.

| File | Job |
| --- | --- |
| `src/shared/Config/Survival.luau` * | Every number above |
| `src/shared/Survival/Vitals.luau` * | Hunger, warmth, air and health over time, food, healing |
| `src/shared/Survival/Falls.luau` * | Turns heights over time into fall damage |
| `src/shared/Survival/Sky.luau` * | The time of day, and whether it's night |
| `src/shared/Survival/Run.luau` * | One player's lives: alive, down, dead, out, and time away |
| `src/shared/Survival/MatchEnd.luau` * | Who won, and whether the match is over |
| `src/island/server/Survival/init.luau` | The agreed functions, the loop, and starting everything |
| `.../Survival/Around.luau` | Water, wind, roof, fire, night and area at a player. Also the test buttons' fake weather |
| `.../Survival/Bodies.luau` | Characters: spawning, lying down, vanishing, falls, dying by accident |
| `.../Survival/Helping.luau` | The Tulungan prompt |
| `.../Survival/Hazards.luau` | Falling pieces and landslides |
| `.../Survival/Requests.luau` | The only place that listens to clients. Checks every value |
| `.../Survival/DebugTools.luau` | Test buttons, only while `Debug.enabled` is on |
| `src/island/client/Survival/` | `init` (start), `Bars`, `DownScreen`, `WatchScreen`, `Sky`, `TestButtons` |
| Changed: `Match/init.luau`, `Match/Spawner.luau`, `Match/Roster.luau`, `MatchRecords.luau` | Spawning on request, and leaving for good |
| Changed: `src/island/client/Match/init.luau` | "End my run" in the Back to lobby card |

## Task 1: The rules over time

`Config/Survival.luau`, `Vitals.luau`, `tests/Vitals.spec.luau`

```lua
type Vitals = { health: number, hunger: number, warmth: number, air: number }
type Around = {
	isInWater: boolean, isUnderWater: boolean, isInRain: boolean, isIndoors: boolean, isNearFire: boolean,
	isNight: boolean, isOnBundok: boolean, wind: number,          -- wind is already 0 indoors and in the cave
}
type Bonuses = { waterWarmth: number, windResist: number, breath: number }

Vitals.new(): Vitals
Vitals.step(vitals: Vitals, around: Around, bonuses: Bonuses, seconds: number): DamageCause?   -- the biggest loss
Vitals.damage(vitals: Vitals, amount: number)                 -- stops at 0
Vitals.heal(vitals: Vitals, amount: number)                   -- stops at 100
Vitals.eat(vitals: Vitals, itemId: string): boolean           -- false when it isn't food
Vitals.helpUp(vitals: Vitals, healBonus: number)
Vitals.comeBack(vitals: Vitals)
```

Tests, stepping half a second at a time:

- 15 minutes takes hunger from 100 to 0, and 5 more minutes takes health to 0 with the cause `Hunger`
- 30 seconds in water takes warmth to 0, then 180 seconds takes health to 0 with the cause `Cold`
- at night in water warmth lasts 20 seconds. At night on bundok in the rain it lasts 80
- a fire in the rain warms. A fire while in water doesn't
- 20 seconds under water does no harm, and 10 more takes all health with the cause `Drowning`
- wind 3 for 100 seconds takes 50 health, and wind 2 takes none
- health returns indoors with hunger 26, but not with hunger 25, not outside, and not with warmth 0
- a `waterWarmth` of 0.8 makes warmth last 37.5 seconds in water
- `CookedFish` at 90 hunger gives 100, never more. `Kahoy` returns false
- `helpUp` with a bonus of 1.2 gives 36 health. `comeBack` with hunger 80 keeps 80, and with 10 gives 50

## Task 2: Falls and sky

`Falls.luau`, `Sky.luau` and a spec for each

```lua
type Fall = { lastY: number, topY: number?, seconds: number }
Falls.new(y: number): Fall
Falls.step(fall: Fall, y: number, seconds: number, isInWater: boolean): number   -- health to take, 0 mostly
Falls.reset(fall: Fall, y: number)                             -- after being moved by the game

Sky.hourAt(seconds: number): number                            -- 0 to 24
Sky.isNight(seconds: number): boolean
```

A fall starts when a player drops faster than 30 studs a second, and ends when they drop slower than 5. The
height counted is from the last point before it began.

Tests: a drop of 16 studs is free; 36 studs takes 50; 60 takes all; running down stairs and climbing down a
ladder take nothing; landing in water takes nothing; `reset` during a fall forgets it. The sky starts in the
morning, is night after 6 minutes, morning again after 10, and `isNight` matches 18:00 to 6:00.

## Task 3: Lives and who wins

`Run.luau`, `MatchEnd.luau` and a spec for each

```lua
type State = "Alive" | "Down" | "Dead" | "Out"
type Calendar = { isTyphoon: boolean, isLastWeek: boolean }    -- the last week starts on Day 294
type Run = { state: State, lives: number, endsAt: number?, waitsForTyphoon: boolean, secondsAway: number }

Run.new(): Run
Run.knockDown(run: Run, now: number)
Run.helpUp(run: Run): boolean                                  -- false when they aren't down
Run.die(run: Run, now: number, calendar: Calendar)             -- a life less, then Dead or Out
Run.typhoonEnded(run: Run, now: number)
Run.step(run: Run, now: number, calendar: Calendar): "Die" | "Return" | nil
Run.away(run: Run, seconds: number, calendar: Calendar): boolean   -- true when they have been away too long
Run.canReturn(home: boolean, isHomeWet: boolean, isBeachWet: boolean): "Home" | "Beach" | nil

type Person = { userId: number, state: State, isHere: boolean, hasEnded: boolean }
MatchEnd.winners(people: { Person }): { number }
MatchEnd.isOver(people: { Person }, secondsWithoutAnyone: number): boolean
```

The match is over early when nobody who is still in it is here. It waits 60 seconds first if someone could still
come back **(call)**, so one short disconnect doesn't end it.

Tests:

- down for 30 seconds asks to die; helped up at 29 doesn't, and keeps 3 lives
- dying on a calm day returns after 30 seconds. Dying in a typhoon waits until it ends, then returns
- someone who dies on a calm day still returns after 30 seconds if a typhoon starts meanwhile
- the third death is `Out`. A first death in the last week is `Out` too
- someone who died before Day 294 still returns after it
- 61 seconds away in a last-week typhoon is too long, also as 31 + 30. On a calm day, or in typhoon 8, time away
  counts nothing
- a dry home wins over the beach; a wet home gives the beach; both wet gives nil
- winners are the Alive and Down who are here and haven't ended their run
- everyone out: over at once. One alive but away: over after 60 seconds. One alive and here: not over

## Task 4: Match hands over spawning

`Match/init.luau`, `Spawner.luau`, `Roster.luau`, `MatchRecords.luau`, with tests for the last two

- `Match.spawn` and `getBeach` replace the respawn after 5 seconds, and `Joining.respawnTime` goes away.
- `Match.retire` makes `roster:arrive` refuse the player, `isAway` false, and removes the lobby's Rejoin with a new
  `records:forget(userId)`. **`getTeam` still lists them,** because a house belongs to the lowest user id of its
  team and must stay with the teammates.
- Survival spawns players on `playerJoined`.

Tests: after `retire`, `arrive` is false, `isAway` is false and `getTeam` hasn't changed; after `forget`, `findFor`
is nil, and `forget` survives a failing store.

Studio test: joining still puts teams together on the beach.

## Task 5: Bodies, the loop and the bars

`init`, `Around`, `Bodies`, `Hazards`, client `Bars` and `Sky`

- The knees are 2 studs above the feet. River and sea are found by reading the terrain at that point.
- Our health is separate from Roblox's. The character's own `Humanoid.Health` stays full, so only our rules count.
  The reset button is off. If a character still dies by itself, such as by falling out of the world, that counts
  as dying.
- A knocked-down player lies still with `PlatformStand`, so wind and water can still move them. `Match.setCanAct`
  turns off gathering and building.
- Falls are reset every time the game moves a player.
- Hazards: a piece from `Building.pieceFell` hits players under it, up to 12 studs below, using the limits above.
- Nights are dark but not black. Clients work out the sky from one start time, so nothing is sent each second.

Studio test, with the test buttons: hunger, water at the knees and over the head, wind 3 and 5, rain, night, a fall
from 3 storeys, and a collapse. The right bar moves and the reason shows. Going indoors heals.

## Task 6: Down, dead, out and watching

`Helping`, `Requests`, client `DownScreen` and `WatchScreen`

| The client can ask | The server checks |
| --- | --- |
| Give up | They are down |
| Watch this player | The asker is Dead or Out. The other one is Alive or Down, and here |
| End my run | They are in the match and haven't ended it. The screen asks twice |

- Every request has a limit per second. Helping checks the distance again, and that the helper is Alive.
- Dying clears carried items with `Inventory.clearCarried`, fires `died`, and removes the character.
- Watching sets the player's `ReplicationFocus` on the server, because the island streams in only near you.
  Teammates come first in the list. If the watched player dies or leaves, it moves to the next one.
- Rejoining while Dead or Out goes straight to watching.

Studio test with 2 players: help each other up; let 30 seconds pass; give up; lose all 3 lives and watch.

## Task 7: Ending the match

`init`, `Match` screen, `MatchEnd`

- When typhoon 10 ends, the winners are noted at that moment. 3 seconds later `runOver` fires for everyone who
  hasn't had it yet, then `Match.finish(winners)`.
- When nobody is left, the same happens with no winners.
- `runOver` fires once per player: when they are out, end their run, or the match ends. Never twice.
- Ending a run removes the character, fires `runOver`, then calls `Match.retire`. The house stays. During a typhoon
  that typhoon pays nothing, because the player is gone when it ends.
- Out players who go to the lobby are also retired, so the lobby doesn't offer a useless Rejoin.
- If the trip to the lobby fails after ending a run, the player stays Out, can watch, and can try again.

Studio test: "Last typhoon ends" shows "You survived!" to the living and "Match over" to the rest. Everyone out ends
the match.

## Task 8: Full check

- **Fake requests:** a test button gives up while standing, watches while alive, watches nobody, and sends numbers
  and tables. Nothing may change.
- **40 players:** the loop runs on 40 made-up players in the simulation. Aim for under 2 milliseconds a round.
- Studio with 2 players, then the published game with 2 players and a phone: leave and rejoin while hurt, while down
  and while dead; end a run and see no Rejoin in the lobby.
- After Phase 5 merges: a sped-up match from Day 1 to a win, and one to a loss.

## Checking "Done when"

| Done when | How we check it |
| --- | --- |
| Every cause of damage works | Tests from Tasks 1 and 2, then each test button. Landslides need Phase 5 |
| A player can be helped up | Two players in Studio, and again in the published game |
| Use all 3 lives and be out | Give up 3 times, then watch |
| A sped-up match ends in a win and in a loss | Test buttons first, then the real clock once Phase 5 is merged |

## Easy to miss

Each of these has a check in the task named.

1. The connection drops for a few seconds while everyone else is out: the match waits (Task 3).
2. The beach is still under water when a player should come back: they wait instead of drowning (Task 3).
3. Someone leaves while knocked down, or during the last typhoon: they can't escape or win by it (Tasks 3 and 8).
4. The oldest teammate ends their run: the team keeps its house and baul (Task 4).
5. The last two players die at the same moment the last typhoon ends: the server decides once (Task 7).

## Changed while building

- **One life instead of three.** The owner changed this on 2026-12-25, after the first Studio test. Whoever dies is
  out for good. Everything in this plan about 3 lives, the state `Dead`, coming back at home or on the beach, and
  the last-week rule for dying is gone. Being knocked down and helped up stays. **Give up** asks for a second
  press.
- **The bars are at the bottom,** in the middle on a phone and at the left on a computer. The top row is full of
  buttons there.
- **The river and sea come from the island's shape** (`Survival/Water.luau`) instead of reading the terrain, which
  is exact and faster.
- **Watching asks for the next or previous player** instead of naming one, so there is nothing to fake.
- **A drop much faster than gravity isn't a fall,** because then the game moved the player, like the test buttons do.
- **A medkit comes back** when nobody nearby is hurt.
- **Rejoining puts you on the beach** if someone built a house where you left, because its door may be
  locked.
- Two more files with tests: `Collapse.luau` (who a falling piece hits) and `Watching.luau` (whom to watch).

## Not included

Pushing players with wind and water, and the landslides themselves (Phase 5). Money, saving it, selling the medkit,
the kapote and salbabida effects, and faster swimming and climbing (Phase 7). Sounds and tips (Phase 8).

## Risks

- **Phase 5 is built at the same time.** Until it merges, weather comes from test buttons. The real check of Phase 6
  comes after both are in `main`.
- **Falls are measured on the server,** which sees players move a bit late. If a laggy phone player gets hurt on
  stairs, raise the free height first.
- **Too much at once:** water, wind, cold and collapse add up. If players go down in seconds during Signal 5, lower
  the wind first.
