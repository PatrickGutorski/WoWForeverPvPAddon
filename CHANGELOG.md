# Changelog

## Unreleased

- Optionally announce missing group buffs once in instance chat 10 seconds before a battleground starts. Players with reminders enabled coordinate to choose one sender per team. Enable it under Battle Alerts → Panel. Blessing checks scale with available Paladins, up to two distinct blessings.
- Filled flags show captures on the Warsong Gulch scoreboard and friendly flag possession in Warsong Gulch and Darkspear Islands objectives.
- Added stat icons to Personal bests, Overview battleground cards and Recent battles.
- In Warsong Gulch, only the captured flag gets a respawn timer. Picking up the other flag leaves that countdown running.

## 0.3.118

- Find the best battleground for honor or rank points per hour, with or without queue time. Compare sample sizes, track weekly rank progress and review personal objectives and the match timeline.
- Save a different HUD view for each battleground. Choose mouse-only announcement wheels and hide Battle Alerts when empty.
- Battle Alerts shows up to four calls without sender labels or multipliers. Each repeat resets the same alert’s five-second timer. Estimate announcements share only time left and projected outcome. Base targets stay on your HUD.
- Review World PvP rivals and their encounter histories. Possible stealth warnings are opt-in. Outdoor scans stop when tracking and logging are disabled.
- Fixed delayed rank points after closing results, time calculations for late joins, lifetime totals and final honor reporting. Previously earned reputation stays visible.

## 0.3.117

- Adjust each HUD panel’s width separately from scale. HUDs now use consistent text sizes and spacing.
- Right-click an enemy in Threat Tracker to manage Kill on Sight. Dashboard rows have a compact reason dropdown, a remove button and more room for fight results.
- Battle Alerts includes your own announcements and recognizes more group callouts. Use `/fpvp testalert` to test it. Hovering to open announcement rings is now optional and off by default.
- Darkspear Islands keeps forecasts through bonus scores and brief score interruptions. Callouts use Ship and Tower. Both Darkspear Islands and Warsong Gulch show estimated flag respawn timers.
- Epic PvP upgrade costs now exclude owned rare pieces and seals. Green checks identify the items you already have.

## 0.3.116

- Threat Tracker recovers visible nameplates after reload and shows temporary battleground rows when WoW hides enemy IDs. Use `/fpvp threats` to see why units were skipped.
- Left-click a temporary row to ping that enemy without changing targets. If combat prevents a new click binding, hover and use the WoW ping key. Direct row pings still need live confirmation.
- Favorites separates overall costs from battleground marks. Gold highlights shortages and green checks show which costs you can cover.

## 0.3.115

- Open announcement wheels from the full objective row. Win estimates now sit with the score, and Small view includes the estimated time remaining.
- The dashboard header shows Field of Honor progress. The PvP quest list highlights your active quest.
- PvP reward tooltips show specialization, rank and favorite status. Bags and vendors show favorite stars and specialization icons. Toggle these under Settings → Equipment → PvP item indicators.
- Fixed the reload warning by removing restricted ping event registrations. Threat Tracker now tries to mark an enemy for eight seconds when readable ping chat identifies a single tracked player. Live testing of chat matching is still pending.

## 0.3.114

- Threat Tracker shows full enemy names when available, hides locations in tooltips and keeps rows in place when you hover or change targets. Left-click anywhere on a row to target that enemy.
- Outside combat, click the selected enemy again to send an information ping. In combat, Shift+left-click a bound row to send an Attack ping on your current target.
- Gear headers distinguish earned, current and locked ranks with colors and labels. PvP Quests shows a dash for quests missing from your log.

## 0.3.113

- Games, wins, losses and win rates now follow the selected time range across the Overview summary, battleground cards and map details.
- All Time uses WoW lifetime statistics when available and falls back to saved matches. Shorter periods use saved matches, with undecided battles excluded from win rates.

## 0.3.112

- Joining Warsong Gulch or Darkspear Islands mid-match now restores flag states from live markers, visible carrier buffs and objective tooltips. A steady absence of carrier markers can also indicate a flag at home.
- Recovered flags use the same faction colors, carried highlight and half-opacity home bar as announced flags. Warsong icons keep their owning faction colors.

## 0.3.111

- Arathi Basin and Darkspear Islands ignore temporary 0–0 scores on late entry. Darkspear measures complete scoring intervals for each faction and pauses predictions when ownership is unknown and a score stops updating.
- Battleground scores refresh on late entry. Warsong and Darkspear flag bars show the carrier’s faction with a sweeping highlight you can preview in Edit HUD.
- Drag HUD elements into place, filter reputation by battleground or Exalted standing, and announce match estimates. Every announcement wheel includes a center Cancel option.
- Match results and duration now appear in the scoreboard. Team composition shows class differences for both factions. The HUD, alerts and Threat Tracker stay below Blizzard windows.

