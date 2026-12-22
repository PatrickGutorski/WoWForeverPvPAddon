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
6. Log in and click the crossed-swords minimap icon. Use `/fpvp minimap` to restore the icon if needed.

Copy the entire addon folder, including voice and media files. Development files such as `design`, `previews`, and `test.lua` are not required. No other addon is required.

## Updating and saved data

Close the client and replace the installed `ForeverPvP` folder with the downloaded version. Leave your client's `WTF` folder intact: it holds saved settings and records. Existing saved records remain compatible with the current version.

Updates from version 0.3.49 onward can use `/reload` after replacing the files. Restart the client when updating from older versions or when the addon does not appear in the AddOns list.

## Troubleshooting

- **Addon not listed:** check the manifest path above. Do not copy the whole GitHub project folder into AddOns or nest one `ForeverPvP` folder inside another. Restart the client after correcting the layout.
- **Journal icon missing:** enter `/fpvp minimap` to show the icon and restore its default position.
- **Voice previews are silent:** check the client's game audio settings and the addon's voice volume settings. Keep all downloaded voice assets in place.
- **Wrong client version:** this project targets Forever 1.60.1; compatibility with other WoW clients is not established.

See the [README](README.md) for gameplay controls and feature details.
