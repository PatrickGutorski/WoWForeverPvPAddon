# Forever PvP 0.3.56

For World of Warcraft Forever 1.60.1. Copy the ForeverPvP folder into the Forever client's Interface/AddOns folder and enable it at character select. Restart the client if the addon isn't listed.

Use /reload after updating from 0.3.49. Restart WoW when updating from older versions. Existing saved records remain compatible.

## First battle

Use the character dropdown to the left of the time filter to browse saved profiles by faction. Offline profiles show the last saved session and logout snapshot. Log in and out once on each character to populate missing race, faction, reputation, marks and lifetime statistics. Custom goals, Season, exports and live tracking always use the logged-in character.

The cards on **Overview** open the relevant reports. Honor and rank points per hour follow the selected period. Each map shows its Mark of Honor count in your bags, excluding bank storage. Hover over the icon for the item tooltip. **Maps** lets you preview each illustrated battleground before you play it. Practice numbers stay out of your records. Click the X on a preview to return to live tracking.

**Battleground banners** on Overview and Maps show lifetime games, victories and win rate from the English WoW Statistics tab. Missing values appear as dashes. The period selector filters honor per hour, map history and personal bests. Rank points per hour uses battle time from completed matches with known rank points, including zero rewards. The gold bar shows points earned within your current standing and the total needed for the next one. Hover for reputation points and average queue time. Select a banner to see its history or preview the HUD when the selected period is empty and you are outside a match.

Once you have results, choose a map or personal best to open the corresponding history or scoreboard. Select a scoreboard heading to sort, then select it again to reverse the order. Hover over players for damage and healing per minute of the full match. A dash means information is unavailable.

On **Gear → My plan → Custom goals**, enter the honor price followed by an item ID or link. You can also drag an item from your bag into the field and fill in the price. Names that WoW cannot resolve have a placeholder. Hover over icons for native tooltips. Older match snapshots may show the base item without enchants. Season tasks and prices are entered manually.

## Session panel

Gold shows honor gained and mint shows rank points gained. Each hourly rate uses elapsed session time, including queues and idle time. Spending honor does not reduce the session gain. The rank point estimate uses the larger of measured progress and positive rank currency changes to avoid counting the same reward twice. A dash means no reading yet. Hover over the rank bar for points remaining. The win record appears after a decided match.

## Controls

Click the crossed swords on the minimap to open or close the journal. Right-click for settings. Drag the icon around the rim to save its position.

Drag the HUD to move it. Right-click its background for settings or select the grid for the journal. During a battleground, the control just left of the grid switches between **Small** and **Objectives** with either mouse button. **Settings → Battleground view** selects the default. Live changes are saved account-wide. Previews open on Objectives and keep the live preference unchanged. Outside battle the two original sizes remain available.

- **Small** keeps the banner, clock, honor and optional reputation bar.
- **Objectives** adds objective status, timers and predictions when available.

After a match the expanded result remains for 35 seconds. The match and history update for delayed rank points during that window, even after leaving the instance. Without an explicit payout, rank points are estimated from changes since entry.

### Reading the objective panel

In Objectives, Arathi Basin and Darkspear Islands show live points above the icons of bases each faction holds. Hover over an icon to see its name.

**Team reports** appear beside the objective in Objectives. The latest readable instance chat report replaces the previous one for that base. Examples include `ST - 3 incoming`, `3 inc st`, `inc stables`, `GM clear` and `Attack Farm - 2 defenders`. Clear removes the report immediately. Otherwise the badge expires 30 seconds after the latest call. Hover for the original message and sender when available. Team reports stay in memory and never change ownership or capture times.

**Other addons** can trigger the same badges through readable instance chat, including leader messages. Supported English patterns include BG Defender Forever, Incoming-BG, IncBGS, Incoming and IncCaller callouts. A source after “from” stays in the tooltip. SAFE and All Clear remove the badge. OMW appears only on a free row so it cannot hide a warning. Warsong FC and EFC directions appear beside the flag being carried. Custom formats and private addon messages are outside this parser.

**Callout wheel** — Gold crossed swords indicate attack. A mint shield indicates defense. Outside combat, hover over one icon for 0.5 seconds to open the wheel. In combat, hover opens it immediately. Moving away cancels the wait. Click to open immediately. Click a segment or press 1 through 5 for counts (5 means 5+), or C for Clear or Attack. These shortcuts temporarily replace existing bindings while the wheel is visible, including the 0.4-second closing delay. Move outside for 0.4 seconds to dismiss it. Enemy-held objectives offer Attack or a count of defenders. Other objectives offer incoming counts or Clear. Right-click the center to switch wheels. If ownership changes during combat, an R on the icon indicates you should switch wheels. For flags the addon checks the carrier's team, or the home faction for a flag at home. Click the center to cancel. Practice calls stay local.

WoW locks secure buttons during combat. If ownership changes during combat, the icon changes and a small R appears in the corner. Right-click for the current mode until combat ends. If a button has not yet been configured, the ordinary HUD control prepares a draft. Check the draft and press Enter to send it.