## 0.3.110

- Battle results now appear inside the crossed-swords badge. Click anywhere on a Recent battles or Match history card to open the scoreboard.
- Recent battles gives Honor, Reputation and Rank points separate columns. Battleground cards center hourly honor and rank point rates with their icons.
- At Exalted, the addon stops tracking gains for that faction and hides its gains from the HUD, history and dashboard totals. Earlier records stay saved.

## 0.3.109

- Objective timers now show a chat bubble in battle and in **Edit HUD**. Outside combat, click the name or timer to share the countdown in instance chat. A green check confirms your message appeared.
- Timers use softer gold and align with the progress bar. Objective names and timers use 11 px text, with long Alterac Valley names shrinking to fit.
- Queue columns, session rates and queue cards now have more consistent spacing.

## 0.3.108

- The overview highlights your next reward and remaining rank points. Vertical dividers separate the totals, and the artwork keeps its original proportions.
- The battle HUD separates scores from match information. The thinner violet reputation bar shows your progress and percentage. Hover over the gain for reputation per hour.
- Reputation uses lavender across the HUD and dashboard. Killing blows use orange.
- **Edit HUD** returns to the earlier **Size & Position** controls. The Flank, Stack and Split presets are no longer available.

## 0.3.107

- Enable **Settings → Battle HUD → Reputation bar** to see faction progress, reputation gained and rep per hour during a battleground and on the result HUD.
- Review gains in recent battles, match history and individual results. The dashboard totals recorded reputation by battleground and selected period. Older matches without reputation data are excluded.

## 0.3.106

- **Edit HUD** now offers Flank, Stack and Split quick layouts. You can still drag panels directly in the game and pull them away to detach.
- Choose one anchor point to set both edge and alignment. Locks show unavailable edges. Type a gap or offset for precise spacing.
- The compact header puts the preview map, state and **Snap to grid** together. **Reset all** asks for confirmation before changing the draft.

## 0.3.105

- Arrange Battle Alerts and Threat Tracker from **Edit HUD** in the sidebar. Drag a parent to move its group, slide attached panels along edges, or pull away to detach. Position options let you adjust alignment, offset and gap.
- **Grid** shows the grid and snaps the top-left corner. **Off** hides it. Previous Panels snapping defaults to Off and separate panels stay independent.
- Inline Battle Alerts stays visible between calls. Standalone alerts share the Threat Tracker header style, and alert indicators now use the same inset in every placement.
- Renamed Maps to **Battlegrounds** and added a flag icon. The attack wheel now shows **Cancel** in the center.
- Objective reports use prepared instance chat macros outside combat. During combat, use the callout wheel. Objective clicks no longer open blocked chat drafts.

## 0.3.104

- Edit HUD keeps Battle HUD, Battle Alerts and Threat Tracker visible together in every sample state.
- Switching tabs preserves the selected map and state. Alerts follow your inline or separate placement setting. Gameplay visibility is unchanged.

## 0.3.103

- Threat Tracker now stays visible in enabled areas with a zero count when no enemies are detected.
- To restore the previous behavior, turn on **Settings → Threat Tracker → Panel → Hide when empty**. Your area settings stay unchanged.

## 0.3.102

- Threat Tracker now fits each enemy on one row. Names fade after contact, stealth warnings show an icon and countdown, and Kill on Sight reasons appear on hover.
- Threat Tracker and Battle Alerts now have white titles. A teal background marks your target, and enemy levels turn red only when more than two levels above yours.
- Combat and honor stats use consistent colors across the HUD, dashboard, history and scoreboards. Both hourly gain rates stay gray on the HUD.

## 0.3.101

- Fixed missing battleground ranks. Player rows now show the scoreboard rank as a gold number without an icon.
- Added average rank to both faction headers in Overview and Full roster. Averages exclude unavailable ranks and stay unchanged when filtering by class.
- Enlarged and centered the Alliance and Horde crests.

## 0.3.100

- Switch between a movable Overview and Full roster. Team composition remembers your view and class filter across matches and UI reloads.
- Compare classes on a shared scale. A faction-colored +2 shows which side has two more players of that class. Missing roster data appears as a dash.
- Select a class to filter both teams, scroll each roster independently, or expand and collapse all groups.

## 0.3.99

- The minimap button now uses the Battle HUD helmet.
- Added a play icon and a brief highlight to sound preview buttons.
- Capitalized Battle Alerts event descriptions and incoming counts.

## 0.3.98

