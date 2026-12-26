# Forever PvP 0.3.119

For World of Warcraft Forever 1.60.1. Copy the ForeverPvP folder into the Forever client's Interface/AddOns folder and enable it at character select. Restart the client if the addon isn't listed.

Use /reload after updating from 0.3.49. Restart WoW when updating from older versions. Existing saved records remain compatible.

## Installation

1. Download the project from [GitHub](https://github.com/PatrickGutorski/WoWForeverPvPAddon) using **Code → Download ZIP**, then extract it.
2. Open the extracted project folder and copy the **ForeverPvP** folder into your World of Warcraft Forever client's **Interface/AddOns** folder.
3. Check that the addon manifest is at `Interface/AddOns/ForeverPvP/ForeverPvP.toc`. Avoid an extra nested project or `ForeverPvP` folder.
4. Start or restart the client. At character selection, open **AddOns** and enable **Forever PvP**.
5. Log in and click the helmet minimap icon to open the journal. If the icon is hidden, enter `/fpvp minimap` to restore it.

The repository also includes `ForeverPvP.zip` from the last release. Use the source folder from `main` for the latest changes. Keep all files inside the addon folder, including its media assets. The `design` and `previews` folders and `test.lua` are development files and do not need to be installed.

To update, close the client and replace the installed `ForeverPvP` folder with the new one. Keep your client's **WTF** folder to preserve saved records and settings. For supported updates from 0.3.49 onward, `/reload` can reload replaced addon files; restart the client if the addon is missing from the list or you are updating from an older version.

This addon targets **World of Warcraft Forever 1.60.1**. See [INSTALL.md](INSTALL.md) for troubleshooting and [CHANGELOG.md](CHANGELOG.md) for changes.

## Interface designs

With the [optional folders installed](INSTALL.md#optional-interface-designs), Shift-click the minimap helmet or type `/fpvp ui` outside combat. You can also switch directly with the commands below. Changes apply immediately. Each design has its own navigation, match reports, gear browser, quests, world encounters, settings, combat HUD, alerts, enemy tracker, team comparison and positioning editor.

| Command | What to try |
|---|---|
| `/fpvp ui atlas` | Select a numbered seal on the map. Use the **Battles** ribbon on the left, right-click an entry for a preview, then select **Follow the timeline** to read the events. In battle, use the pins on the field map to call objectives. |
| `/fpvp ui director` | Open **Now** for the current activity. In **Matches**, select a frame to preview the battle and click again for its report. Use **Bookmarks only** to revisit saved reports. |
| `/fpvp ui epic` | Pick a title beside the **Discover** banner to preview it. Use **Quick Launch** for the latest report on a map, or right-click for the battleground page. **Library** opens your saved match history. |
| `/fpvp ui guide` | Choose **Rank**, **Weekly quest** or **Queue** under **Next objective**. In the queue comparison, toggle **Include queue time** and select a battleground for its records and rewards. Select a record to open the corresponding scoreboard. |
| `/fpvp ui launcher` | Select a battleground emblem to see its map page. The blue button beside a **Last Played** emblem opens its latest match report. Select **View Progress** for rank rewards and personal records. |
| `/fpvp ui linear` | Open **My battles** in light mode. Pick a card on the **Board**, or switch to **List** and expand wins and losses. Select a match to see its scoreboard, timeline and properties. |
| `/fpvp ui nova` | Choose **Match reel** on the dial. Select a poster or jump directly to a battle in the filmstrip. In the **Armory**, select a socket to inspect an item or right-click it to change your wish list. **Instruments** opens the settings and HUD editor. |
| `/fpvp ui rival` | Click a bar on **Profile** to open its battle. In **Battles**, choose **A** and **B** on two rows to compare results. Click either map in **Head to head** for its full report. |
| `/fpvp ui signal` | Select **Honor / hour**, **RP / hour**, **Win rate** or **Avg. queue**. Click a chart point to open its scoreboard. In **Match log**, select a row to inspect the match alongside the list or right-click for the scoreboard. |
| `/fpvp ui studio` | On **Now**, select a battleground to feature its artwork, stats and recent matches. In **Library**, try **Covers**, **List** and **Board** with the same search. |
| `/fpvp ui studiodark` | Use Studio with dark panels and Original’s fonts. Enable both Studio and Studio Dark. Switch back to light mode with `/fpvp ui studio`. |
| `/fpvp ui trophy` | Scroll the **Play** shelf with the mouse wheel or select a tile. Click the focused tile to open it. Right-click a battleground for its match history. |
| `/fpvp ui warroom` | Select an objective on the **Tactical map** to inspect it. Click its latest message to cycle through reports. Right-click a point to open that map’s history. |
| `/fpvp ui original` | Return to the original overview. |

All designs read the same characters, sessions, rewards and scoreboards. Changes to favorites, marked enemies, tracked areas and panel positions carry across designs. A single core handles tracking, calculations, secure targeting, the callout wheel and text export. Open `/fpvp edit` to preview all four battlegrounds without joining a queue. Type a precise value by clicking a numeric field, or hold Shift while adjusting it to move in steps of ten. **Cancel** discards your layout edits.

**Atlas** uses a 1368 × 750 journal with chapter ribbons, a close button and **Return** on the left. The journal scales down to fit smaller screens. The HUD keeps its own size settings.

**Director** shows unowned rank gear you can afford and unlock while in a capital. These suggestions leave your usual shopping filters intact. In a queue, compare wait times and review the last match on that map. Accept invitations in the game prompt. In battle, **Now** shows scores and objectives. When the result arrives, open the scoreboard or bookmark it. Out in the field you see this session’s recap, or the selected period if you have no session matches. You can keep another page open through these transitions.

In **Epic**, search the **Library** by battleground, result or the date displayed on a report. Combine that search with map and result filters. Click **Most recent** to cycle through sort orders and use the adjacent icons for grid or list view. Select the bookmark on a cover or **Save to collection** in a report to find it under **Saved**. Bookmarks belong to each character and follow the selected time period. **Wishlist** holds saved gear. **Browse** compares hourly rates and opens map pages for faction rewards and personal records.

In **Launcher**, the period arrows filter **Last Played**, **Recent battles**, map statistics and history. The three bars at the bottom of the home banner switch between rank progress, the latest battle and weekly quests. Select **+** beside **Favorites** to manage your battleground shortcuts, or right-click an emblem in Favorites to remove it. These choices apply across characters and leave your saved Armory items intact. Right-click a battleground card on Home to open its match history. The character name in the top bar opens all saved profiles.

In **Linear**, the arrows for a column or result group move just that section. The mouse wheel pages all visible sections together. Use **Search** for a battle ID, map, date or action. In a report, the upper arrows step through older and newer matches. When you open a card from the board, these arrows stay within that battleground. **Back** returns to the previous view with its filters and page. **Progress** shows rank rewards, map comparisons and personal bests. Select a record to open the match that set it.

In **Rival**, the chart arrow cycles through damage, healing, honor per hour and final blows for up to 20 battles. Your **A** and **B** selections stay in place as you filter the list. Right-click a row to toggle its bookmark. In **Enemies**, select a rival to see your past encounters or mark them for alerts.

In **Signal**, pick a period and select a battleground in the sidebar to narrow the dashboard. The four totals use saved matches for that selection. The chart shows the latest 20, oldest first. Hover a point for the match and its value. Win rate at each point counts wins and losses among the last five matches through that point. The queue chart shows individual waits. A gap means the measurement is missing. **Personal bests** also shows lifetime totals from the game when available.

**Including queues** adds known waits to battle time for hourly rates. It excludes partial matches and unknown waits. Select **Play time only** to use battle time alone. **Find in workspace** searches tools, battlegrounds and matches in the selected period. Click your character name to open another saved character’s dashboard.

**Studio** combines Director’s activity changes, Epic’s covers and quick launch, and Linear’s light workspace. Only the core and `ForeverPvP_Studio` are required. **Now** shows available gear in a capital, queue times while waiting, objectives during battle, and the scoreboard shortcut at the end. Use the field view for your recap. Changing activity leaves an open report or search in place.

On **Now**, select a featured map again for details or right-click for history. **Quick Launch** opens the latest report for a map. Right-click that shortcut for map details. Use the bookmark beside any match to save it to **Bookmarks**.

In **Library**, search by map, date, result or battle ID. Click the map and sort controls to cycle forward or right-click to go back. The **Board** groups matches by battleground. Filter to one map to group them by result. Scroll all columns together or use the arrows below one column. The arrows in a report stay within the list or column you opened it from. **Back to previous view** restores your place.

**Trophy** calculates 24 personal milestones from saved battles for the selected character, period and map. Each tier tracks wins and five single-match targets. Partial results and estimated honor do not qualify. Select a medal to open the earliest qualifying battle, or the personal best on the right to open your strongest performance. These achievements exist only in the addon and change with your filters or saved history.

**War Room** uses schematic maps. The points show objective locations relative to one another and do not track player positions. In battle, the markers show control and timers when available. Select a point to read events that mention it. Use the HUD for calls. In **After action**, select a result square for the corresponding report or use **+** to pin a report.

See the [comparison previews](README.md#try-thirteen-interface-designs). The walkthrough below describes the original interface.

## First battle

Use the character selector under the Forever PvP logo to browse profiles by faction. The header shows the selected character’s rank progress, honor, rank points, PvP quest progress and marks for all four battlegrounds. Hover over the rank bar for points remaining and estimated battle time based on all recorded matches with known rank gains. The estimate excludes queue time and requires a positive rate. Offline profiles show the last saved session and logout snapshot. Log in and out once on each character to populate missing race, faction, reputation, marks and lifetime statistics. Exports and live tracking always use the logged-in character.

**PvP Quests** in the header shows the latest Field of Honor week in your quest log and its progress. Ready means the quest can be turned in. A dash means no quest is in your log. Hover to see all active weeks and the completion total, or click to open the full quest list. Quest progress is available for the logged-in character.

The cards on **Overview** open the relevant reports. Honor and rank points per hour follow the selected period. Header mark counts use your bags, excluding bank storage. Hover over the icon for the item tooltip. Choose **Edit HUD** in the sidebar to arrange the gameplay panels. Under **Settings**, choose **Battle HUD**, **Battle Alerts** or **Threat Tracker** to configure a panel.

**Overview** shows your last three battles and four battleground cards. For **All time**, the battle count and win/loss records on Overview, Battlegrounds comparison and individual maps use WoW Statistics when available, including battles played before installation. Losses are games played minus wins. Shorter periods and maps without lifetime counters use saved matches. Games, wins and win rates follow the selected time range on the summary, map cards and map details. Saved win rates exclude undecided matches. Rank and reputation standing show current progress. The selected time range controls hourly rates, recent battles and the time estimate for the next rank. Honor per hour and battles per hour use matches with readable honor and positive duration. Rank points per hour includes completed matches with known rank gains, including zero. All three exclude queue time.

**Battlegrounds → Statistics** shows the best battleground to farm for honor and for rank points separately. **With queue** is the default. Each rate divides the rewards by the combined queue and personal battle time of completed matches where both the wait and that reward are known. **Battle only** uses the Overview rates. Each rate shows its own sample size. A single game can lead the table. Check the sample sizes before deciding where to queue. A tie means the displayed hourly rates are equal.

**My objectives** shows personal scoreboard statistics for each map and time range. Open a match and hover over the objective row for the full list. Only readable stats with names supplied by WoW are included. Older records with unnamed columns stay unavailable. Select **Timeline** to see up to 40 saved battleground announcements in order. **Close timeline** restores the roster.

**Late joins** show both the full duration and the time you played in match details. Personal rates use the shorter of the full duration and the time from entry to the end of the match. Late joins without reliable timing are excluded from hourly rates.

Once you have results, choose a map or personal best to open the corresponding history or scoreboard. Filter the scoreboard by team and use Back to return to the same list. Hover over players for damage and healing per minute of the full match. A dash means information is unavailable.

Hover over item icons for game tooltips. Older match snapshots may show the base item without enchants.

## World PvP

**World PvP → Rivals** lists opponents by encounter count for the selected character, using the last 500 outdoor encounters. Click a rival to see your shared history. Victories and deaths count confirmed outcomes. Other encounters count toward the total only. Disabling both the tracker and encounter logging stops outdoor scans, including passive KoS sightings. Encounter logging can keep running with the panel hidden.

**World PvP → Encounters** shows the last 500 identifiable outdoor encounters for the selected character. An encounter can be inferred when an attackable opponent targets you while both of you are in combat. This can miss attacks or include an unrelated opponent. Victory requires a readable personal or pet killing blow against an identified enemy. Death requires a hostile player with a fatal hit in the death recap. Other hostile players in the recap appear as encounters. Duels and instances are excluded. Sightings alone do not create encounters.

Right-click an identified enemy in **Threat Tracker** to choose a Kill on Sight reason directly, view encounters or remove a saved player. In **World PvP → Encounters**, open **+ KoS** on a player’s row to select one of eight reasons. In either **Encounters** or **Kill on Sight**, open the saved reason to change it, or click the red **×** beside it to remove the player from Kill on Sight. Encounter history is preserved. The list is local to your account and shared by characters of the same faction on the same realm. Entries use player GUIDs and retain the last observed name, class, level, zone and time.

Hover an encounter for its subzone, coordinates and fatal spell when available. The addon checks a delayed death recap twice if needed and rejects duplicate hits from an earlier death. A readable killing blow can identify an unseen opponent by GUID when the client supplies a name and a known opposing race.

**Threat Tracker** checks enemy nameplates, target, focus and mouseover every second. It also checks visible party and raid targets every three seconds. The scanner runs independently of HUD redraws. A teal highlight marks your target. A ping icon appears for eight seconds when WoW provides readable ping chat naming one tracked enemy. In battlegrounds, the tracker checks visible players against the current team roster. If WoW confirms a hostile player but hides their identity, a temporary row lasts until the nameplate disappears. If the list is empty, the current hostile player target can also appear until you clear it. These rows show the available name or “Enemy player” and do not support targeting or Kill on Sight. A ping that uniquely identifies an opposing roster member can also show that enemy for eight seconds before you see them. The sender needs no addon. Ground pings, ambiguous names and hidden messages are ignored. “Targets you” marks an enemy targeting you. A red strip marks other Kill on Sight players. Hover for the saved reason, guild, encounter count and last encounter time. Class-colored names fade after contact. Levels are white unless the enemy is more than two levels above you, when they turn red.

**Temporary battleground rows** support direct pings when click-to-target is enabled. Left-click to send an information ping outside combat or an Attack ping in combat without changing your target. If a new row has no available secure button during combat, hover over it and use your WoW ping key. The tooltip shows the available action.

**Left-click an identified enemy row** to target that player with a built-in `/targetexact` macro. The row and macro use the first name and surname when available. Outside combat, left-click the selected enemy again to send an information ping. In combat, Shift+left-click a bound row to send an Attack ping on your **current target**. Both use the game’s ping system. Right-click a row to manage KoS or view encounters. No action bar slot is needed. Combat locks previously assigned names and positions. Those rows can remain as last seen until combat ends. New contacts can appear during combat and become clickable after combat if still visible. A name match cannot reveal a hidden player or guarantee range.

**Settings → Threat Tracker → Tracking** controls encounter logging and click targeting. When enemy nameplates are off, choose Enable outside combat for broader coverage. **Enemy alerts** controls warnings and three independent sounds. Choose **Panel** under Threat Tracker to set visibility, filters and the row limit. Choose **Edit HUD** to arrange a sample. The sample stays visible until you finish editing, even when no enemies are nearby. Sample names cannot target anyone. A faded entry during play normally lasts up to 15 seconds after contact.

A purple ability icon and countdown show stealth warnings for 15 seconds. A question mark before the countdown means the tracker inferred a possible disappearance. Hover for the ability name. The countdown measures warning time. It does not reveal invisible players or tell you whether stealth is still active. **Possible stealth** is opt-in under **Enemy alerts** and requires a recent close-range check on a rogue or druid. Confirmed stealth warnings remain enabled by default. Stealth warnings also appear in KoS-only mode. Sounds default to off.

## Session panel

Gold shows honor gained and mint shows rank points gained. Each hourly rate uses elapsed session time, including queues and idle time. Spending honor does not reduce the session gain. The rank point estimate uses the larger of measured progress and positive rank currency changes to avoid counting the same reward twice. A dash means no reading yet. Hover over the rank bar for points remaining. When the client reports a positive weekly cap and a readable weekly total, the journal header shows earned RP against that cap. Hover the rank bar in the journal or idle HUD for the remaining allowance. Offline profiles show the last saved week.

## Controls

Click the helmet on the minimap to open or close the journal. Right-click to hide or restore the addon panels without changing saved settings. The minimap icon stays visible. Panels with active secure buttons may stay visible until combat ends. Use `/fpvp settings` or choose a group under **Settings** in the main sidebar. Only the selected category expands in the sidebar. Battle Alerts and Threat Tracker remember the last section you opened until you reload the UI. **Tools** puts match export, session reset and diagnostics on one page. Drag the icon around the rim to save its position. Use `/fpvp minimap` to show it and restore its default position at the lower left.

### Panel visibility

Under **Settings**, choose **Battle HUD**, **Battle Alerts → Panel** or **Threat Tracker → Panel**. Each page has an enable switch and five area switches. The current area is marked. Changes apply immediately across characters. Disabling a panel preserves its area choices.

| Area | Battle HUD | Battle Alerts | Threat Tracker |
|---|---|---|---|
| Open world | On | Off | On |
| Capital cities | On | Off | Off |
| Battlegrounds | On | On | Off |
| Dungeons | Off | Off | Off |
| Raids | Off | Off | Off |

To show a panel everywhere, enable it and turn on all five areas on its settings page. The minimap shortcut still hides the entire addon temporarily.

Threat Tracker stays visible in enabled areas and shows a header count only when it detects matching enemies. Turn on **Settings → Threat Tracker → Panel → Hide when empty** to show it only when there are matching enemies. Instance contacts stay out of World PvP encounter history. Outside battlegrounds, enabled announcements show a separate header. When the HUD is hidden, attached panels use their separate positions. In combat, secure buttons may delay hiding a panel until combat ends. Edit HUD still displays samples.

### Missing buff reminders

Enable **Settings → Battle Alerts → Panel → Announce missing buffs** to post one summary in instance chat at 10 seconds on a confirmed battleground countdown. The switch defaults to off and works independently of panel visibility. Counts show how many players need each buff. A complete group, an estimated countdown or a late join produces no message.

Players with this version and reminders enabled use private addon messages to choose one sender per team. Enable the setting before the countdown reaches 15 seconds to participate. Clients that cannot coordinate skip the reminder. Older versions can still post independently.

The check covers visible, connected, living players with readable buffs. It checks Fortitude when a priest is present, Mark of the Wild with a druid, and Arcane Intellect with a mage (excluding warriors and rogues). One Paladin means one blessing per player. With two or more Paladins, each player needs any two different blessings. Normal and greater versions count as the same blessing.

### Edit HUD

Choose **Edit HUD** in the journal sidebar or type `/fpvp edit` outside combat. The dashboard hides while you work. The editor opens in the center each time. Drag its title to move it aside. Choose a preview map and state in the banner, then select Battle, Alerts or Threats. All three previews stay visible as you switch panels. Battle Alerts appear inside the Battle HUD or separately according to your settings. Click a sample or choose a tab, then adjust the selected panel under **Size & Position**.

- **Battle** shows the main panel. Drag the bottom-right corner of a sample to scale the entire panel. The slider and percentage update as you drag. You can also drag **Panel scale** or click the percentage and type a value from 50 to 200. Enter previews the size, including any panels attached to it. Save keeps it.
- **Alerts** can appear **Inline** inside Battle, **Attached** along an edge or **Separate** with its own position and scale. Inline alerts move with the Battle HUD.
- **Threats** can be **Attached** or **Separate**. By default it follows the bottom of Battle.

Drag **Panel width** to change the available space without resizing text or icons. Click the number to type an exact width, then press Enter. Battle and Threats accept 320–600 UI units (default 368). Attached or separate Alerts accept 240–520 (default 272). Attached panels keep their own width. Inline alerts follow Battle and remember their separate width. Click the **Panel width** label to restore the selected panel’s default.

Choose **Attached** and pick the panel to follow under **Attach to**. Drag the parent to move the group. Drag a linked panel along the edge to slide it or around a corner to change sides. The dashed preview shows the drop location. Pull away until you see **Release to detach** or Shift-drag to detach immediately. Choose **Attached** again to restore the previous link. Attached panels inherit their parent’s scale and follow changes in height. A hidden parent keeps its saved links.

Use **Panel gap** to change the space between attached panels. Shift-click adjusts the gap by ten. Occupied edges and circular links are unavailable.

Panels stay fixed during play. Drag their samples in Edit HUD to reposition them. Use the X and Y minus and plus buttons to nudge the panel one unit at a time. Shift-click moves it ten units. Click an X or Y value to type a signed coordinate. Enter applies it to the draft, Tab moves to the other axis and Escape cancels the entry. X and Y measure the panel’s top center relative to the center of the screen. Switching back to **Separate** restores the last independent position. **Reset X/Y** restores the selected panel’s position and keeps its scale. Hidden panels appear dimmed so you can still arrange them.

**Snap to** applies across Battle, Alerts and Threats. **Off** hides the grid and lets you drag freely. **Grid** shows the grid and aligns the panel’s top-left corner to the nearest grid intersection that keeps it on screen. Shift-drag to bypass snapping. Saved attachments work in both modes. A mint outline shows where the panel will land. Typed coordinates and the minus and plus buttons bypass snapping for fine adjustments.

**Reset layout** previews default placement, positions, widths, scales, grid and snapping for all three panels. **Save** applies the layout to all characters. **Cancel**, Escape or a second `/fpvp edit` discards the draft. The journal returns to the page you were on if it was open. Combat or a change of battleground closes the editor and discards unsaved changes. Live tracking continues while you edit.

### Battleground views

Right-click the HUD background for settings. In a battleground, the view button cycles through **Small**, **Score** and **Objectives** with either mouse button. Each of the four battlegrounds remembers its own view across characters. Click a map’s view in **Settings → Battle HUD** to cycle it before queuing. Existing settings supply the initial view for every map. Outside battlegrounds the HUD stays compact and grows to fit active queues. The rank bar shows current and required points on the left and the percentage on the right. Hover for points remaining. The HUD uses your active faction’s artwork. The dashboard follows the selected character.

- **Small** keeps the banner, clock, honor and optional reputation bar. In Arathi Basin and Darkspear Islands, the estimated time left appears beside the score when available.
- **Score** adds faction scores, progress bars and score icons. In Arathi Basin and Darkspear Islands, the forecast and base target appear below the faction scores.
- **Objectives** adds objective rows and timers below the score section.

Use the map and state dropdowns at the top of **Edit HUD → Battle** to try all four maps, countdowns, warnings, results and the outside-battle layout. The Battle Alerts sample loops even when announcements are off. For example, select **Alterac Valley** and **Score** to preview a compact scoreboard. Choose **Warsong Gulch** or **Darkspear Islands**, then **Preview state → Flag carried** to see the animated bars. Warsong shows both flags in motion and Darkspear shows the center flag. Previewing a state leaves your last battleground view unchanged. The Alerts tab offers Objectives and Battle Alerts samples. Threats always uses the open world. The editor cannot send calls, play sample audio or add match records.

After a match, the scoreboard shows the result and duration below the rewards. Expand it to see final blows, honorable kills, deaths, damage and healing for 35 seconds. The match and history update for delayed rank points during that window, even after leaving the instance or dismissing the summary with `/fpvp live`. Starting another match closes the previous reward window. Without an explicit payout, rank points are estimated from changes since entry.

### Reading the objective panel

When you join a battle in progress, the HUD reads current scores and objectives as the client supplies them. A dash means the score is still unavailable. In Warsong Gulch, captures announced after a late join cannot establish the starting score. In Alterac Valley, a plus marks a minimum count when some fortifications are unknown.

Objective timers appear in gold beside the name, with a thin progress bar underneath. In Alterac Valley, an ellipsis indicates an assault with unknown timing. Long names can shrink to fit beside the timer.

In Objectives, Arathi Basin and Darkspear Islands show live points above the icons of bases each faction holds. Hover over an icon to see its name. Both battlegrounds keep the last valid score and pause estimates when score updates are missing or move backward. In Warsong Gulch and Darkspear Islands, a white highlight sweeps across the flag bar while a player carries the flag. On late entry the addon checks live flag markers, visible carrier buffs and objective tooltips. With a loaded score and five seconds of readable map updates without a matching carrier, it assumes the flag is home. Hidden carriers or dropped flags can make this inference inaccurate. Battleground announcements take priority.

**Settings → Battle Alerts → Ping sounds** lets you enable a short ping for player calls, game objective updates or both. Both switches default to off. Adjust **Ping volume** in 25% steps and select **Play ping** to check the sound. Pings use the Sound Effects channel.

**Battle Alerts** combines player calls with battleground countdowns, captures, assaults, flag changes and Alterac Valley Herald reports. Click the announcement icon to mute or unmute audio without hiding calls. A red X marks muted audio. Unmuting with both categories off enables pings for both. If volume is zero, unmuting restores it to 100%. Alerts appear newest first. In Objectives view, the feed follows the last objective and any capture reminder. The four newest alerts are visible. Identical player calls share one row and play one ping. Every repeat moves the alert to the top and restarts its five-second timer. The number in “3 Incoming” is the enemy count. Rows and tooltips show the alert without sender names, addon labels or source tags. A new enemy count or Clear replaces the previous call for that objective. Enable **Battle Alerts → Panel → Hide when empty** to hide the header and mute button between calls. The following defaults apply when that setting is off. In **Inline** mode, the header and mute button stay visible after the last alert expires in Small, Score and Objectives views. Use **Settings → Battle Alerts → Panel** to turn the feed off. Change placement in **Edit HUD → Alerts**. It defaults to on. **Attached** and **Separate** keep the panel visible during active battles even when empty, including in Small and Score views. Calls stay in memory and never change ownership or capture times.

**Testing Battle Alerts** — Type `/fpvp testalert` to show a local sample for five seconds without sending chat. Your calls use the same format as everyone else’s. An alert can appear before the message returns from chat, so the alert alone cannot confirm delivery.

**Other addons** can trigger announcements through readable instance, raid, party and battleground chat, including leader messages and raid warnings during a match. Hover for the full objective name and alert text. Supported English patterns include BG Defender Forever, Incoming-BG, IncBGS, Incoming and IncCaller callouts. Examples include `ST - 3 incoming`, `GM clear` and `Attack Farm - 2 defenders`. SAFE and All Clear appear as Clear. OMW appears as On my way. Warsong FC and EFC directions identify the flag being carried. Custom formats and private addon messages are outside this parser.

**Warsong Gulch wheel** — Open your flag row for EFC (enemy flag carrier) or their flag row for FC (friendly flag carrier). The wheel starts on Going out, leaving the pickup base. Right-click the center for Going in, approaching the scoring base. Press 1 for tunnel, 2 for ramp, 3 for graveyard, 4 for flag room, 5 for roof or C for midfield. For example, call `EFC out our Tun` on pickup and `EFC up their Ramp` across midfield. FR and Roof report a position on the selected side. Mid is neutral. Routes are player reports.

**Match updates** — When a forecast is available, a chat bubble appears beside **Estimate**. Outside combat, left-click the row or its base target to share the projected time left and outcome in instance chat. The base target stays on your HUD. The bubble turns into a green check for two seconds when your message appears in chat. Darkspear’s approximate target assumes equal income per base and no more flag deliveries. In Warsong Gulch, click the score for captures needed. In Alterac Valley, click the score for surviving bunkers and towers.

**Flag respawns** — In Warsong Gulch, only the captured flag shows an estimated 10–14 second countdown. The Darkspear Islands center flag shows 20–25 seconds. The range counts down to the expected return window. “Confirming” means the window has elapsed without a reset announcement. Click the timer bubble to share the estimate outside combat.

**Objective timers** — A chat bubble marks timed assaults, flag drops and flag resets. It briefly becomes a green check when your message appears in instance chat. Left-click the chat bubble to share the objective, attacking faction when known, and time remaining in instance chat. Outside combat, these reports use the same instance chat macro as the callout wheel. During combat, WoW locks macro updates. Use the callout wheel until combat ends and live timer, score and estimate reports become available again.

**Callout wheel** — Each objective has its own shaded row. Hover to highlight the row, then click the name, countdown, progress bar or action icon to open the wheel. Right-click for the alternate wheel. Gold crossed swords indicate attack. A mint shield indicates defense. Hover opening is off by default. Enable **Settings → Battle Alerts → Panel → Open announcement ring on hover** to use it. Outside combat, hover over one action icon for 0.5 seconds to open the wheel. In combat, hover opens it immediately. Moving away cancels the wait. Click a segment or press 1 through 5 for counts (5 means 5+), or C for Clear or Attack. These shortcuts temporarily replace existing bindings while the wheel is visible, including the 0.4-second closing delay. Turn on **Battle Alerts → Panel → Mouse-only callout wheel** to keep your usual key bindings. Changes to protected buttons take effect outside combat. Move outside for 0.4 seconds to dismiss it. Enemy-held objectives offer Attack or a count of defenders. Other objectives offer incoming counts or Clear. Right-click the center to switch wheels. If ownership changes during combat, an R on the icon indicates you should switch wheels. Left-click **Cancel** in the center of any wheel, including both Warsong Gulch directions, to close it without sending a message.

WoW locks secure buttons during combat. If ownership changes during combat, the icon changes and a small R appears in the corner. Right-click for the current mode until combat ends. If a button has not yet been configured, the ordinary HUD control prepares a draft. Check the draft and press Enter to send it.

Alterac Valley uses contested map IDs alongside Herald calls. When WoW supplies remaining time, the HUD uses it. Otherwise a newly observed assault uses a 301-second estimate. The ID pairs and duration were checked against [Capping’s Alterac module](https://github.com/BigWigsMods/Capping/blob/master/Modules/AlteracValley.lua).

Solid bars mean control. Filling bars are estimated capture times in minutes and seconds. Blue means Alliance, red means Horde. A gold clock marks an assault both below the faction score and beside the objective name. When you join mid-match, the first snapshot establishes ownership. An assault already in progress shows Contested without a countdown if the start time is unknown. The game must confirm the new owner at the end of a capture. The addon checks Blizzard’s named objective icons, map markers and battleground announcements. Live ownership can cancel an estimated capture early. English has the broadest support, with partial German recognition. Joining late or missing an announcement can leave ownership or timing unknown.

- **Arathi Basin** tracks the five bases and estimates the race to 2,000. When you join late, the estimate waits for a score above zero. It assumes pending assaults finish uncontested and no new assaults occur. The hold target assumes all five bases are assigned immediately. Close races are flagged. The timer estimate uses the [Forever resource rate table](https://conquestcapped.com/guides/wow-forever/arathi-basin-battleground/). The HUD assumes Alliance on the left and Horde on the right when reading paired resource widgets.
- **Darkspear Islands** shows the four [named bases](https://playermanual.com/games/world-of-warcraft/forever/pvp/darkspear-islands/) and center flag. The flag name turns blue for an Alliance carrier, red for a Horde carrier and white when no carrier is known. The flag bar is white at half opacity at the base and uses the carrier’s faction color at full opacity during a run. The forecast can appear after eight seconds when each scoring team has had at least three scoring ticks. Slower updates use a 25-second observation window. Each team's pace is measured between observed score increases. If base ownership is unknown, both teams must show scoring progress before an estimate appears. If a team holds a base but gains no points for more than 20 seconds, the estimate pauses until scoring resumes and enough fresh data is available. Changes in the number of bases held or score gaps longer than six seconds restart sampling. Shorter interruptions pause the forecast without discarding the measured pace. Score jumps above 40 points count toward the total but are excluded from the scoring rate. Future [flag deliveries](https://worldofwarcraft.blizzard.com/en-us/news/24307308/) can shift the result.
- **Warsong Gulch** keeps the Alliance flag name and icon blue and the Horde flag name and icon red. At home the bar is white at half opacity. When carried, the bar shows the carrier’s faction color at full opacity. The score keeps the last known capture counts between updates. If you see the opening countdown, the addon can also count captures from battleground announcements.
- **Alterac Valley** starts at 4/4 per faction. Alliance counts surviving bunkers and Horde counts surviving towers. Each destroyed building removes one point and a quarter of its faction’s bar. A muted cross replaces its icon. Contested buildings keep their point and show a gold clock until destroyed. A plus means a minimum count, and a dash means unknown. Small view shows your faction’s remaining buildings first. Hover over an icon for its name and status. Your home objectives are on the left and enemy home objectives on the right. The colored bars show current control or the attacking faction. Snowfall Graveyard is shared. These maps do not have a predictable finish time from a resource rate.

The design draws on [Capping](https://www.curseforge.com/wow/addons/capping-bg-timers), [Forever BG](https://www.curseforge.com/wow/addons/forever-bg) and the [timer conventions of Forever Simple Battleground Timers](https://www.curseforge.com/wow/addons/forever-simple-battleground-timers). No additional addons are required.

| Command | Action |
|---|---|
| /fpvp | Open or close the journal |
| /fpvp edit | Open the HUD editor or cancel the current draft |
| /fpvp live | Dismiss the match summary |
| /fpvp hud | Toggle visibility |
| /fpvp settings | Open the settings menu |
| /fpvp session | Start a new session without clearing records |
| /fpvp gear | Open the gear catalog |
| /fpvp export | Select match CSV for copying |
| /fpvp threats | Show nameplate and row counts, then a breakdown of skipped units. No ID includes players shown as temporary rows. |
| /fpvp ui | Choose an enabled interface design |
| /fpvp debug | Open Settings → Tools for diagnostics |

In **Battlegrounds → Match history**, choose All battlegrounds or a map, then click a match to see its roster. Open the time range dropdown and select Session, Today, 7 days, 30 days or All time. The checkmark shows the active period. Today uses the client clock. Session resets on login or UI reload and includes idle time. Queue duration is associated only when the invitation and map names match.

## Coverage

The session HUD uses positive honor changes since login. Map efficiency uses recorded rewards and personal battle time. CSV exports include personal seconds, late joins, reputation, honor source and observed honor alongside the original columns. Unknown or partial results don't count as losses. Dashes mean unavailable. Gear snapshots contain equipped item IDs. The rank list follows Blizzard's published progression overview (https://worldofwarcraft.blizzard.com/en-us/news/24303316). Verify prices and requirements in the client.

The client controls access to scores, player names, widgets, currencies and system announcements. The addon doesn't use unrestricted combat log access. No whisper or group chat is stored. Names and game announcements remain local. The scoreboard keeps the most recent 100 match rosters, with up to 2,000 matches and 5,000 balance changes per character in account SavedVariables ForeverPvPDB. Back up ForeverPvP.lua after exiting WoW before clearing data. Match export excludes rosters.

## Live verification

1. Check the loading message and all four maps in Edit HUD. Try changing scale and moving panels. Check both Save and Cancel.
2. Queue, accept, check expansion, and compare the objective feed with the default UI.
3. At match end stay on the scoreboard for six seconds. Compare winner, duration, personal numbers, currency changes and rank against Blizzard's panels.
4. Leave, then /reload and confirm one entry in Battlegrounds → Match history. Review **Settings → Tools → Open report** for unsupported events.

Run luajit test.lua from the project root for the simulated checks. They don't validate the live API.

## Battleground updates

During a battle all three sizes show the clock on the left and honor gained with the hourly rate on the right. Rank points return after the match. Live honor uses increases since entering the match when the currency is available. Final results, history, CSV and analytics prefer the same scoreboard honor, including zero. If no score is available, a positive observed gain can serve as an estimate. A tilde marks estimates in history and on the result HUD. Hover the result honor or match totals to compare sources. Observed gains can include other rewards earned inside the battleground.

Forever PvP requests a score refresh every five seconds when supported, listens for UPDATE_BATTLEFIELD_SCORE, and checks both the personal record and your roster row. The server controls delivery. After 20 seconds without a score event or changed values, the expanded panel shows the age of the last update and suppresses unconfirmed zeroes. If WoW withholds values, the addon cannot recover them. Compare with the native scoreboard and the final totals.

The pre-match clock counts down in gold, turns red for the last ten seconds and switches to mint elapsed time at the start. Before the first warning, Est. uses a two-minute preparation window and the instance age when available. A PvP start timer or battleground countdown message replaces that estimate. Waiting means the game has not supplied enough timing information.

Enable **Settings → Battle HUD → Reputation bar** to show faction progress, percentage and reputation gained this battle above the timer and honor. All four battlegrounds are enabled by default. Use the switches below **Reputation bar** to hide the bar in individual battlegrounds. **Hide Exalted** is on by default. Turn it off to show a full bar for Exalted factions. These filters only affect the HUD.

Hover over the bar for your standing and points remaining, or over the gain for rep per hour. The result HUD keeps the final gain and rate. The dashboard shows gains in recent battles, history and match details, plus totals for the selected period and battleground. At Exalted, new gains stop. Previously recorded gains stay visible in the journal and period totals, even with the HUD bar disabled.

The account-wide setting defaults to off and controls visibility. Tracking starts with the first readable faction standing in each battle, even if you enable the bar later. The bar stays hidden when faction data is unavailable. Totals skip battles without a recorded gain.


### Dashboard performance

Match history is the source for dashboard statistics. The addon builds totals, map records and personal bests together on first use for each time range. It reuses these summaries until a match finishes, a late score changes a result, or the time range changes. Caches are kept in memory and rebuilt after a reload.

The HUD continues to update the clock, objectives and honor live. Combat statistics update on scoreboard events. A fallback reads cached scores after three seconds without an initial event or seven seconds without another event.

### Troubleshooting slowdowns

Open **Settings → Tools → Open report** after a warning and copy the newest rows. The addon keeps up to 60 one-minute summaries per character, saved with the normal addon data. The newest minute may be incomplete. The report contains timestamps, counts and any unavailable game event names.

The first columns count received events, including live widget and map notifications and scoreboard updates. Compare these with the number of batches processed, map scans, roster reads, HUD draws and score requests. The regular one-second refresh also contributes to the totals. A high event count with few scans means batching is working. Related updates within 200 ms share a batch.

During a match, chatReadable counts readable group messages, chatHidden counts unavailable messages and chatMatched counts recognized chat calls. Local previews do not increment those counters. The restricted column counts skipped table reads. chatAttempts counts secure callout clicks, chatEchoes counts matching messages seen from your character, and chatFailures counts manual draft failures. Neither column is a count of all Lua errors. If possible, include the exact warning and time with the report.

In the debug report, summaries counts historical summary builds and pages counts dashboard redraws, including manual navigation.

## Team composition

Click the crossed swords in the battleground HUD to compare Alliance and Horde. All class bars use the same scale. Each faction’s bar shows its class count difference. For example, a blue **+2** over Alliance and a red **−2** over Horde mean Alliance has two more players of that class. Ties and missing roster or class data hide the difference. A dash means the scoreboard hasn't reported a faction or enough class information yet. A zero means no players of that class appear in the current roster. The faction headers show player counts, team capacity when known and the average of reported ranks across the whole faction. The full roster shows each available rank beside the player’s name.

Click a class in the center to show only that class on both sides. The addon remembers your selection across matches and UI reloads. Click the selected class again or choose **Show all classes** to clear the saved filter. Click a roster heading to fold or unfold that class on both sides, or use **Expand all** and **Collapse all**. Filtering and folding leave the totals and bars unchanged. Scroll over either roster or drag its scrollbar to move it independently.

Choose **Overview** for a compact comparison and drag the banner to move the window. Choose **Full roster** to return, or click a class in the overview to open its player lists. The window remembers the last view you used across matches and UI reloads.

## Battleground gear

Select a battleground card on Overview or a battleground in Battlegrounds to open Statistics and Match history. In Gear, Battlegrounds only list reputation and quest rewards. Open Gear → Honor & Ranks → Honor gear for purchases with no rank requirement, or All ranks for rank-gated purchases. Mark costs remain visible in both lists. Alterac Valley also has a Quests section.

Open **Gear** and expand **Honor & Ranks** or **Battlegrounds**. **All ranks** groups rewards by rank. **Epic sets** groups only rank-required epic pieces for the selected class by specialization. Rare prerequisites are listed in **Honor gear**. Classes with a shared set have one group. Honor gear and battleground rewards are grouped by equipment slot. Items without a known slot appear under Other. Click a rank, specialization or slot header to collapse or expand its items. Each character remembers these choices separately for each gear source.

Filter by equipment slot. Reset clears the slot, restores the character’s class and clears availability filters. Choosing a class or specialization automatically filters for compatible items. Hover over a class with an arrow to open its specialization menu. Click the class itself for all its specializations, or select **All classes** to clear the class restriction. **Affordable** requires known prices and sufficient balances. **Unlocked** checks known rank, level and reputation requirements. Neither filter assumes quest completion. Missing currencies appear beneath prices. Positive item-level differences are comparisons with equipped items, not recommendations. Offline profiles use equipment saved on logout. Settings → Equipment controls filter memory and item comparisons.

Item IDs, reputation requirements, seal upgrades and honor costs were checked against [DungeonJournal 3.0.14](https://www.curseforge.com/wow/addons/dungeonjournal/files/10479924). No other addon is required. The client supplies localized item names, icons and tooltips. DungeonJournal does not list prices for all reputation items. Opening a merchant records readable prices for catalog items locally per character. Unknown prices appear blank. Recorded prices can vary with discounts and override the built-in reference values.

## Rank gear

Open **PvP → Gear** to browse all fourteen ranks in one scrolling list. The selected character sets the faction and default class. Use the class dropdown to preview another class or All classes. Upgrade prices include only missing components. A green check on the rare item or seal means you already own it. The price and Affordable filter exclude its honor, marks and coin cost. The active character includes equipped items, bags and bank. For offline characters, only saved equipment is available.

## Favorites

**Settings → Equipment → PvP item indicators** is on by default. In Blizzard bags and vendor lists, a gold star at the top left marks a favorite and an icon at the top right identifies a specialization. Shared items have no specialization badge. Hover over a PvP reward to see the set specialization, required rank when applicable and favorite status. These indicators always use the logged-in character’s favorites.

Star items in Gear. Select **Favorites** above Reset to see the selected character’s full list. Selecting a filled star removes that item.

The summary includes all starred items, even when filters hide some. Total excludes owned upgrade components. Each copy of a shared seal covers one starred upgrade. Individual rows show what each upgrade would cost on its own. Unpriced items are flagged and excluded. Missing compares those costs with your honor and marks. Each battleground’s marks are counted separately before adding up the shortages. Gold numbers show what you still need. A green check means you have enough, a dash means none are needed, and a question mark means the balance is unavailable.
