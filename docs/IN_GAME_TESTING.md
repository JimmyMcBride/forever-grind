# Live-client verification

Target: Forever **1.60.1.70959**, interface **16001**. Every checkbox below is **pending**. Automated checks are not live-game results. Record date, character/locale, build, other UI addons, steps, actual result, and any Lua/blocked-action warnings when testing.

## Integration checks for 0.4.4

- [ ] Upgrade from a saved Classic preference with EllesmereUI active. Confirm automatic integration without a prompt. Disable EllesmereUI and reload, then enable and reload again. Verify Classic fallback, independent positions, unchanged history and paused progress.
- [ ] With Market Watch active, search for a looted item, then scan while paused. Verify its live quote, age and source change without reloading. Check an unrelated search, another selected provider and a saved report stay unaffected.
- [ ] Check the requested and active sources in both settings views and item details. Disable the requested addon, then restore it. Inspect an undated quote and a stale one.
- [ ] Compare coin plus vendor baseline and after-cut AH estimates. Verify low-demand items contribute vendor value only once. Check unknown demand leaves eligible AH estimates visible with a warning.

## EllesmereUI interface

- [ ] With EllesmereUI’s built-in XP bar set to **Visibility → Never**, reload with EllesmereUI enabled. Check that only the Forever Grind XP bar and its controls appear.
- [ ] Compare current XP, rested XP, completed-quest overlay, projection tooltip, and running-session ETA. At max level or with XP disabled, verify farm actions and **Log** stay reachable.
- [ ] With rested XP and a completed quest, check for rose from current XP to the shorter endpoint, then violet for extra rested XP or amber for extra quest XP. At normal and small scales, verify the colors stop at level end and current XP stays readable. Hover for the two amounts, then turn off the quest overlay to see the full-height rested fill.
- [ ] Collapse and reopen the farm controls using the red minus and green plus signs. Verify equal space above and below the collapsed XP bar. Check that the XP bar stays in place, the farm keeps tracking, and the toggle remains reachable at the level cap. Reload with controls hidden, then reopen them. Verify time to level sits at the left and XP stays centered.
- [ ] Move the bar with EllesmereUI Unlock Mode and reload. Verify the new position and the mover’s settings link. Disable EllesmereUI, reload and confirm its position is independent.
- [ ] Start a farm, collect XP and loot, then switch modes. Confirm the same farm is paused with its existing time, items, and route. Resume, verify a single new kill and loot receipt, then save and open that farm in the other mode.
- [ ] Open the dedicated journal via **Log**. Check that reports, name/notes, route, map controls, and loot work. Disable EllesmereUI and reload to verify Classic fallback with the same history.

## Classic native XP bar

- [ ] Current/required XP and percentage agree with the character; completed-quest rewards, projection, and partial-data details appear in the tooltip without extra quest text on the bar.
- [ ] Running-session time to level matches XP remaining / active-session XP rate, rounded up to minutes. It hides before a rate exists and while armed/paused/stopped; unturned-in quest rewards do not reduce the ETA. Narrow bars shorten the wording.
- [ ] Complete/remove/turn in quests; uncached rewards resolve asynchronously without changing the selected quest or map.
- [ ] Resize native bar; narrow text fits; gold projection covers only current-to-projected progress and clips correctly.
- [ ] Cross a level with ready rewards; level-ready overflow refers to the current requirement only.
- [ ] Rested region, native animations, mouse behavior, and native tooltip content remain functional.
- [ ] With and without rested XP, verify a full-height gold projection with a straight leading edge mid-level. Check zero XP, exact level completion and overflow at multiple UI scales. Both rounded ends must stay inside the frame. Toggle the projection off to confirm native rested XP remains intact.
- [ ] Switch to reputation, hide/replace XP bar, and test level cap; strip remains functional and explains unavailable enhancement.
- [ ] Toggle XP text and projection; native text restores; reload retains settings.

## Acquisition and time