- Removed the Players dashboard page and its repeat-player statistics. Match scoreboards and World PvP encounters remain available.
- The addon now clears old Field Log entries for all characters at login. Match history, World PvP encounters, balance changes and settings are preserved.

## 0.3.97

- Removed Field Log and its filters. The addon no longer saves individual honor messages, duel results or unattributed deaths.
- Battleground statistics, the live duel timer and World PvP encounters remain available. Existing Field Log entries remain in saved data.

## 0.3.96

- Open Edit HUD with `/fpvp edit` to preview, move and resize panels. Enter exact coordinates or percentages, drag a corner, or snap to the grid or nearby panels. Panels stay fixed during play.
- Configure Battle HUD, Battle Alerts and Threat Tracker in the Settings sidebar. Each panel has its own area rules. All three are hidden in raids and dungeons by default.
- Remember the last battleground view across matches. Previewing a sample leaves the saved view unchanged.
- Replace voice announcements with optional ping sounds. Remove `/fpvp test` and keep samples in Edit HUD.
- Find diagnostics, match export and session reset together under Tools.

## 0.3.95

- Move and pin the separate Nearby Enemies panel from World PvP settings even when no enemies are nearby. Attached mode preserves your pin preference.
- Match the main HUD with a compact header, right-aligned enemy count and slimmer status indicators.
- Remove enemy health bars, their setting and health polling.

## 0.3.94

- Move and pin the separate Announcements panel outside battlegrounds while its settings are open.
- Disable the position control when announcements appear below objectives, preserving the saved pin preference.

## 0.3.93

- Pin the HUD, separate Announcements panel or Nearby Enemies panel from its dotted drag bar. Unpin in Settings to restore the bar.
- Align announcement spacing across all four battlegrounds.
- Make post-match damage and healing totals easier to compare with larger numbers and color-coded cards.

## 0.3.92

- Click timed objectives and flags to share countdowns in battleground chat.
- Share match estimates and base targets in Arathi Basin and Darkspear Islands, captures needed in Warsong Gulch, and fortifications remaining in Alterac Valley.
- See which gear your active character owns and preview individual voice lines even in Ping only mode.
- Improve HUD announcement readability and fix preview backgrounds and tilde rendering.

## 0.3.91

- Track weekly Field of Honor quests and find Wizzik on the Tanaris map.
- Call Warsong Gulch flag carrier routes with directional wheels and voice alerts.
- View battleground events and team calls together in Announcements. Choose spoken alerts or a ping and toggle audio from the HUD.
- Preview layouts in settings, hide or show the addon from the minimap, and Shift-left-click dashboard items to link them in chat.

## 0.3.90

- All-time battleground counts and win/loss records now include matches played before installation when WoW character statistics are available.
- The compact HUD now shows the same rank progress and point totals as the dashboard.
- Added drag handles to the unlocked HUD and detached PvP panels.

## 0.3.89

- Added World PvP 2.0 with exact-name click targeting, combat-safe row assignments, target highlighting and optional health bars with centered percentages.
- Added nameplate recovery, visible group target discovery and an option to enable enemy nameplates.
- Improved killing blow identification, death recap retries and duplicate filtering. Encounter tooltips now show available location and killing spell details.

## 0.3.88

- Grouped the four battleground marks more closely beside honor and increased count readability.
- Kept the outside HUD compact and fixed queue rows extending beyond its background.
- Added faction backgrounds for the HUD and dashboard and enlarged character portraits.
- Balanced the timer and honor columns and simplified the post-match combat summary.
- Aligned Alterac Valley rows and added faction colors for captured bases in Arathi Basin and Darkspear Islands.

## 0.3.87

- Added installation, update and troubleshooting instructions and the project changelog.

The following changes accumulated after the initial repository import:

### Added

- Team announcements below battleground objectives, with countdowns, a gameplay HUD toggle, and a detachable panel.
- A Score HUD mode between Small and Objectives.
- Looping announcement previews and individual battleground voice previews in HUD debug.
- Optional spoken player callouts and objective updates, including neural English voices, independent voice volume, and per-battleground objective filters.
- World PvP encounter tracking, a nearby enemy panel, a local Kill on Sight list, and optional stealth warnings.

### Changed

- Simplified character selection and widened the journal navigation and content area.
- Refined Alterac Valley fort scores, assault icons, and ownership colors for bunkers, towers, and graveyards.
- Adjusted detached announcement spacing, heading, icons, and numeric countdowns.
- Kept the minimap button available during battlegrounds.
- Restricted the separate announcement panel to battlegrounds and practice views.

## Initial repository import

- Imported the existing Forever PvP addon, README, test harness, media, design sources, and preview assets.
- Existing features included an adaptive battleground HUD, session analytics, match history, rank progress, a gear catalog, and team callouts.
