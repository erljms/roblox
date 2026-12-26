# Build plan: 50 days, siren tower, radio and brace

Status: building. Asked for by the owner on 2026-12-26, who says that the brother agreed and that this Claude builds all of
it, also the parts in Phases 2 and 5. The rules are in [the design](../superpowers/specs/2026-12-24-baguio-survival-design.md):
Match timeline, Phase 5 and Phase 7.

Four parts are built at the same time, each on its own files. They only meet through `Contracts.luau` and the names below.

## 1. Calendar and sky

Files: `Config/Typhoon.luau` (all but `wind` and `materials`), `Typhoon/Calendar`, `Typhoon/Messages`, `server/Typhoon/Clock` and
`init`, `Config/Survival.luau` (last week, last typhoon, day and night), `Survival/Sky`, `client/Survival/Sky`,
`server/Survival/Around` and `DebugTools`, `client/Typhoon/Notices`, their tests.

- 50 days. A typhoon takes one day, so `typhoonDays` is 1. Days without one take 120 seconds, and `longDays` goes away.
- Typhoons on Days 6, 10, 14, 23, 27, 31, 35, 45 and 50 with signals 1, 1, 2, 2, 3, 3, 4, 5, 5. Rain: 3, 3 and 3.
- Droughts on Days 18-19 and 39-40. Fire: `firstChance` 0.03 and `addedChance` 0.005, together about 30% in 4 minutes.
- `getDayShare` and `getNextDrought` for real. Screens get the share of the day from attributes, the way the flood does it.
- The sky uses the share: 0 is sunrise at 6:00. Light for `lightShare` 0.6 of the day, then night.
- The last week starts on Day 43 and the last typhoon is number 9.
- The message at the start of a typhoon also gives the wind in kph, from `Wind.kph(signal)` of part 3.

## 2. Siren tower and the shop's hours

Files: `Config/Island.luau`, `Island/SirenTower*` (new), `Island/Zones`, `Island/Scenery` if plants are in the way,
`server/Island/init`, `server/Island/Landmarks/SirenTower` (new), `ShopWeather` (new) and `ShopCampTest`,
`client/Island/SirenTower.client` (new), `client/Island/PlaceButtons`, their tests.

- The tower stands on the peak and can be seen from far away. Fence, "Bawal Pumasok" signs, and nothing to climb.
- A watchman on top looks around. From the `Siren` state on he cranks the siren until the typhoon starts.
- The siren is heard on the whole island. The sound goes up and down.
- `canBuildAt` is false near it.
- The shop camp follows the weather in real matches too, not only in Studio. `canShopSell` is true when its look is `Open`.

## 3. Brace

Files: `Config/Resources.luau`, item pictures and models, `Config/Building.luau`, `Building/*`, `server/Building/*`,
`client/Building/HammerScreen`, `Config/Typhoon.luau` (only `wind` and `materials`), `Typhoon/Wind`, `server/Typhoon/HouseWeather`,
their tests.

- New item `Brace`, "Bakal na brace", group `Carried`. Recipe: 2 iron for 1, at a fire. `Phone` becomes `Radyo`, "Radyo".
- The martilyo puts one brace on a piece of `KahoyPako`, `Bato` or `Yero`. It stays through repairs and upgrades.
  Taking the piece down gives no brace back, because half of one rounds down to none. The piece has the attribute `Braced`, and thin steel straps show it.
- `Wind.kph(signal): (number, number)`: 40-60, 60-90, 90-120, 120-185, 185-250.
- A brace takes away most of the wind damage. In a Signal No. 5 a braced bato wall stands without repairs in short and normal
  rain, and braced kahoy with pako needs a few repairs. In long rain some pieces of each still break without repairs.

## 4. Money, store and radio

Files: `Config/Money.luau` (new), `src/shared/Money/*` (new), `server/Money/*`, `client/Money/*` (new), `client/Main`, their tests.

- Each typhoon pays everyone who is alive and not away: 100, 200, 350, 500 or 1,000, and half as much extra for long rain.
- A prompt at `Island.getShopSpot()` opens the store: `Radyo` 150 and 4 `Brace` for 100. The server checks `canShopSell`,
  distance, money, room in the bag and how often. More goods only need a line in the config.
- The radio only tells its owner. 5 minutes before a typhoon: "may namumuo". 3 minutes before: wind in kph, signal and how long
  it will rain. For the last typhoon it tells everything as soon as the one before it is over. 3 minutes before a
  drought it tells that. `Classes.getBonus(userId, "ForecastLead")` makes these times longer.
- The server never sends a forecast to someone without a radio.
- Not in this part: saved money, the win bonus, classes and the other gear. They stay in Phase 7.

## Testing

Tests first for every rule, `lune run check`, then Studio: a sped-up match, the tower from near and far, the siren at the
beach, buying, the radio before a typhoon, and a braced house next to one without braces in Signal No. 5.
