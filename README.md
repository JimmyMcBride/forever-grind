# Forever Grind

XP-bar projections, recorded farming routes, mob history, and a compact session tracker for **WoW Forever 1.60.1, interface 16001**. Lua 5.1 addon with Classic and EllesmereUI interfaces. EllesmereUI, auction pricing addons, and TomTom are optional. No dependency on Grinding Made Simple or Questie.

Version **0.5.2 is a preview**. Automated and mocked integration checks pass; actual game behavior still needs the [in-game checklist](docs/IN_GAME_TESTING.md).

[First farm, FAQ and recovery](docs/SUPPORT.md) · [Report a problem](https://github.com/JimmyMcBride/forever-grind/issues/new/choose) · [MIT license](LICENSE) · [Credits](CREDITS.md)

## Install

Exit WoW and [back up both sets of saved data](docs/SUPPORT.md#upgrade-remove-or-roll-back) before upgrading. Extract the versioned ZIP into `World of Warcraft/_forever_/Interface/AddOns/`. The resulting path must be `AddOns/ForeverGrind/ForeverGrind.toc`. Restart WoW to load the addon manifest. Enable **Forever Grind** and your preferred pricing addons in AddOns.

## Automatic interface

Forever Grind uses **EllesmereUI** automatically when its plugin and Unlock Mode APIs are active. If EllesmereUI is disabled, missing or incompatible, Grind uses **Classic**. Older interface preferences are retired. Both layouts keep separate positions and share the same farms.

In EllesmereUI, set **Action Bars → XP Bar → Visibility → Never** to avoid a duplicate XP bar. Use **Unlock Mode** to position the Grind bar. Click the red **-** to hide the farm controls or the green **+** to show them. Tracking continues while hidden, and the setting survives reloads.

In Classic, enable Blizzard's XP bar to see projections. Drag the farm strip by its background or lock it in settings.

Use `/fg settings` for the active settings page and `/fg` or **Log** for the journal. After enabling or disabling EllesmereUI, reload the UI. A running farm pauses on reload. Press **Play** to resume.

## XP bar

Classic adds projections to Blizzard’s existing bar. EllesmereUI mode draws its own bar above the farm controls. Both show current/required XP and percentage. During a running session it also shows **Level in n hours and x minutes**, using XP remaining divided by the session's XP earned per active second. Completed but unturned-in quests are not subtracted from XP remaining. The estimate rounds up to the next minute and appears once the session has both earned XP and active time; paused/stopped/armed sessions show no ETA.

In EllesmereUI mode, time to level appears at the left edge and current XP stays centered. Text shortens to fit. Completed-quest totals, projected percentage, partial-data status, and level-ready overflow appear in the tooltip rather than cluttering the bar text. The gold overlay begins at current progress and clips at the level boundary; it does not estimate a next-level percentage.

Projection updates even while sessions are armed, stopped, or paused. Uncached quest rewards are requested asynchronously and marked partial until available. Classic keeps the native bar’s position, rested region, and animations. EllesmereUI uses one full-height bar. Rose marks the overlap, violet shows rested XP alone, and amber shows ready quest XP alone. Classic draws a full-height gold projection inside the rounded Blizzard XP bar. Both amounts start at current XP, and the tooltip lists each one. Farm tracking and the journal stay available when XP is disabled or capped.

## Sessions

The strip has fixed columns for **XP/hour · estimated net gold/hour · kills/hour · active time**, plus Play/Pause, Stop, Save, Log, and settings controls. Hover shows totals, estimates, pending items, and the best AH candidates. The journal's Current tab shows the full live item ledger.

**Kills/hour** projects your session's recorded kill frequency over an hour: recorded kills × 3600 / active seconds. For example, 30 kills in 10 active minutes gives 180 kills/hour. Travel, downtime, and deaths lower the average; paused and offline time are excluded. Credited zero-XP kills count too, and duplicate reports use the existing kill ledger. Rates refresh while running, hold while paused, and stay fixed in closed reports. Old sessions without kill history show a dash; partial legacy history shows an asterisk and explanation. Kill counts still depend on readable credited-kill evidence; looting alone cannot establish a count.

- First launch is **armed**. Your first confirmed credited kill starts tracking and includes that kill's XP, or starts with zero XP for a confirmed grey-mob kill. If no usable kill event arrives, receiving an item or coin from a confirmed corpse starts tracking at receipt. Empty corpses do not start it.
- Running time includes travel, downtime, and deaths. XP includes combat, quests, and exploration/other gains. Gathering and confirmed quest rewards count while running.
- Pause excludes time and gains. Play resumes a paused session immediately. Logout/reload preserves an unfinished session **paused**; it never silently resumes.
- Stop puts a closed session in **Unsaved**, retaining the latest 20 account-wide across logouts. The 21st evicts the oldest permanently. Play then arms a fresh session.
- Save closes directly into Saved. Keep promotes an Unsaved record without changing its timestamps, coordinates, duration, or estimates. Saved records remain until deleted with confirmation. Cancelling an armed session creates no log.

Use `/fg play`, `/fg pause`, `/fg stop`, `/fg save` and `/fg settings`. For help, `/fg diagnostics` prints a short support summary without character names, locations or farm notes.

The journal filters character, realm, starting/ending level range, and location. Click a column heading to sort. Selecting a session opens a full-width report with its name, character/realm, location, and status. The report keeps XP/hour, recorded net gold/hour, current gold/hour, kills/hour, active time, and total XP visible across tabs.

- **Overview:** aligned XP sources, an additive earnings breakdown, a separate vendor-only comparison, and data-status warnings. The comparison baseline is an alternative to AH estimates, not extra income.
- **Loot:** Active sessions show the AH advantage over vendor value. Closed sessions keep the original recommendation and stack estimate alongside the AH price change per unit before the cut. Green gains and red losses compare usable quotes. A dash means a price is unavailable. Select a row to see both prices, the original recommendation, and its advantage over vendor value. Hover an item for its native tooltip.
- **Session details:** timestamps, levels, recorded kill count, start/stop coordinates, active/paused time, wrapped notes, pricing assumptions, and visited zones sorted by active time.
- **Route:** native map artwork, your traveled path, kill clusters, and a selectable/sortable mob table with counts, kills/hour, and confidently assigned combat XP.

The report keeps name/notes editing, Keep, and confirmed Delete controls available. **Back to sessions** restores the same history tab, filters, sort order, and page. Live updates preserve scrolling and unfinished edits. Opening a different session resets to Overview and the top of the report.

Start and stop/save locations include map ID, zone, subzone, and available coordinates. Missing coordinates say **unavailable**, never `(0, 0)`. Paused duration includes the offline pause; offline time never enters hourly rates.

## Routes and mobs

Open a session's **Route** tab to revisit its movement and kills. The blue line is your sampled travel; gold dots are **your position when a kill was recorded**, not enemy corpse or spawn coordinates. Green S and blue E mark mapped endpoints (S/E when they coincide). Direction arrows show travel order. Stationary farming adds kills without duplicate movement points.

Use **< / >** beside the map name to select a visited map/floor, **Fit** to frame that route, the mouse wheel to zoom, and left-drag to pan. **Route / Kills / Ends** buttons independently show or hide those layers. Nearby kills cluster within 24 screen pixels; hover for counts, mob breakdown, and active-time range. Click a cluster to zoom, or right-click for navigation.

The mob table sorts by name, count, kills/hour, or combat XP; its default is count descending. Click a row to highlight that mob's clusters and dim other kills; **All mobs** clears the filter. XP that could not confidently be assigned stays in **Unassigned combat XP**. Session XP, quest XP, loot estimates, and frozen prices remain independent of map attribution.

**World map** opens Blizzard's normal map with one selected-session overlay and its own Hide control. Standard map interactions and other addons' pins remain in place. Clicking a recorded point opens **Set native waypoint** and, if installed, **Navigate with TomTom**. Navigation is explicit: recording never creates waypoints automatically. Native pins require an eligible map. TomTom waypoints are nonpersistent, and replacement removes only the waypoint this addon created.

Movement is sampled every two seconds after at least five yards of movement when map dimensions are available. Missing distance data uses coordinate changes with an explanatory notice. Pauses, offline travel, map/floor transitions, loading/teleports, missing coordinates, and jumps over 100 yards/second break the line. Routes are sampled approximations, not every step you took. Hover the capture notice below the map for missing-location and coverage details.

Kill evidence combines localized named XP notifications with readable native `PARTY_KILL` GUIDs from you, your current party/raid, and pets. Nearby `UNIT_DIED` events alone do not count a kill, nor does each looted item/corpse. Names come from readable GUID lookup or observed target/nameplate identities. Unknown creatures retain their NPC ID when available. Repeated GUIDs/chat IDs are deduplicated, with two-second, one-to-one matching for name/GUID reports. Ambiguous identities conservatively suppress possible duplicates and show a notice; their counts or per-mob XP can be incomplete. Restricted or unreported kills cannot be guaranteed. No restricted combat-log events are registered.

Routes belong to their sessions: Stop/Save closes them, Keep preserves them, and deletion or 21st-entry eviction removes them. Existing closed sessions say **Route and mob history were not recorded**. A pre-update unfinished session resumes with an explicit partial-history notice. Saved route data grows with the sessions you retain. A combined account-wide kill atlas, heatmaps, comparisons, automatic route following, and per-mob loot-value attribution are outside this version.

## Loot estimates

**Now g/h** ranks saved and unsaved farms using the selected price source. Click the heading to see the highest estimate first. The signed change below compares it with **Net g/h** at session close. The estimate keeps the same active time, loot quantities, coin, vendor values, recorded sales and AH cut. It applies current prices, freshness and demand checks to remaining loot. For older receipts missing binding information, only items that never bind can regain AH eligibility. Original reports stay unchanged.

An asterisk marks incomplete pricing or binding information. Those items use vendor value when known, so a decline can reflect missing data. A dash means AH estimates are disabled or no provider is available. The list refreshes on Market Watch updates and rechecks cached prices every minute while open.

**Net gold/hour** is the default on the strip, journal and report. All hourly rates use active time. The ledger keeps original receipts for drops, gathering, containers, confirmed quest rewards and coin. Select a loot row to see the original quantity and outcomes. The displayed recommendation prices only remaining units.

| Total | Meaning |
| --- | --- |
| Estimated net | Loot and quest coin + confirmed vendor sales of session items + remaining vendor and after-cut AH estimates |
| Gross value | Net + session items discarded or consumed at their estimated removal value |
| Estimated profit | Net less tracked repairs, consumables and discards from outside session loot |
| Vendor baseline | Coin + confirmed session sales + vendor value of remaining items |

Tracking starts or resumes with a bag snapshot. During active play, a deletion requires a matching prompt, accepted delete action and bag loss. A matching buyback-list addition supplies actual vendor proceeds. A matching buyback with the corresponding payment restores the estimate. A consumable spell plus a matching unit loss records use. Repair costs require a corresponding wallet and repair-quote decrease. Grind does not infer new income from wallet changes.

Identical stacks are pooled. Removals use session units first, then other inventory. A consumed session item leaves net once. Only outside supplies reduce profit again. Live prices update retained items. Closing freezes the session. Older records have no retrospective loss data.

For bag highlights and swap matching, install [Forever Market Watch](https://github.com/JimmyMcBride/forever-market-watch) 0.6.9 or later. Configure **Loot Advisor** in `/fmw settings`. Keep both addons enabled on first login to import existing preferences. Grind tracks inventory changes independently and shows the value gained from matched swaps separately. A swap requires a discarded candidate freeing a slot and a matching next receipt from the same loot window within ten seconds. That comparison never adds another payment.

Bag moves do not affect earnings. Unclassified losses keep their prior value with a warning, so banking, trades, crafting, missing events and very fast transactions can leave estimates incomplete. Purchases, deposits, mail, AH settlements, failed listings and activity while paused are outside tracking.

### Auction prices

Open `/fg settings` and enable **Use AH estimates**. Click **Price source** in Classic to cycle through loaded sources, or use the dropdown under **Loot estimates** in EllesmereUI. **Auto** uses the only available source or picks the first available source in this order.

1. **Forever Market Watch** uses live prices from verified markets. In-game searches and scans update running and paused farms immediately. Reload after a desktop sync. Older versions can supply a compatible US Normal Alliance snapshot.
2. **Auctionator** uses your scan and reports age in whole days.
3. **TradeSkillMaster** uses DBMinBuyout, then DBMarket.
4. **Auctioneer** uses its market value.
5. **AHDB** uses the last price for the selected auction house.
6. **Naowh Forever** uses its auction price.
7. **Forever Ledger** uses its saved price.

Settings show the requested and active sources, price age information and fallback reasons. Inspect a loot row for its own quote and recommendation. Manual choices are account-wide. If your selection becomes unavailable, Auto takes over until it returns. Changes reprice unfinished sessions immediately. Closed sessions keep their original source and quotes. A missing item price falls back to vendor value without mixing sources.

The estimated cut defaults to **5%** and the maximum quote age to **2 hours**. Both are adjustable. Auctionator reports same-day scans as zero days old. TradeSkillMaster and Auctioneer provide undated estimates, so the age limit cannot filter them. Other sources need a valid age.

Unbound, auctionable items are recommended for AH only when proceeds after cut exceed vendor value. Missing, stale, or unusable quotes fall back to vendor with a reason. Unknown receipt binding stays conservative; mixed bound/unbound copies in your bags may need vendor fallback. Item details sort by estimated advantage and show quantity, quote age, and recommendation reason. Without a compatible pricing addon, values use coin plus vendor estimates.

The **coin plus vendor baseline** values remaining items at vendor prices. The projection counts each retained item once. An AH recommendation assumes the full quantity sells. Expenses and failed listings can reduce your return.

When recent Market Watch sales estimates are available, zero estimated sales in 24 hours or more than four days of listed supply or eligible loot counts as **low demand**. Those units count at vendor value. Missing or stale demand data leaves eligible AH estimates in place with an uncertainty notice.

Unknown item metadata is explicitly pending, not confirmed zero value. An item with known vendor value zero is distinct from an unpriced item. Unfinished sessions use refreshed prices after login or `/reload`, and quote ages advance with time in game. Closing freezes quotes, missing quotes, and pricing settings. Late item metadata may finish pending values using the original frozen quotes.

AH figures are **estimates**. Actual returns depend on sales and costs. Quest capture uses a successful turn-in plus its observed reward offer/choice and ignores generic pushed-item messages to prevent duplicates. Turn-ins that bypass Blizzard's offer can leave reward items incomplete; the session shows a warning. Verify your quest automation using the checklist.

## Development

Install Lua 5.1, `luac5.1`, and Python 3, then run:

```sh
python3 tools/check.py
python3 tools/package.py --smoke
```

The package is `dist/ForeverGrind-0.5.2.zip`, containing one `ForeverGrind/` directory. The adjacent `.zip.sha256` records its checksum. CI runs checks on pushes and pull requests. See the [release checklist](https://github.com/JimmyMcBride/forever-grind/blob/main/docs/RELEASE.md) for draft staging. Tests exercise pure calculations and a mocked client; they do not prove live-client API timing, taint safety, locale behavior, or visual appearance. `python3 tools/assets.py` regenerates the original map-dot texture; checks verify its exact reproduction.

Modules: `Session.lua` state machine; `Parsing.lua` localized notifications/XP deltas; `Collector.lua` single acquisition pipeline; `Pricing.lua` AH source selection and quotes; `Valuation.lua` estimates; `Util.lua` storage/helpers; `Route.lua` movement and pure map calculations; `Kills.lua` identity/correlation and per-mob XP; `Map.lua` artwork, pooled rendering and optional navigation; `XPBar.lua` XP presentation; `Ellesmere.lua` plugin settings, styling, and Unlock Mode; `UI.lua` strip/settings/journal list; `Report.lua` structured session reports; `Core.lua` client event/API bridge. Visible timers/maps refresh at most twice per second, with immediate responses to user controls. Inventory checks are acquisition/bag-event driven, not continuous scans.

Saved data: `ForeverGrindDB` contains versioned settings and shared history; `ForeverGrindCharacterDB` contains this character's unfinished session and armed/stopped state. Both migrate from schema 1 to **2**, retaining settings, history, prices, and unfinished sessions. GUID/chat deduplication persists for unfinished sessions; reload still pauses recording. Back up SavedVariables before testing previews. Future schema versions are rejected rather than silently downgraded; older addon versions cannot open schema 2.

Primary integration references: [EllesmereUI Plugin API](https://github.com/EllesmereGaming/EllesmereUI/blob/626f146ddad0f2453d8b655bbef2011e95588cdc/PLUGINS_API.md), [Forever Blizzard UI source](https://github.com/Gethe/wow-ui-source/tree/forever), [Forever Market Watch](https://github.com/JimmyMcBride/forever-market-watch).
