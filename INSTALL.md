# Installing Forever PvP

Forever PvP targets World of Warcraft Forever 1.60.1.

## Download and install

1. Open the [repository](https://github.com/PatrickGutorski/WoWForeverPvPAddon), select **Code → Download ZIP**, and extract the download.
2. Find the `ForeverPvP` folder inside the extracted project. Alternatively, extract the included `ForeverPvP.zip` and use its `ForeverPvP` folder.
3. Copy that folder into your Forever client's `Interface/AddOns` directory. Create `Interface` and `AddOns` if needed.
4. Confirm this layout:

   ```text
   <Forever client>/Interface/AddOns/ForeverPvP/ForeverPvP.toc
   <Forever client>/Interface/AddOns/ForeverPvP/Engine.lua
   <Forever client>/Interface/AddOns/ForeverPvP/Media/
   ```

5. Restart the client. At character selection, select **AddOns** and enable **Forever PvP**.
6. Log in and click the helmet minimap icon. Use `/fpvp minimap` to restore the icon if needed.

Copy the entire addon folder, including all media files. Development files such as `design`, `previews`, and `test.lua` are not required. No other addon is required.

## Optional interface designs

1. Download **main** from the [project](https://github.com/PatrickGutorski/WoWForeverPvPAddon) using **Code → Download ZIP**. The release archive contains the previous standalone addon.
2. Copy `ForeverPvP` and any of the following folders from the same download directly into `Interface/AddOns`. They belong side by side. Update the core and designs together. Copy each folder in full, including the Lua files, manifest and artwork.

   | | | |
   |---|---|---|
   | `ForeverPvP_Atlas` | `ForeverPvP_Director` | `ForeverPvP_Epic` |
   | `ForeverPvP_Guide` | `ForeverPvP_Launcher` | `ForeverPvP_Linear` |
   | `ForeverPvP_Nova` | `ForeverPvP_Rival` | `ForeverPvP_Signal` |
   | `ForeverPvP_Studio` | `ForeverPvP_StudioDark` | `ForeverPvP_Trophy` |
   | `ForeverPvP_WarRoom` | | |

   Studio Dark shares its artwork and layout with Studio. Copy and enable both folders to use dark mode.

3. Restart the client. At character selection, enable **Forever PvP** and the designs you want to test. You can enable all thirteen together.
4. Type `/fpvp ui` or Shift-click the minimap helmet and choose a design outside combat. Changes apply immediately. Finish any open HUD edits first.

The addon remembers your choice. Without an available saved choice, one enabled design opens automatically. With several enabled it starts on Original until you choose. To return to the original interface, type `/fpvp ui original` or disable all optional designs. Keep **Forever PvP** enabled for all designs.

## Updating and saved data

Close the client and replace the installed `ForeverPvP` folder with the downloaded version. Leave your client's `WTF` folder intact: it holds saved settings and records. Existing saved records remain compatible with the current version.

Updates from version 0.3.49 onward can use `/reload` after replacing the files. Restart the client when updating from older versions or when the addon does not appear in the AddOns list.

## Troubleshooting

- **Addon not listed:** check the manifest path above. Do not copy the whole GitHub project folder into AddOns or nest one `ForeverPvP` folder inside another. Restart the client after correcting the layout.
- **Journal icon missing:** enter `/fpvp minimap` to show the icon and restore its default position.
- **Silent pings:** Check Sound Effects in the game and Ping volume under Settings → Battle Alerts → Ping sounds.
- **Wrong client version:** this project targets Forever 1.60.1; compatibility with other WoW clients is not established.

See the [README](README.md) for gameplay controls and feature details.