- [ ] First solo and group credited kill starts armed session; include full first-kill XP, including rested/bonus XP.
- [ ] Verify localized kill/loot/money messages in the installed locale.
- [ ] First confirmed zero-XP kill starts at its notification. Without usable kill events, first confirmed grey-mob corpse item or coin starts at receipt; empty corpse does not. Test manual and auto loot, delayed looting, multiple corpses, full bags, and failed acquisition.
- [ ] Running session counts exploration and quest XP separately from combat. Cross a level; check actual delta.
- [ ] Gather herb/ore, loot container, receive stack quantities; source and total quantities match receipts.
- [ ] Confirm fixed and selected quest rewards only; test single/multiple choices, currency choices, and quest automation. No duplicate pushed-item reward, coin, or XP accounting.
- [ ] Buy, trade, receive mail, craft, sell, bank, discard, and loot again: only new eligible acquisitions increase the ledger.
- [ ] Pause around loot/XP events; no late callbacks enter a fresh session. Resume includes new gains only.
- [ ] Logout and reload while running/armed/paused/stopped; unfinished sessions remain paused and inactive observations are rebaselined.
- [ ] Travel, wait, die, pause, and return after offline time; active rates exclude only armed/paused/offline intervals.
- [ ] Compare strip/report kills/hour against recorded kills × 3600 / active seconds (30 kills in 10 active minutes = 180/hour). Zero-XP kills count, duplicate notifications do not, downtime lowers the rate, pause/offline time holds it, and Stop/Save freezes it. Reload retains counts/rates; old missing history shows a dash and partial legacy history an asterisk. Check the wider strip and five report metrics for clipping at normal/small UI scales.

## Valuation and journal

- [ ] With a snapshot-only Market Watch on US Normal Alliance, confirm the snapshot age in `/fg settings`. With Auctionator loaded, check that Auto prefers a fresh snapshot and switches to Auctionator if it expires.
- [ ] Test each available pricing addon alone and several together. Switch Price source in Classic and EllesmereUI, reload to check persistence, and disable the preferred addon to check Auto fallback. With no source or AH estimates off, expect vendor values.
- [ ] Compare Auctionator scan prices and whole-day ages, TSM and Auctioneer undated estimates, and AHDB, Naowh Forever and Forever Ledger prices and timestamps with their source addons. Check missing and stale item quotes use vendor value.
- [ ] For an auctionable item, compare the lowest listed unit price in Market Watch with the Forever Grind Loot report. Verify quantity, 5% cut, age, and upside. Test mixed bound/unbound copies and bag update timing.
- [ ] Request uncached item information; pending quantities resolve against the original session even after stop/new session.
- [ ] Download a new Market Watch snapshot and reload WoW. Unfinished sessions revalue. Stopped and saved sessions retain their prices and settings, including originally missing quotes.
- [ ] Manually verify vendor baseline, vendor route, AH proceeds, projected total, and both hourly comparisons against a small known ledger.
- [ ] Save vs Stop, name/notes edits, sorting, filters, temporary promotion, deletion confirmation, and 21st-entry eviction across reloads.
- [ ] Compare two characters/realms: shared history, independent unfinished sessions, persistent strip settings.
- [ ] Verify start/end map, zone, subzone, coordinates, visited-zone times; unavailable map coordinates say unavailable.
- [ ] Move/lock/scale/reset strip, test UI scale/small screens, native Settings scrolling, tooltips, journal navigation, and ESC.
- [ ] Select a session for its full-width report; Back restores Saved/Unsaved/Current tab, filters, sorting, and page. Reopen after closing; select a different session and verify Overview/top reset.
- [ ] Check report headings, aligned XP/earnings values, separate baseline comparison, incomplete-data notices, and persistent headline metrics at normal and small UI scales. Inspect clipping and wrapping of long names, item links, coordinates, notes, and large money values.
- [ ] Switch Overview/Loot/Session details; scroll, select a loot row, type an edit, and wait for live updates. Scroll positions, selected item, and unfinished edits remain intact. Item tooltip and independently scrolling recommendation details work.
- [ ] Rename/add long notes, promote an Unsaved report, delete with confirmation, and compare frozen pricing assumptions with original totals. Start/end locations and visited zones remain accessible, with zones sorted by active time.
- [ ] Inspect Lua errors and blocked-action/taint warnings during combat and out of combat with normal UI addons.

