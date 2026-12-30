# Build plan: Phase 7, money, store and radio

Status: the first part is in `main` and tested in Studio. It was part 4 of [50 days](fifty-days.md). The second part, below,
was approved by the owner on 2026-12-29, passed its test in Studio, and is in `main`. Open: the six game passes, and the published game.

Rules: [the design](../superpowers/specs/2026-12-24-baguio-survival-design.md), Phase 7. Numbers: `Config/Money.luau` and
`Config/Classes.luau`.

## Built

- **Pay:** each typhoon pays everyone who is alive and in the match, once. Being knocked down still counts as alive.
- **Store:** a prompt at the shop spot opens it while the merchant sells: `Radyo` 150 and 4 `Brace` for 100. If not all of
  it fits in the bag, nothing is sold. Another good only needs a line in the config, and its item in `Config/Resources`.
- **Radio:** tells only its owner what is coming. The panel opens by itself for news, with the "Radyo" button, or with
  "Use" in the bag.
- **Test buttons:** "Money tests" has free money, the next class and fake requests. The lobby has "Free money (test)".

| Where | What |
| --- | --- |
| `src/shared/Money` | The rules, with tests in `Money.spec` and `Forecast.spec` |
| `server/Money` | `Accounts` money and pay, `Shop` prompt and buying, `Radio` news, `Requests` checks clients |
| `client/Money` | `Balance` label and messages, `StoreScreen`, `RadioScreen` |

Choices **(call)**:

- "May namumuo" doesn't say how strong the typhoon will be, or exactly when it starts.
- Without news the radio says so. It is quiet during a typhoon.
- Someone who is out no longer gets news.

## Tested in Studio for the first part

- The money label next to the day, the store and the radio on a computer and on a small phone.
- The prompt: only near the merchant, and gone from the siren until the merchant is back.
- Buying, with too little money and with a full bag. "Fake requests" away from the store: both snapshots are the same.
- The radio before a typhoon, before a drought, after Typhoon 8, and after leaving and rejoining. A second player without a
  radio sees nothing.
- The pay after the last typhoon shows before the match ends.

# Second part: saved money, classes and the other gear

## What players get

- **Saved money:** what is left at the end of a run goes to the player's lobby money, plus 2,000 for a win. A whole match
  won pays about 6,400 to 7,050 in total, before spending. Someone who dies halfway takes home much less.
- **Classes:** a "Class" button in the lobby opens the 7 classes, with the saved money on top. Each has a price in money
  and a price in Robux, and a "Use" button once it is owned. The class is locked when the trip to the island starts.
- **Gear:** four more goods at the merchant.

### Classes

All of these are **(call)**, within the 15-20% of the design. Robux prices are the owner's decision.

| Class | Money | Robux, proposed | Bonus |
| --- | --- | --- | --- |
| Survivor | Free | Free | None |
| Medic | 3,000 | 79 | Helping someone up and medkits heal 20% more |
| Weather Watcher | 3,000 | 79 | The radio tells its news 20% earlier |
| Mangingisda | 4,000 | 99 | Swims 20% faster, 20% more air, gets cold 20% slower in water |
| Minero | 4,500 | 119 | 20% more bato and iron |
| Mountaineer | 5,000 | 129 | 20% faster uphill and on ladders, feels the wind 20% less |
| Karpintero | 6,000 | 149 | Building and upgrades cost about 15% less, repairs 20% faster |

- Karpintero gets 15% on materials, not 20%, because amounts are whole numbers and 20% would become 25% on most pieces.
- Mountaineer: "uphill" is ground steeper than 10 degrees. On flat ground the class is as fast as everybody.

### Gear

| Good | Price | What it does |
| --- | --- | --- |
| Flashlight | 50 | "Use" in the bag switches it on and off. It never burns out, and leaves the hands free |
| Medkit | 100 | Already works: 60 health for whoever nearby has the least |
| Kapote | 150 | Rain takes 25% less warmth. Works while it is in the bag |
| Salbabida | 200 | The flood carries you half as fast. Works while it is in the bag |

- With a kapote, full warmth lasts 4 minutes in the rain instead of 3. In a long rain that still costs about 70 of 100
  health, so nobody can replace a house with it. It does nothing against wind or in water.

## How saved money stays safe

One record per player in a Roblox data store, which both places can reach: money, owned classes, chosen class, and the ids of
the last 20 matches that paid.

- **Never twice:** the money, and the match's id that proves it was paid, change in one step. Trying again after an unclear
  error does nothing if the first try worked. An island server runs one match, so it makes the id itself.
- **Never lost on leaving:** the money belongs to the match, not to the player's connection. Whoever left is paid when their
  run is over. When everybody left, the server first saves and then closes.
