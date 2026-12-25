# Forever PvP implementation roadmap

Work in this order so the new reports share the corrected match data. Keep existing saved matches and settings readable.

## 1. Match accuracy

- [x] Keep the 35-second delayed RP window independent of the visible result. Stop attribution at the next match.
- [x] Use the same final honor value across results, history, rates and CSV. Prefer the scoreboard and identify observed estimates.
- [x] Use personal battle time for late joins and retain full scoreboard duration. Reconcile lifetime game counts and wins across views.
- [x] Keep previously earned reputation in the journal regardless of HUD visibility or current standing.

## 2. Progress and match reports

- [x] Compare honor and RP per hour with queues included, show sample sizes and identify the best battleground for each reward.
- [x] Display the player's named objective stats and put system messages in a collapsible timeline.
- [x] Show readable weekly rank progress and remember HUD views by battleground.

## 3. Combat controls

- [x] Merge identical incoming calls, refresh from the latest call, count callers and suppress duplicate pings. Limit the feed to four visible rows.
- [x] Add Hide when empty and mouse-only wheels. Preserve secure combat behavior and make possible stealth opt-in.

## 4. World PvP

- [x] Add per-opponent victories, deaths and encounter drill-downs using the selected character's retained history.
- [x] Stop unused outdoor scanning when the tracker and encounter logging are off.

## 5. Verification and delivery

- [x] Extend the simulated tests, run the full suite, check the guide and verify the working tree.

For delivery, fast-forward main and compare the installed addon files with the pushed source. In-game checks should cover scoreboard availability, currency updates, combat bindings and alert sounds.