## Routes, mob history, and navigation

- [ ] Update from 0.1.2 with saved, temporary, and unfinished sessions. Settings/prices/history survive schema 2 migration; old closed records show no recorded route, and resumed legacy records identify partial capture.
- [ ] Solo/group/raid, player/pet, zero-XP, ranged, and simultaneous AoE kills produce correct counts. Unrelated nearby deaths, looting old corpses, area loot, repeated notifications, and multiple items from one corpse do not inflate counts.
- [ ] Compare kill names/counts and assigned XP to known mobs/native XP. Unknown identities, restricted events, and ambiguous same-name NPCs show honest notices and unassigned XP without Lua errors. Delayed XP notifications retain correct total XP.
- [ ] Confirm markers use the player's position at kill receipt, not enemy position or later looting position. UNIT_DIED alone does not start a session; source/event coverage remains explicit.
- [ ] Move, stand still, turn corners, pause/resume, reload, change zones/floors, teleport/hearth, die/ghost, and pass through loading screens. Travel lines sample movement and break at gaps without bridging offline/paused travel. Stop/save captures endpoints.
- [ ] Route tab retains summary values and editing controls. Verify map artwork alignment, clipping at viewport edges, arrows, S/E markers, long map names, small screens, and normal/high UI scale.
- [ ] Cycle visited maps/floors, pan/zoom/Fit, and toggle Route/Kills/Ends. Clusters change with zoom, show counts/mob/time tooltips, and zoom on click; selected mobs highlight their locations. Sort every mob-table heading and scroll long lists.
- [ ] Leave a live Route report open while moving/killing and typing edits. Map view, selected mob, table scroll, and edits survive refresh. Selecting another session resets the view. Hidden maps do not continue drawing.
- [ ] Show a saved/current session on Blizzard's world map. Native pan/zoom/floors/quests and Questie pins work alongside it; switching sessions leaves one overlay; Hide removes it. Deletion/eviction removes an active session overlay.
- [ ] Click a point and explicitly set a native waypoint on supported/unsupported maps. Test TomTom absent/present, existing unrelated waypoints, replacement of this addon's waypoint, arrow behavior, and nonpersistent waypoint options. No recording action creates a waypoint automatically.
- [ ] Stop/save freezes route and mob history. Keep retains the same route; deletion and the 21st temporary entry remove route data with the session. Reload deduplicates already-recorded GUID/chat evidence.
- [ ] Watch memory/frame counts and rendering during a long session with many kills. Inspect clipping, input handling, combat/PvP restrictions, Lua errors, and blocked-action/taint warnings with normal UI addons.

No game-client results have been recorded for this preview.

## Farm comparisons (0.5.2)

- Loot unbound materials into the reagent bag with fresh AH prices above vendor after fees. Check the AH recommendation and net rate, then save the session.
- Refresh the same items in Market Watch. Sort saved and unsaved sessions by Now g/h. Compare the overview to the list and confirm recorded rates stay fixed.
- Check rising, falling, unchanged and missing unit prices in Loot. Select an item to compare both quotes. Verify the six metrics fit in Classic and EllesmereUI.

## Inventory and net earnings (0.5.1)

- Check standalone Grind with no advisor controls or highlights, then enable Market Watch 0.6.9 for swap matching.
- Use expendable test stacks. Cancel a deletion first. Confirm a partial deletion, then a full one with old and new units. Verify original counts, net, profit and matched swaps after the next drop. Repeat with loot closed or reopened. Check cursor and gamepad confirmation.
- Compare vendor sale and buyback amounts, repair payment, potion use, banking, sorting, trade and crafting. Verify uncertain losses leave earnings unchanged and show a warning. Check rapid sales and immediate merchant close.
- Pause, reload, resume, save and reprice. Verify frozen records, pre-upgrade history, pending item metadata, no duplicate losses, net sorting and negative profit formatting.