- **Failed saves** are tried again until they work. A closing server has 30 seconds.
- **Once a run is over** its match money is taken out in one go, so it can't be spent or paid again.
- **Every change starts from what is stored**, never from what a server remembers. So two servers can't undo each other, and
  a player whose record didn't load is never written over with an empty one.
- **Buying a class** checks and takes the money, and gives the class, in the same step.
- **Test money stays out:** while `Debug.enabled` is on, and always in Studio, a separate store `PlayersTest` is used. The real
  store starts empty at launch.
- **No lock on one server (call):** libraries like ProfileStore let one server at a time own a player's data. Here a match can end
  while the player is in the lobby, so both must be able to change it. That is safe, because every change is one small step
  on what is stored.
- **A version number** in each record, so a later change can read old ones.
- **Not covered (call):** if Roblox's server itself crashes, that match and its money are gone.

## How classes travel

- The lobby server writes each player's class in the match record, next to the teams. The island reads it there. It can't be
  faked, unlike the data that travels with a player, and a rejoin gets the same class.
- Robux classes are game passes. The lobby asks Roblox if the player owns one and never saves the answer, so a refund ends
  it. The owner makes six passes on the Creator Dashboard, and their ids go in the config. Without an id, the Robux
  button is hidden.
- If a player's record doesn't load, they can play as Survivor, and the panel says so.

## Files

| Where | What |
| --- | --- |
| `Config/Classes.luau` (new), `Config/Money.luau` | Prices, pass ids and bonuses. Win bonus, goods, gear |
| `src/shared/Save/Record.luau` (new) | The rules: pay a match, buy, choose. No Roblox objects |
| `src/shared/Save/Saves.luau`, `SaveStore.luau` (new) | Trying again, and the data store. Split like `MatchRecords` and `MatchStore` |
| `src/shared/Classes/Bonus.luau` (new) | Which class gives which bonus |
| `MatchRecords.luau`, `server/Match` | The classes in the match record, and `getClassId` for real |
| `lobby/server/Profiles.luau` (new), `Lobby`, `LobbyRemotes` | Load, buy, choose, passes, and the lock |
| `lobby/client/ClassPanel.luau` (new) | The panel and the saved money |
| `server/Money/Savings.luau` (new), `Accounts`, `Wallets` | Win bonus, closing the wallet, saving, and waiting before the server closes |
| `server/Money/Flashlight.luau` (new) | The light |
| `server/Classes`, `client/Classes` (new) | `getBonus` for real. Swimming and uphill speed, on the player's own device |
| `src/shared/Classes/Speed.luau` (new) | Who moves faster, and where |
| `Survival/Vitals`, `server/Survival` | The kapote |

`Contracts.luau` doesn't change.

The salbabida is one line in the brother's `client/Typhoon/Pushing.luau`, where the flood carries people. He agreed on 2026-12-29.

## Order

Each step is tested, checked and committed by itself. Rules get their tests first.

1. **Saving:** the record rules, the store, the win bonus, and paying out at the end of a run.
2. **Lobby:** saved money, and the class panel with buying and choosing.
3. **Classes on the island:** the match record, `getBonus`, and the two speeds.
4. **Gear:** flashlight, medkit, kapote, salbabida.
5. **Robux:** the passes, once the owner has made them. Everything else works without this step.
6. **Studio test,** then the published game.

## Tests

Outside Studio:

- The same match paid twice, ten times, and after an error that hid a success: the money arrives once.
- Two matches at once, and a match that ends while the player buys a class in the lobby.
- Buying with too little money, twice, and a class that doesn't exist. Choosing one that isn't owned.
- Broken or old records. A store that fails always, sometimes, or after it saved.
- Every bonus is within 15-20%, and every class has a name, a price and a bonus that a system uses.
- A long rain with a kapote and no roof still takes most of someone's health.

In Studio, on a computer and a small phone: the class panel, each class bonus, each good, and 2 players with different classes.

Only in the published game, because Studio has no real match servers:

- Win, die, end the run, and leave without coming back. The lobby shows the right money each time, once.
- A solo player who leaves: the server closes, and the money still arrives.
- Leave, rejoin, and finish: paid once, and the class is the same.
- Buying a class with Robux, by the owner.

# Third part: the brother's ideas

Status: both brothers agreed to these numbers and limits on 2026-12-29. Built on 2026-12-30 and tested in the simulation, but
not in Studio yet. Pay for the lost dog still waits for the brother's branch, see "Changes in `Contracts.luau`".

## What was agreed

