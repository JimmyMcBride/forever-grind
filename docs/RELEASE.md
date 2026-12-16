# Forever Grind beta release checklist

**Owner** — JimmyMcBride approves the tag, signs off gameplay and upgrade evidence, publishes approved listings, monitors support and owns rollback. Assign a named tester for each environment before release. Record dates, client builds, ZIP digest and results below.

## Automatic main previews

Every successful push or merge to main publishes a GitHub prerelease. Pull requests only run checks. Choose WoW Forever in WowUp and use **Get Addons → Install from URL** with https://github.com/JimmyMcBride/forever-grind. Auto Update is optional. Review the GitHub channel settings when stable releases become available.

The source TOC sets the minimum version. CI queues releases, selects the next unused numeric patch when needed, and stamps an isolated archive before testing. The ZIP, runtime version, checksum, release.json and release title belong to that build. A rerun of a tagged commit produces no new publication. Use the installable ZIP, since GitHub source archives retain the baseline version. Keep the same folder name. Never replace assets under an existing version.

After a main release, independent GitHub Actions jobs download and verify that release ZIP before uploading it as a Forever 1.60.1 beta to CurseForge project `1879975` and Wago project `L6JbEy6v`. CurseForge publishes after moderation. Configure repository secrets `CF_API_TOKEN` and `WAGO_API_TOKEN` for the respective author accounts. Keep these credentials out of source and logs.

If a catalog job fails, check the host for the exact version first. Retry only the failed job if the file is absent. Wago allows duplicate labels. Never rerun a successful upload to recover another host. A green upload confirms submission only. Verify the public listing and download separately.

The manual review instructions below apply to separately submitted releases and listings. Reserve a new version for manual drafts.

## Scope and blockers

The 0.4.4 preview targets WoW Forever interface 16001. Standalone Classic is the baseline. Verify automatic EllesmereUI, optional pricing and navigation separately. Auction figures are projections. Restricted events and unavailable positions can limit attribution. Temporary history retains 20 runs.

Block release for lost or changed farm data, duplicate loot, unapproved changes to other addons, blocked actions, Lua errors in core flows, private data exposure, incompatible packaging or a failed upgrade or rollback. Keep publication on hold until the license, assets, [listing copy](LISTINGS.md), [in-game checks](IN_GAME_TESTING.md) and a new player’s [setup walkthrough](SUPPORT.md) are reviewed. Report reproducible issues through the public issue forms.

## Build and stage

1. Review `git status --short --untracked-files=all`. Include all runtime files, media, notices, tests, workflow and guides. Exclude account files, local game data, screenshots awaiting review, secrets and generated output. Align the TOC, Util version, changelog heading and README.
2. In a clean checkout of the candidate commit, run `python3 tools/check.py` then `python3 tools/package.py --tag v0.4.4 --smoke`. The latter rebuilds and compares the fixed-entry archive, emits its SHA-256 sidecar and runs the Lua suite using extracted code. Use the exact tag for the selected version.
3. After approval, dispatch **Check and stage Forever Grind** from main with the matching tag, or push the reviewed tag on a commit already on main. Dispatch creates a new tag. The workflow rejects mismatches and never moves a tag. Both paths upload a ZIP and checksum to a draft prerelease. If staging fails after tagging, investigate the failure and rerun the original tag build or recover the draft from the verified artifacts. Never overwrite published assets.
4. Download the draft ZIP, checksum and release.json into a separate folder. From the matching checkout run `python3 tools/package.py --tag v0.4.4 --verify /path/to/ForeverGrind-0.4.4.zip --smoke`. Check an independent clean installation with only that ZIP. Have a new player follow setup without developer help. Verify upgrade and rollback in a second profile using backups.
5. Review the release notes, blockers and evidence. Publish only after owner approval. Re-download each published artifact and verify the checksum, expected folder and standalone launch before announcements. Distinguish GitHub auto-generated source archives from the installable ZIP.

## Rollback

Pause distribution and announcements. Mark the bad version clearly, direct players to the last verified compatible download, and post the [matched backup recovery steps](SUPPORT.md#upgrade-remove-or-roll-back). Preserve reports and the failing version for diagnosis. If no tested fallback exists, advise disabling the addon and preserving backups. Reproduce with a disposable profile, add a regression check and issue a new patch tag after repeating the gates.

## Sign-off record

| Check | Tester / date / build / digest / outcome |
| --- | --- |
| Clean checkout and draft download | Pending |
| Standalone install and new-player walkthrough | Pending |
| Client integrations and gameplay | Pending |
| Upgrade and matched backup recovery | Pending |
| Listing assets and release-owner approval | Pending |
| Published download verification | Pending |

## WowUp GitHub updates

Build each version in its own directory. Upload `dist/release.json` alongside the versioned ZIP and checksum. The packaging tool reads the ZIP’s TOC to describe its exact filename, version, Forever flavor and interface 16001. The draft job checks this metadata and rejects a tag at or below any published vX.Y.Z release, including prereleases. Drafts are excluded. Never reassign a tag. The beta is a prerelease with Latest disabled.

Before publication, compare the three downloaded assets byte for byte with the reviewed build. After publication, verify the public release in WowUp using the Forever client and the beta channel. Test a fresh install and an update from the prior compatible build. Confirm the selected asset, installed TOC and backup recovery before recommending this channel.
