# Forever PvP 0.3.95

For World of Warcraft Forever 1.60.1. Copy the ForeverPvP folder into the Forever client's Interface/AddOns folder and enable it at character select. Restart the client if the addon isn't listed.

Use /reload after updating from 0.3.49. Restart WoW when updating from older versions. Existing saved records remain compatible.

## Installation

1. Download the project from [GitHub](https://github.com/PatrickGutorski/WoWForeverPvPAddon) using **Code → Download ZIP**, then extract it.
2. Open the extracted project folder and copy the **ForeverPvP** folder into your World of Warcraft Forever client's **Interface/AddOns** folder.
3. Check that the addon manifest is at `Interface/AddOns/ForeverPvP/ForeverPvP.toc`. Avoid an extra nested project or `ForeverPvP` folder.
4. Start or restart the client. At character selection, open **AddOns** and enable **Forever PvP**.
5. Log in and click the crossed-swords minimap icon to open the journal. If the icon is hidden, enter `/fpvp minimap` to restore it.

The repository also includes `ForeverPvP.zip`: extract it and copy its `ForeverPvP` folder to the same location. Keep all files inside the addon folder, including its media and voice assets. The `design` and `previews` folders and `test.lua` are development files and do not need to be installed.

To update, close the client and replace the installed `ForeverPvP` folder with the new one. Keep your client's **WTF** folder to preserve saved records and settings. For supported updates from 0.3.49 onward, `/reload` can reload replaced addon files; restart the client if the addon is missing from the list or you are updating from an older version.

This addon targets **World of Warcraft Forever 1.60.1**. See [INSTALL.md](INSTALL.md) for troubleshooting and [CHANGELOG.md](CHANGELOG.md) for changes.

## First battle

Use the character selector under the Forever PvP logo to browse profiles by faction. The header shows the selected character’s rank progress, honor, rank points and marks for all four battlegrounds. Hover over the rank bar for points remaining and estimated battle time based on all recorded matches with known rank gains. The estimate excludes queue time and requires a positive rate. Offline profiles show the last saved session and logout snapshot. Log in and out once on each character to populate missing race, faction, reputation, marks and lifetime statistics. Exports and live tracking always use the logged-in character.

The cards on **Overview** open the relevant reports. Honor and rank points per hour follow the selected period. Header mark counts use your bags, excluding bank storage. Hover over the icon for the item tooltip. Choose **Edit HUD** in the sidebar to arrange the gameplay panels. **Settings → HUD layout** shows your saved setup for all three panels.

**Overview** shows your last three battles and four battleground cards. For **All time**, the battle count and win/loss records on Overview and individual maps use WoW Statistics when available, including battles played before installation. Losses are games played minus wins. Shorter periods use saved matches. Games, wins and win rates on the cards are lifetime statistics. The selected time range controls hourly rates, recent battles and the time estimate for the next rank. Honor per hour and battles per hour use matches with readable honor and positive duration. Rank points per hour includes completed matches with known rank gains, including zero. All three exclude queue time.

**Maps** compares results for the selected time range, including average queue, win rate and currency rates. Select one battleground for its statistics or match history. Players filters repeat appearances by map and relationship. Field log filters by event type and recent zone.

Once you have results, choose a map or personal best to open the corresponding history or scoreboard. Filter the scoreboard by team and use Back to return to the same list. Hover over players for damage and healing per minute of the full match. A dash means information is unavailable.

Hover over item icons for game tooltips. Older match snapshots may show the base item without enchants.

## World PvP

**World PvP → Encounters** shows the last 500 identifiable outdoor encounters for the selected character. An encounter can be inferred when an attackable opponent targets you while both of you are in combat. This can miss attacks or include an unrelated opponent. Victory requires a readable personal or pet killing blow against an identified enemy. Death requires a hostile player with a fatal hit in the death recap. Other hostile players in the recap appear as encounters. Duels and instances are excluded. Sightings alone do not create encounters.

Choose **+ KoS** and one of eight reasons. Under **World PvP → Kill on Sight**, search by name or choose Manage to change the reason or remove the player. The list is local to your account and shared by characters of the same faction on the same realm. Entries use player GUIDs and retain the last observed name, class, level, zone and time.

Hover an encounter for its subzone, coordinates and fatal spell when available. The addon checks a delayed death recap twice if needed and rejects duplicate hits from an earlier death. A readable killing blow can identify an unseen opponent by GUID when the client supplies a name and a known opposing race.

**Nearby enemies** checks enemy nameplates, target, focus and mouseover every second. It also checks visible party and raid targets every three seconds. The scanner runs independently of HUD redraws. A teal highlight marks your target. “Targets you” marks an enemy targeting you. Hover for guild, encounters and last encounter location.

**Left-click a current name** to target that player with an exact-name macro. Right-click a row to manage KoS or view encounters. No action bar slot is needed. Combat locks previously assigned names and positions. Those rows can remain as last seen until combat ends. New contacts can appear during combat and become clickable after combat if still visible. A name match cannot reveal a hidden player or guarantee range.

**Settings → World PvP → Tracking** controls encounter logging and click targeting. When enemy nameplates are off, choose Enable outside combat for broader coverage. **Enemy alerts** controls warnings and three independent sounds. Choose **Edit panel** under Tracking or **Edit HUD → Enemies** to set visibility, filters, placement and the row limit. The sample stays visible until you finish editing, even when no enemies are nearby. Sample names cannot target anyone. A faded entry during play normally lasts up to 15 seconds after contact.

Stealth warnings show an observed ability or a possible disappearance for 15 seconds. The countdown measures warning time. It does not reveal invisible players or tell you whether stealth is still active. Possible warnings require a recent close-range check on a rogue or druid and can be disabled. Stealth warnings also appear in KoS-only mode. Sounds default to off.

## Session panel

Gold shows honor gained and mint shows rank points gained. Each hourly rate uses elapsed session time, including queues and idle time. Spending honor does not reduce the session gain. The rank point estimate uses the larger of measured progress and positive rank currency changes to avoid counting the same reward twice. A dash means no reading yet. Hover over the rank bar for points remaining. The win record appears after a decided match.

## Controls

Click the crossed swords on the minimap to open or close the journal. Right-click to hide or restore the addon panels without changing saved settings. The minimap icon stays visible. Panels with active secure buttons may stay visible until combat ends. Use `/fpvp settings` or choose a group under **Settings** in the main sidebar. Each group remembers its last tab until you reload the UI. **Tools → Activity & export** contains match export, session reset and event diagnostics. Drag the icon around the rim to save its position. Use `/fpvp minimap` to show it and restore its default position at the lower left.

### Panel visibility

In **Edit HUD**, choose **Visibility** beside Grid. Select **HUD**, **Calls** or **Enemies** to see that panel’s master switch and five area switches. Switch panels to edit several at once. Choose **Layout** to return to positioning. **Save** applies all changes together. **Cancel** or Escape discards them. Samples stay available even when an area is off.

For the full table, open **Settings → HUD layout → Visibility**. Click a cell to change it immediately for all characters. The current area is highlighted.

| Area | Gameplay HUD | Announcements | Nearby enemies |
|---|---|---|---|
| Open world | On | Off | On |
| Capital cities | On | Off | Off |
| Battlegrounds | On | On | Off |
| Dungeons | Off | Off | Off |
| Raids | Off | Off | Off |

**Show all everywhere** enables all three panels and every area. **Reset area defaults** restores the table above. Individual area switches respect the master switches in Edit HUD. The minimap shortcut still hides the entire addon temporarily.

Nearby enemies appear when detected. Instance contacts stay out of World PvP encounter history. Outside battlegrounds, enabled announcements show a separate header. When the HUD is hidden, attached panels use their separate positions. In combat, secure buttons may delay hiding a panel until combat ends. Edit HUD and callout practice still display their samples.

### Edit HUD

Choose **Edit HUD** in the journal sidebar or type `/fpvp edit` outside combat. The dashboard hides while you work. Drag the editor by its title if it covers a panel. Click a sample or choose a tab to change its settings.

- **HUD** controls visibility, the default battleground view and the reputation bar. **All panel sizes** cycles through 100%, 120% and 80% for the whole layout.
- **Calls** shows announcements below objectives or in a separate panel.
- **Enemies** shows the outside-battle HUD and nearby players. Choose **Attached to HUD** to follow the HUD or **Separate** to move the list independently. Attached panels keep their last independent position.

Panels stay fixed during play. Drag their samples in Edit HUD to reposition them. Use **Grid** for alignment and the direction buttons to nudge the panel one unit at a time. Shift-click moves it ten units. X and Y measure the panel’s top center relative to the center of the screen. **Reset** restores only the selected panel’s position. Hidden panels appear dimmed so you can still arrange them.

**Snap to grid** aligns the panel’s top center to the nearest grid intersection. **Snap to panels** aligns edges and centers within 10 UI units of a nearby separate panel. Enable both to prefer panel alignment and use the grid on the remaining axis. A mint outline shows where the panel will land. Direction buttons bypass snapping for fine adjustments.

**Save** applies the layout to all characters. **Cancel**, Escape or a second `/fpvp edit` discards the draft. The journal returns to the page you were on if it was open. Combat or a change of battleground closes the editor and discards unsaved changes. Live tracking continues while you edit.

### Battleground views

Right-click the HUD background for settings. In a battleground, the view button cycles through **Small**, **Score** and **Objectives** with either mouse button. This saves the default account-wide. You can also change it under **Edit HUD → HUD → Battle default**. Outside battlegrounds the HUD stays compact and grows to fit active queues. The rank bar shows current and required points on the left and the percentage on the right. Hover for points remaining. The HUD uses your active faction’s artwork. The dashboard follows the selected character.

- **Small** keeps the banner, clock, honor and optional reputation bar.
- **Score** adds faction scores, progress bars and score icons. It hides objective rows, forecasts and inline announcements.
- **Objectives** adds objective status, timers and predictions when available.

Use the **Sample** arrows under **Edit HUD → HUD** to try all four maps, countdowns, warnings, results and the outside-battle layout. The Announcements sample loops even when announcements are off. Sample choices leave the saved battle default unchanged. The editor cannot send calls, play sample audio or add match records.

To practice interactive callouts, use **Settings → Tools → Callout practice** or `/fpvp test ab` outside a battleground. With announcements enabled, four sample calls count down from 5, 3, 2 and 1 seconds. Restart practice to replay them. Click the X or type `/fpvp live` to stop practice. Practice statistics stay out of your records.

After a match the expanded result shows final blows, honorable kills, deaths, damage and healing for 35 seconds. The match and history update for delayed rank points during that window, even after leaving the instance. Without an explicit payout, rank points are estimated from changes since entry.

### Reading the objective panel

Objective timers appear in gold beside the name, with a thin progress bar underneath. In Alterac Valley, an ellipsis indicates an assault with unknown timing. Hover over a shortened name for the full objective name.

In Objectives, Arathi Basin and Darkspear Islands show live points above the icons of bases each faction holds. Hover over an icon to see its name.

**Settings → Audio → Voice audio** has independent switches for player calls and game objective updates. Both default to off. Choose Male (Michael) or Female (Heart), then select Play sample to hear “Stables under attack.” Turn on **Ping only** to replace speech with a short tone for every enabled category. Play sample previews the ping. Announcement volume adjusts speech and pings in 25% steps from 0% to 100%. Open **Voice lines** and select a battleground and objective to turn individual game updates and player calls on or off. Each category must also be enabled. Starting practice plays one player call and one game update using the enabled categories and selected sound. Restart practice to replay them. The addon uses bundled English clips on the Sound Effects channel. Voice credits and licenses are in `Media/Voices`.

**Announcements** combine player calls with battleground countdowns, captures, assaults, flag changes and Alterac Valley Herald reports. Click the announcement icon to mute or unmute audio without hiding calls. A red X marks muted audio. Unmuting with both categories off enables pings for both. If volume is zero, unmuting restores it to 100%. The feed appears below the estimate and its guidance, newest first. On maps without an estimate, they follow the objectives. Each readable call stays visible for 5 seconds with its own countdown, even when several players call the same base. Hover for the original message. The section hides when empty. Use **Edit HUD → Calls** to turn the feed off or change its placement. It defaults to on. **Separate** keeps the panel visible during active battles and practice even when empty, including in Small and Score views. Calls stay in memory and never change ownership or capture times.

**Other addons** can trigger announcements through readable instance chat, including leader messages. Supported English patterns include BG Defender Forever, Incoming-BG, IncBGS, Incoming and IncCaller callouts. Examples include `ST - 3 incoming`, `GM clear` and `Attack Farm - 2 defenders`. SAFE and All Clear appear as Clear. OMW appears as On my way. Warsong FC and EFC directions identify the flag being carried. Custom formats and private addon messages are outside this parser.

**Warsong Gulch wheel** — Open your flag row for EFC (enemy flag carrier) or their flag row for FC (friendly flag carrier). The wheel starts on Going out, leaving the pickup base. Right-click the center for Going in, approaching the scoring base. Press 1 for tunnel, 2 for ramp, 3 for graveyard, 4 for flag room, 5 for roof or C for midfield. For example, call `EFC out our Tun` on pickup and `EFC up their Ramp` across midfield. FR and Roof report a position on the selected side. Mid is neutral. Routes are player reports. Enable Player announcements under Announcement audio to hear the carrier, direction and side. For example, “Enemy flag carrier leaving through our tunnel.” Under Warsong Gulch, choose a flag and Player calls to preview or mute each location.

**Match updates** — Left-click Estimate or its base target to share the projected time left, outcome and bases needed in instance chat. Darkspear’s approximate target assumes equal income per base and no more flag deliveries. In Warsong Gulch, click the score for captures needed. In Alterac Valley, click the score for surviving bunkers and towers.

**Objective timers** — Hover over a timed assault, flag drop or flag reset to see **Announce**. Left-click its name or countdown to share the objective, attacking faction when known, and time remaining in instance chat. Practice messages stay local. If a chat draft opens, press Enter to send it.

**Callout wheel** — Gold crossed swords indicate attack. A mint shield indicates defense. Outside combat, hover over one icon for 0.5 seconds to open the wheel. In combat, hover opens it immediately. Moving away cancels the wait. Click to open immediately. Click a segment or press 1 through 5 for counts (5 means 5+), or C for Clear or Attack. These shortcuts temporarily replace existing bindings while the wheel is visible, including the 0.4-second closing delay. Move outside for 0.4 seconds to dismiss it. Enemy-held objectives offer Attack or a count of defenders. Other objectives offer incoming counts or Clear. Right-click the center to switch wheels. If ownership changes during combat, an R on the icon indicates you should switch wheels. Click the center to cancel. Practice calls stay local.

WoW locks secure buttons during combat. If ownership changes during combat, the icon changes and a small R appears in the corner. Right-click for the current mode until combat ends. If a button has not yet been configured, the ordinary HUD control prepares a draft. Check the draft and press Enter to send it.

Alterac Valley uses contested map IDs alongside Herald calls. When WoW supplies remaining time, the HUD uses it. Otherwise a newly observed assault uses a 301-second estimate. The ID pairs and duration were checked against [Capping’s Alterac module](https://github.com/BigWigsMods/Capping/blob/master/Modules/AlteracValley.lua).

Solid bars mean control. Filling bars are estimated capture times in minutes and seconds. Blue means Alliance, red means Horde. A gold clock marks an assault both below the faction score and beside the objective name. When you join mid-match, the first snapshot establishes ownership. An assault already in progress shows Contested without a countdown if the start time is unknown. The game must confirm the new owner at the end of a capture. The addon checks Blizzard’s named objective icons, map markers and battleground announcements. Live ownership can cancel an estimated capture early. English has the broadest support, with partial German recognition. Joining late or missing an announcement can leave ownership or timing unknown.

- **Arathi Basin** tracks the five bases and estimates the race to 2,000. It assumes pending assaults finish uncontested and no new assaults occur. The hold target assumes all five bases are assigned immediately. Close races are flagged. The timer estimate uses the [Forever resource rate table](https://conquestcapped.com/guides/wow-forever/arathi-basin-battleground/). The HUD assumes Alliance on the left and Horde on the right when reading paired resource widgets.
- **Darkspear Islands** shows the four [named bases](https://playermanual.com/games/world-of-warcraft/forever/pvp/darkspear-islands/) and center flag. The projection needs at least 25 seconds of stable resource observations. Ownership changes, gaps and large jumps restart sampling. Future [flag deliveries](https://worldofwarcraft.blizzard.com/en-us/news/24307308/) can shift the result.
- **Warsong Gulch** tracks flags, estimated returns and resets. **Alterac Valley** starts at 4/4 per faction. Alliance counts surviving bunkers and Horde counts surviving towers. Each destroyed building removes one point and a quarter of its faction’s bar. A muted cross replaces its icon. Contested buildings keep their point and show a gold clock until destroyed. A plus means a minimum count, and a dash means unknown. Small view shows your faction’s remaining buildings first. Hover over an icon for its name and status. Your home objectives are on the left and enemy home objectives on the right. The colored bars show current control or the attacking faction. Snowfall Graveyard is shared. These maps do not have a predictable finish time from a resource rate.

The design draws on [Capping](https://www.curseforge.com/wow/addons/capping-bg-timers), [Forever BG](https://www.curseforge.com/wow/addons/forever-bg) and the [timer conventions of Forever Simple Battleground Timers](https://www.curseforge.com/wow/addons/forever-simple-battleground-timers). No additional addons are required.

| Command | Action |
|---|---|
| /fpvp | Open or close the journal |
| /fpvp edit | Open the HUD editor or cancel the current draft |
| /fpvp test ab | Practice Arathi Basin calls. Also accepts wsg, av or di. |
| /fpvp live | End practice or dismiss summary |
| /fpvp hud | Toggle visibility |
| /fpvp settings | Open the settings menu |
| /fpvp session | Start a new session without clearing records |
| /fpvp gear | Open the gear catalog |
| /fpvp export | Select match CSV for copying |
| /fpvp debug | Select the recent performance report for copying |

In **Maps → Match history**, choose All battlegrounds or a map, then click a match to see its roster. Open the time range dropdown and select Session, Today, 7 days, 30 days or All time. The checkmark shows the active period. Today uses the client clock. Session resets on login or UI reload and includes idle time. Queue duration is associated only when the invitation and map names match.

## Coverage

The session HUD uses positive honor changes since login. Map efficiency uses only matches with readable scoreboard honor and duration. Unknown or partial results don't count as losses. Dashes mean unavailable. Gear snapshots contain equipped item IDs. The rank list follows Blizzard's published progression overview (https://worldofwarcraft.blizzard.com/en-us/news/24303316). Verify prices and requirements in the client.

The client controls access to scores, player names, widgets, currencies and system announcements. The addon doesn't use unrestricted combat log access. Field log keeps honor, duels and deaths without an attributed player killer. Older hostile target entries remain in All events. New encounters and attributed deaths appear only in World PvP. Duel matching uses localized system templates and is best effort. No whisper or group chat is stored. Names and game announcements remain local. The scoreboard keeps the most recent 100 match rosters, with up to 2,000 matches, 5,000 balance changes, and 1,500 field events per character in account SavedVariables ForeverPvPDB. Back up ForeverPvP.lua after exiting WoW before clearing data. Match export excludes rosters.

## Live verification

1. Check the loading message and all four maps in Edit HUD. Try changing scale and moving panels. Check both Save and Cancel.
2. Queue, accept, check expansion, and compare the objective feed with the default UI.
3. At match end stay on the scoreboard for six seconds. Compare winner, duration, personal numbers, currency changes and rank against Blizzard's panels.
4. Leave, then /reload and confirm one entry in Maps → Match history. Review Settings for unsupported events.

Run luajit test.lua from the project root for the simulated checks. They don't validate the live API.

## Battleground updates

During a battle all three sizes show the clock on the left and honor gained with the hourly rate on the right. Rank points return after the match. Live honor uses increases since entering the match when the currency is available. The final summary also checks scoreboard honor. This estimate can include other gains while inside the battleground.

Forever PvP requests a score refresh every five seconds when supported, listens for UPDATE_BATTLEFIELD_SCORE, and checks both the personal record and your roster row. The server controls delivery. After 20 seconds without a score event or changed values, the expanded panel shows the age of the last update and suppresses unconfirmed zeroes. If WoW withholds values, the addon cannot recover them. Compare with the native scoreboard and the final totals.

The pre-match clock counts down in gold, turns red for the last ten seconds and switches to mint elapsed time at the start. Before the first warning, Est. uses a two-minute preparation window and the instance age when available. A PvP start timer or battleground countdown message replaces that estimate. Waiting means the game has not supplied enough timing information.

Enable **Edit HUD → HUD → Reputation** to show progress within your current standing above the match clock and honor. Hover for faction, standing and points remaining. This account-wide option defaults to off. The bar is hidden when faction data is unavailable.


### Dashboard performance

Match history is the source for dashboard statistics. The addon builds totals, map records and personal bests together on first use for each time range. It reuses these summaries until a match finishes, a late score changes a result, or the time range changes. The Players page groups roster entries only when opened. Caches are kept in memory and rebuilt after a reload.

The HUD continues to update the clock, objectives and honor live. Combat statistics update on scoreboard events. A fallback reads cached scores after three seconds without an initial event or seven seconds without another event.

### Troubleshooting slowdowns

Run `/fpvp debug` after a warning and copy the newest rows. The addon keeps up to 60 one-minute summaries per character, saved with the normal addon data. The newest minute may be incomplete. The report contains timestamps and counts only.

The first columns count received events, including live widget and map notifications and scoreboard updates. Compare these with the number of batches processed, map scans, roster reads, HUD draws and score requests. The regular one-second refresh also contributes to the totals. A high event count with few scans means batching is working. Related updates within 200 ms share a batch.

The restricted column counts skipped table reads. chatAttempts counts secure callout clicks, chatEchoes counts matching messages seen from your character, and chatFailures counts manual draft failures. Neither column is a count of all Lua errors. If possible, include the exact warning and time with the report.

In the debug report, summaries counts historical summary builds and pages counts dashboard redraws, including manual navigation.

## Team composition

Click the crossed swords in the battleground HUD to compare Alliance and Horde by class. A +2 beside a class means that faction has two more players of that class. Select a class in the center to highlight its players. Click either class heading to collapse or expand both sides. Totals include collapsed groups. Scroll with the mouse wheel or drag the scrollbar to move both teams together.

## Battleground gear

Select a battleground card on Overview or a battleground in Maps to open Statistics and Match history. In Gear, Battlegrounds only list reputation and quest rewards. Open Gear → Honor & Ranks → Honor gear for purchases with no rank requirement, or All ranks for rank-gated purchases. Mark costs remain visible in both lists. Alterac Valley also has a Quests section.

Open **Gear** and expand **Honor & Ranks** or **Battlegrounds**. **All ranks** groups rewards by rank. **Epic sets** groups only rank-required epic pieces for the selected class by specialization. Rare prerequisites are listed in **Honor gear**. Classes with a shared set have one group. Honor gear and battleground rewards are grouped by equipment slot. Items without a known slot appear under Other. Click a rank, specialization or slot header to collapse or expand its items. Each character remembers these choices separately for each gear source.

Filter by equipment slot. Reset clears the slot, restores the character’s class and clears availability filters. Choosing a class or specialization automatically filters for compatible items. Hover over a class with an arrow to open its specialization menu. Click the class itself for all its specializations, or select **All classes** to clear the class restriction. **Affordable** requires known prices and sufficient balances. **Unlocked** checks known rank, level and reputation requirements. Neither filter assumes quest completion. Missing currencies appear beneath prices. Positive item-level differences are comparisons with equipped items, not recommendations. Offline profiles use equipment saved on logout. Settings → Equipment → Gear preferences controls filter memory and item comparisons.

Item IDs, reputation requirements, seal upgrades and honor costs were checked against [DungeonJournal 3.0.14](https://www.curseforge.com/wow/addons/dungeonjournal/files/10479924). No other addon is required. The client supplies localized item names, icons and tooltips. DungeonJournal does not list prices for all reputation items. Opening a merchant records readable prices for catalog items locally per character. Unknown prices appear blank. Recorded prices can vary with discounts and override the built-in reference values.

## Rank gear

Open **PvP → Gear** to browse all fourteen ranks in one scrolling list. The selected character sets the faction and default class. Use the class dropdown to preview another class or All classes. Upgrade prices include the rare item and its seal.

## Favorites

Star items in Gear. Select **Favorites** above Reset to see the selected character’s full list. Selecting a filled star removes that item.

The summary includes all starred items, even when filters hide some. Total uses full listed prices, including both components of an upgrade. Unpriced items are flagged and excluded. Missing compares those costs with your honor and marks. Each battleground’s marks are counted separately before adding up the shortages.