| Idea | Pays | Limit |
| --- | --- | --- |
| Achievement: find the carnation | 2,000, straight to saved money | Once per player, ever |
| Selling fish: common, medium, tuna | 5, 15, 40 | 100 per player from the end of one typhoon to the end of the next |
| Selling a golden tilapia | 200, outside the limit for fish | One per player per match |
| Merchant's request, such as 5 tilapia | 50% more than the normal price, outside the limit for fish | One per player per visit |
| Repairing a part of another team's house | 20 | 200 per typhoon, together with rescues |
| Helping up a fallen player | 150 | Same, and once per match for the same person |
| Finding the merchant's lost dog | 200, and 20% off in the store for one day | Once per match |
| Money in crates, and treasure | 10 to 30, and 150 to 300 | As rare as in the brother's `Config/Beach` |

Everything except the achievement goes to the match money, so it can be spent, and what is left is saved at the end.

**Why the limits:** a won match pays about 6,400 to 7,050. Without a limit, ten minutes of fishing could pay more than living
through a Signal No. 5, and friends could knock themselves down to be paid for helping. With them, typhoons stay the main pay.

## What each brother builds

| Part | Owner | Brother |
| --- | --- | --- |
| Achievements | Saving which ones are claimed, in the same step as the money | The carnation in the bag, on his branch |
| Fish and requests | Selling, prices, limits, the request | A separate item for each kind of fish. Now they are all `Fish` |
| Repairs | Letting others repair a house, and nothing else. Phase 4 | |
| Rescues | Reporting who helped whom. Phase 6 | |
| Lost dog | Pay and discount | The dog, and reporting who found it |
| Crates | Adding the money | Reporting it, and `money.isOn` |

## Changes in `Contracts.luau`

Both brothers agree first, and the change goes to `main` by itself.

- `Typhoon.moneyFound: Signal.Signal<{ userId: number, amount: number }>`. In `main`, and Money pays it. The brother turns on
  `money.isOn` once that is in `main` too.
- Both brothers agreed to these three on 2026-12-30:

  | Line | Fires | State |
  | --- | --- | --- |
  | `Building.repairedForOthers: Signal.Signal<number>` | With the user id of who finished the repair of a part of another team's house | Added, and Money pays |
  | `Survival.helpedUp: Signal.Signal<{ helper: number, helped: number }>` | When someone got a knocked-down player up | Added, and Money pays |
  | `Island.dogFound: Signal.Signal<number>` | With the user id of who found the merchant's dog | Comes with the brother's lost dog |

- **For the dog, on the brother's branch:** add `dogFound: Signal.Signal<number>` to `Island` in `Contracts.luau`, and
  `dogFound = LostDog.found` in `Island/init.luau`. Then Money needs one line in `Rewards.start()`:
  `Island.dogFound:connect(Rewards.dogFound)`.

## Built

| Where | What |
| --- | --- |
| `src/shared/Money/Selling`, `Sales`, `Wanted` | Prices, the limits, and what the merchant asks for. Tests in `Selling.spec` |
| `src/shared/Money/HelpPay` | Pay for helping, its limit, and how long the dog's discount lasts. Tests in `HelpPay.spec` |
| `server/Money/FishTrade`, `Rewards`, `Achievements` | The same on the server |
| `client/Money/FishRows`, `StoreRow` | "Sell fish" in the store |
| `server/Building/Hammer`, `Requests` | Anyone can repair any house, and nothing else |

Choices **(call)**:

- **Selling:** "Sell 1" or "All". "All" stops at the limit, so nobody gives fish away for nothing. Only raw fish, not cooked.
- **Request:** 4 to 6 of a common fish, or 2 or 3 of a medium one, in one go. It is the same for everyone and changes each time
  the merchant comes back.
- **Repairs:** pay 20 when a part is back at full health, not for each hit. The helper pays the materials.
- **Rescues:** teammates count too.
- **Dog:** only the finder gets the discount. A day is a day in the game.
- **Achievement:** the server looks every 2 seconds who has the carnation, and once more when their run is over.
- **Kinds of fish:** `Selling` and the baul read them from `Config/Resources`, so they work as soon as the brother's fish are in
  `main`. Until then there is only `Isda`, for 5.

**Test buttons** in "Money tests": free fish, a new request, a repair, a rescue, the dog and the achievement.

**To test in Studio:**

- [ ] Selling 1 and all, up to the limit, and again after a typhoon
- [ ] The request, and a new one after the merchant comes back
- [ ] The discount for one day
- [ ] The achievement: 2,000 in the lobby, and nothing the second time
- [ ] With 2 players: repairing the other's house, but not upgrading, bracing or taking it down
- [ ] With 2 players: +₱20 for that repair, and +₱150 for helping the other up, but not a second time for the same person
- [ ] The store and the martilyo on a small phone

## Still open

- **Custom class sets:** a special outfit and a matching tool look for one class, bought with saved money. Only looks, never
  power. The brother said so on 2026-12-29. Prices are open, and they come later.
- **More achievements:** the carnation grows in 1 of 10,000 matches, so almost nobody gets that one. Proposed: some that
  everyone can reach, such as the first typhoon, the first rescue and the first win.
