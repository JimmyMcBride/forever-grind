# Changelog

## 0.5.2 — 2026-12-24

- Compare farms at current auction prices with sortable Now g/h and signed changes. Reports keep their recorded estimates.
- See current gold per hour in the session overview and compare AH unit prices in Loot. Missing quotes appear as a dash.
- Include the reagent bag when checking item binding and inventory changes so eligible materials can use AH prices.

## 0.5.1 — 2026-12-24

- Move Loot Advisor to Forever Market Watch 0.6.9. Keep inventory and session reports in Grind, with optional swap matching.

## 0.5.0 — 2026-12-17

- Add Loot Advisor and net gold/hour, with retained stacks, vendor sales, expense and swap details.

## 0.4.4 — 2026-12-16

- Added a Forever Grind addon icon and `/fg diagnostics` for support.
- Added an installation and recovery guide, credits, license, and release checksums.
- Preserved the automatic Classic and EllesmereUI behavior and version 2 saved data.

## 0.4.3 — 2026-12-16

- Use a plain green plus to expand the EllesmereUI farm controls and a red minus to collapse them.

## 0.4.2 — 2026-12-16

- Automatically use active, compatible EllesmereUI or fall back to Classic. Removed the manual interface selector and reload dialog.
- Show WoW minus and plus icons for hiding and restoring farm controls. Match the top and bottom padding on the collapsed XP bar while keeping it anchored.

## 0.4.1 — 2026-12-16

- Reuse the current farm valuation when refreshing the strip and journal together. Calculate each session once per list refresh when sorting by rates. Prices still update across refreshes.

## 0.4.0 — 2026-12-16

- Choose Reload Now, Later or Cancel when switching Classic and EllesmereUI. Reloading preserves progress and pauses a running farm.
- Apply live Market Watch search and scan prices to unfinished farms. Keep stopped and saved quotes frozen.
- Show requested and active pricing sources, quote ages and fallback reasons in settings and reports.
- Separate coin plus vendor baseline from projected earnings. Count low-demand items at vendor value and flag estimates with unknown demand.

## 0.3.5 — 2026-12-15

- Detect Forever Market Watch, Auctionator, TradeSkillMaster, Auctioneer, AHDB, Naowh Forever and Forever Ledger. Choose Auto or a loaded price source in Classic and EllesmereUI settings.
- Reprice unfinished farms when switching sources. Keep the source and quotes in closed reports. Restart WoW for the new file list.

## 0.3.4 — 2026-12-15

- Show rested and completed quest XP on one EllesmereUI bar. Rose marks the overlap, violet marks rested XP alone, and amber marks quest XP alone.

## 0.3.3 — 2026-12-07

- Use Forever Market Watch's US Normal Alliance snapshot for unfinished farm estimates. Match by item ID and use the lowest listed price.
- Default to a two-hour maximum quote age and show the loaded snapshot's age. Keep frozen prices in existing session reports.

## 0.3.2 — 2026-12-03

- Add a chevron to hide or show the EllesmereUI farm controls without moving the XP bar or interrupting a farm. Save the choice across reloads.
- Move the time-to-level estimate to the left edge of the EllesmereUI XP bar and keep XP totals in the center.

## 0.3.1 — 2026-12-03

- Show overlapping quest XP and rested XP in separate gold and violet bands in EllesmereUI mode. Keep the gold quest projection along the top of Blizzard’s XP bar when its native rested fill is visible.
- Show each amount in the XP tooltip.

## 0.3.0 — 2026-12-03

- Add an optional EllesmereUI interface with a Forever Grind XP bar, Unlock Mode positioning, native EllesmereUI settings, and a dedicated themed journal.
- Use one tracker and the existing account and character databases across both interfaces. Switch with `/reload` and resume unfinished farms with **Play**.
- Keep Classic as the default and fall back to it when EllesmereUI’s plugin API is unavailable.

## 0.2.1 — 2026-11-22

- Add session-wide kills/hour to the compact strip and persistent report metrics, using recorded kills divided by active hours. Include recorded kill totals in the strip tooltip and Session details.
- Exclude paused/offline time, retain closed-session rates, and distinguish unavailable or partial legacy kill history. Keep the existing credited-kill accounting and saved-data schema.

## 0.2.0 — 2026-11-21

- Record per-session travel routes and player-position kill markers, with explicit gaps for pauses, map changes, missing coordinates, and teleports.
- Add confirmed zero-XP player/group/pet kills, persistent deduplication, per-NPC/name counts, kills/hour, confidently matched XP, and capture notices without restricted combat-log dependence.
- Add a Route report tab with native map artwork, pan/zoom, map selection, clustered kills, mob filtering/sorting, and a selected-session world-map overlay.
- Offer explicit native waypoints and optional nonpersistent TomTom navigation; preserve unrelated waypoints and map interactions.
- Migrate saved data to schema 2 while keeping old histories and unfinished sessions. Old sessions have no invented route; resumed legacy runs mark partial capture.
- Extend Lua 5.1/mock coverage for routes, kill ordering/reload, restrictions, map rendering/navigation, migration, and existing accounting invariants.

## 0.1.2 — 2026-11-20

- Replace the narrow journal details panel with full-width Overview, Loot, and Session details reports, keeping XP/hour, estimated gold/hour, active time, and total XP visible.
- Align earnings and XP breakdowns; separate the vendor-only comparison and data notices. Add selectable loot rows, recommendation details, wrapped notes, and zones sorted by active time.
- Preserve list navigation, report scrolling, selected items, and unfinished edits during updates. Keep promotion/deletion and frozen pricing behavior without changing saved data.

## 0.1.1 — 2026-11-20

- Replace completed-quest/projection bar text with a running-session time-to-level estimate based on XP remaining and active XP rate.
- Keep quest totals/projection details in the tooltip and retain the gold overlay. Hide ETA while inactive or before an XP rate is available; shorten text on narrow bars.

## 0.1.0 — 2026-11-20

- Add native XP-bar text, completed-quest projection, partial-data status, and level-boundary overflow.
- Add compact movable session strip, armed/paused states, account-wide saved/temporary journal, filters, and location details.
- Track XP sources, eligible loot and confirmed quest rewards, pending item data, and optional cached Auctionator estimates.
- Freeze closed-session pricing; retain 20 unsaved records with permanent promotion.
- Add Lua 5.1 unit/mocked integration tests, CI, reproducible install ZIP, and a pending live-client checklist.
