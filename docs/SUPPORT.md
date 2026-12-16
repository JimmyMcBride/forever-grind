# Forever Grind setup and recovery

## First farm

1. Use WoW Forever 1.60.1, interface 16001. Exit the game. Download the versioned `ForeverGrind-*.zip` from an approved [release](https://github.com/JimmyMcBride/forever-grind/releases). The repository source archive has a different layout.
2. Extract into `World of Warcraft/_forever_/Interface/AddOns/`. Check that `ForeverGrind/ForeverGrind.toc` is one level below AddOns. Check capitalization on Linux. Enable Forever Grind at character selection.
3. Sign in and type `/fg` to open the journal. **Wait** means the next credited kill or confirmed corpse loot can start tracking. After a kill, check **Current** and verify your XP and loot.
4. **Pause** excludes new time and gains. **Play** resumes the same farm. **Save** closes it into permanent history. **Stop** retains it under Unsaved, where only the latest 20 sessions remain. Choose **Keep** to promote a temporary entry.
5. Open the saved report, inspect Loot and Route, then use **Play** when ready to arm a new farm. Reloading pauses an active farm.

## Upgrade, remove or roll back

Exit WoW completely before copying files. Save a dated backup outside the game directory of the existing `Interface/AddOns/ForeverGrind` and these files under `_forever_/WTF/Account/`, including adjacent `.bak` files if present.

- `<account>/SavedVariables/ForeverGrind.lua` holds account settings and shared history.
- `<account>/<realm>/<character>/SavedVariables/ForeverGrind.lua` holds that character’s unfinished farm. Back up each character you use.

Replace only the addon folder with the new folder. Keep the saved files in place. Launch WoW and check the saved journal, positions and paused session. Version 0.4.4 reads schema 2 and migrates schema 1. Keep the backups while testing.

To remove Grind, disable it or remove the addon folder after exiting. Keep the saved files for later recovery. If an upgrade fails, exit again, back up the failed state separately, then restore the previous addon folder and both matching sets of saved files. Restoring earlier data loses progress recorded since that backup. Never force a newer schema into an older client. No previous backup? Disable Grind and ask for help before changing the live files.

## FAQ and troubleshooting

**Do I need another addon or desktop process?** No. Without prices Grind estimates loot from coin and vendor values. Optional auction sources and their limits are listed in the [README](../README.md#auction-prices). Hourly external Market Watch data covers US Normal Alliance. Local in-game prices depend on the market and the installed pricing addon.

**Why is the XP bar missing or duplicated?** Check that XP is enabled and you are below the level cap. Classic uses Blizzard’s bar. Compatible EllesmereUI activates automatically. Set its Action Bars → XP Bar → Visibility to Never to leave the Grind bar visible. Use Unlock Mode to move it. The green + restores hidden controls. In Classic try `/fg settings` → **Reset bar position**.

**Why are my prices different?** Check the active provider and quote age under `/fg settings`. Inspect an item in **Loot** for its recommendation. Refresh the provider’s auction data. Older, unavailable or low-demand quotes can fall back to vendor. Closed reports retain their closing prices. Estimates do not guarantee sales.

**Why are kills or routes incomplete?** Restricted events, missing coordinates, loading screens and unidentifiable creatures can leave gaps. Pins mark your location at each recorded kill. Existing older farms may have no route.

**How do I isolate a conflict?** Pause first. Test with only Grind enabled in a disposable profile, then restore optional addons individually. If necessary, turn on `/console scriptErrors 1`, reload, reproduce once and record the first error. Restore your previous setting with `/console scriptErrors 0` if it was off.

## Feedback and privacy

Use [GitHub Issues](https://github.com/JimmyMcBride/forever-grind/issues/new/choose) for bugs and suggestions. Run `/fg diagnostics` and copy only the resulting line. It reports addon and client versions, layout, session state, pricing mode and schema versions. Include the steps, expected result, actual result, locale and relevant optional addon versions. Redact names, paths, chat, coordinates, notes and account details from errors and screenshots. Never upload SavedVariables, the WTF directory, system logs, tokens or webhooks. Reports are public.