Alterac Valley uses contested map IDs alongside Herald calls. When WoW supplies remaining time, the HUD uses it. Otherwise a newly observed assault uses a 301-second estimate. The ID pairs and duration were checked against [Capping’s Alterac module](https://github.com/BigWigsMods/Capping/blob/master/Modules/AlteracValley.lua).

Solid bars mean control. Filling bars are estimated capture times in minutes and seconds. Blue means Alliance, red means Horde. A gold clock marks an assault both below the faction score and beside the objective name. When you join mid-match, the first snapshot establishes ownership. An assault already in progress shows Contested without a countdown if the start time is unknown. The game must confirm the new owner at the end of a capture. The addon checks Blizzard’s named objective icons, map markers and battleground announcements. Live ownership can cancel an estimated capture early. English has the broadest support, with partial German recognition. Joining late or missing an announcement can leave ownership or timing unknown.

- **Arathi Basin** tracks the five bases and estimates the race to 2,000. It assumes pending assaults finish uncontested and no new assaults occur. The hold target assumes all five bases are assigned immediately. Close races are flagged. The timer estimate uses the [Forever resource rate table](https://conquestcapped.com/guides/wow-forever/arathi-basin-battleground/). The HUD assumes Alliance on the left and Horde on the right when reading paired resource widgets.
- **Darkspear Islands** shows the four [named bases](https://playermanual.com/games/world-of-warcraft/forever/pvp/darkspear-islands/) and center flag. The projection needs at least 25 seconds of stable resource observations. Ownership changes, gaps and large jumps restart sampling. Future [flag deliveries](https://worldofwarcraft.blizzard.com/en-us/news/24307308/) can shift the result.
- **Warsong Gulch** tracks flags, estimated returns and resets. **Alterac Valley** shows the number of Alliance bunkers and Horde towers destroyed out of four per side. A plus means a minimum count, and a dash means unknown. The small score shows your losses first and enemy losses second. The Objectives view shows losses out of four below the banner. Your home objectives are on the left and enemy home objectives on the right. The colored bars show current control or the attacking faction. Snowfall Graveyard is shared. A muted cross marks a destroyed building. These maps do not have a predictable finish time from a resource rate.

The design draws on [Capping](https://www.curseforge.com/wow/addons/capping-bg-timers), [Forever BG](https://www.curseforge.com/wow/addons/forever-bg) and the [timer conventions of Forever Simple Battleground Timers](https://www.curseforge.com/wow/addons/forever-simple-battleground-timers). No additional addons are required.

| Command | Action |
|---|---|
| /fpvp | Open or close the journal |
| /fpvp test ab | Preview Arathi Basin. Also accepts wsg, av or di. Preview stats aren't saved. |
| /fpvp live | End preview or dismiss summary |
| /fpvp hud | Toggle visibility |
| /fpvp roles | Copy the last 240 role detection changes, including player names |
| /fpvp settings | Scale, position, visibility, event diagnostics |
| /fpvp session | Start a new session without clearing records |
| /fpvp gear 1500 Boots | Add an item and your own estimated honor price |
| /fpvp task Win three games | Add a manual seasonal goal |
| /fpvp export | Select match CSV for copying |
| /fpvp debug | Select the recent performance report for copying |

Click a gear or task entry to complete it. Right-click removes it. In History click a match to see its roster. Open the top-right dropdown and select Session, Today, 7 days, 30 days or All time. The checkmark shows the active period. Today uses the client clock. Session resets on login or UI reload and includes idle time. Queue duration is associated only when the invitation and map names match.

## Coverage

The session HUD uses positive honor changes since login. Map efficiency uses only matches with readable scoreboard honor and duration. Unknown or partial results don't count as losses. Dashes mean unavailable. Gear snapshots contain equipped item IDs. The rank list follows Blizzard's published progression overview (https://worldofwarcraft.blizzard.com/en-us/news/24303316). Verify prices and requirements in the client.

The client controls access to scores, player names, widgets, currencies and system announcements. The addon doesn't use unrestricted combat log access. Field log deaths are unattributed and a hostile target is not a confirmed kill. Duel matching uses localized system templates and is best effort. No whisper or group chat is stored. Names and game announcements remain local. The scoreboard keeps the most recent 100 match rosters, with up to 2,000 matches, 5,000 balance changes, and 1,500 field events per character in account SavedVariables ForeverPvPDB. Back up ForeverPvP.lua after exiting WoW before clearing data. Match export excludes rosters.

## Live verification

1. Check the loading message and all four map previews. Try changing scale and locking position.
2. Queue, accept, check expansion, and compare the objective feed with the default UI.
3. At match end stay on the scoreboard for six seconds. Compare winner, duration, personal numbers, currency changes and rank against Blizzard's panels.
4. Leave, then /reload and confirm one History entry. Review Settings for unsupported events.

Run luajit test.lua from the project root for the simulated checks. They don't validate the live API.

## Battleground updates

During a battle both sizes show the clock on the left and honor gained with the hourly rate on the right. Rank points return after the match. Live honor uses increases since entering the match when the currency is available. The final summary also checks scoreboard honor. This estimate can include other gains while inside the battleground.

Forever PvP requests a score refresh every five seconds when supported, listens for UPDATE_BATTLEFIELD_SCORE, and checks both the personal record and your roster row. The server controls delivery. After 20 seconds without a score event or changed values, the expanded panel shows the age of the last update and suppresses unconfirmed zeroes. If WoW withholds values, the addon cannot recover them. Compare with the native scoreboard and the final totals.

The pre-match clock counts down in gold, turns red for the last ten seconds and switches to mint elapsed time at the start. Before the first warning, Est. uses a two-minute preparation window and the instance age when available. A PvP start timer or battleground countdown message replaces that estimate. Waiting means the game has not supplied enough timing information.

Enable **Settings → Battleground reputation** to show progress within your current standing above the match clock and honor. Hover for faction, standing and points remaining. This account-wide option defaults to off. The bar is hidden when faction data is unavailable.


### Dashboard performance

Match history is the source for dashboard statistics. The addon builds totals, map records and personal bests together on first use for each time range. It reuses these summaries until a match finishes, a late score changes a result, or the time range changes. The Players page groups roster entries only when opened. Caches are kept in memory and rebuilt after a reload.

The HUD continues to update the clock, objectives and honor live. Combat statistics update on scoreboard events. A fallback reads cached scores after three seconds without an initial event or seven seconds without another event.

### Troubleshooting slowdowns

Run `/fpvp debug` after a warning and copy the newest rows. The addon keeps up to 60 one-minute summaries per character, saved with the normal addon data. The newest minute may be incomplete. The report contains timestamps and counts only.

The first columns count received events, including live widget and map notifications and scoreboard updates. Compare these with the number of batches processed, map scans, roster reads, HUD draws and score requests. The regular one-second refresh also contributes to the totals. A high event count with few scans means batching is working. Related updates within 200 ms share a batch.

The restricted column counts skipped table reads. chatAttempts counts secure callout clicks, chatEchoes counts matching messages seen from your character, and chatFailures counts manual draft failures. Neither column is a count of all Lua errors. If possible, include the exact warning and time with the report.

In the debug report, summaries counts historical summary builds and pages counts dashboard redraws, including manual navigation.

## Team composition

Click the crossed swords in the active battleground HUD. Select Role or Class and click a heading on either team to collapse or expand it on both sides. Each mode remembers its own collapsed groups. The totals always include hidden players.

Hover over a player for the source, confidence and available score changes over the last minute. An asterisk marks estimates. Specializations and assignments take priority. Healing and damage patterns can be misleading, especially for tanks and players who heal themselves. The addon cannot distinguish healing targets from scoreboard totals.

Recent reliable roles from completed matches are kept locally for up to seven days of reuse, capped at 1,000 identities per character. Players are matched by GUID or realm-qualified name and class. For older scoreboards, two strong healing performances with the same full name, class and faction can provide a low-confidence hint. Live evidence takes precedence. A history hint alone cannot renew itself.

The local /fpvp roles report includes player names, available role and specialization fields, score totals and changes, and the decision source. Missing or restricted raw fields appear as nil. Review names before sharing.

## Battleground gear

Select any battleground banner under Overview or Maps to open Statistics, Match history and Rewards. Rewards groups items by reputation and shows which tiers you have unlocked. Honor gear lists items that use the map’s marks. Alterac Valley also has a Quests section.

Open **Gear → Browse** to switch between battlegrounds and PvP ranks in the collapsible sidebar. Search by name or item ID, or select a slot to search the entire catalog. The class filter checks ranking sets, armor and weapon types. Select a specialization to narrow ranking sets while keeping compatible shared items. Classes with one shared set show All specs. Show all items temporarily bypasses the class and spec filters. Items with unavailable equipment metadata remain visible. Hover over item icons for game tooltips. Red costs exceed your current balance.

Item IDs, reputation requirements, seal upgrades and honor costs were checked against [DungeonJournal 3.0.14](https://www.curseforge.com/wow/addons/dungeonjournal/files/10479924). No other addon is required. The client supplies localized item names, icons and tooltips. DungeonJournal does not list prices for all reputation items. Opening a merchant records readable prices for catalog items locally per character. Check vendor means that a price has not been recorded. Recorded prices can vary with discounts and override the built-in reference values.

## Rank gear

Open **Ranks** to start at your current rank. Expand PvP ranks to select any rank from 1 to 14. The selected character sets the faction and default class. Use the class dropdown to preview another class or All classes. Upgrade prices include the rare item and its seal.

## My plan

Star an item in the browser or a map’s Rewards list to save it for the selected character. **Gear → My plan** shows requirements, missing honor and marks, and where to earn them. For the logged-in character, owned upgrade components reduce the remaining cost. Saved profiles cannot verify your inventory. Honor estimates use your best recorded map rate with at least five minutes of battle time and exclude queues. Existing manual goals are under **Custom goals**.
