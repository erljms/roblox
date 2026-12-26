# Build plan: Phase 7, money, store and radio

Status: the first part is written and waits for its first Studio test. It is part 4 of [50 days](fifty-days.md). Rules:
[the design](../superpowers/specs/2026-12-24-baguio-survival-design.md), Phase 7. Numbers: `Config/Money.luau`.

## Built

- **Pay:** each typhoon pays everyone who is alive and in the match, once. Being knocked down still counts as alive.
- **Store:** a prompt at the shop spot opens it while the merchant sells: `Radyo` 150 and 4 `Brace` for 100. If not all of
  it fits in the bag, nothing is sold. Another good only needs a line in the config, and its item in `Config/Resources`.
- **Radio:** tells only its owner what is coming. The panel opens by itself for news, with the "Radyo" button, or with
  "Use" in the bag.
- **Test buttons:** "Money tests" has free money and fake requests.

| Where | What |
| --- | --- |
| `src/shared/Money` | The rules, with tests in `Money.spec` and `Forecast.spec` |
| `server/Money` | `Accounts` money and pay, `Shop` prompt and buying, `Radio` news, `Requests` checks clients |
| `client/Money` | `Balance` label and messages, `StoreScreen`, `RadioScreen` |

Choices **(call)**:

- "May namumuo" doesn't say how strong the typhoon will be, or exactly when it starts.
- Without news the radio says so. It is quiet during a typhoon.
- Someone who is out no longer gets news.

## Left

- Saved money: what is left at the end goes to the lobby, once and only once. `Survival.runOver` says when.
- The win bonus of 2,000.
- The 7 classes and their bonuses. The radio already asks for `ForecastLead`.
- The other gear: flashlight, medkit, kapote and salbabida, and what the last two do.

## To test in Studio

- The money label next to the day, the store and the radio on a computer and on a small phone.
- The prompt: only near the merchant, and gone from the siren until the merchant is back.
- Buying, with too little money and with a full bag. "Fake requests" away from the store: both snapshots are the same.
- The radio before a typhoon, before a drought, after Typhoon 8, and after leaving and rejoining. A second player without a
  radio sees nothing.
- The pay after the last typhoon shows before the match ends.
