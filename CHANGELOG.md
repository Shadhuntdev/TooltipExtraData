# Changelog

All notable changes to this project will be documented in this file.

The format is based on Keep a Changelog,
and this project follows Semantic Versioning.

## [Unreleased]

## [1.10.1] - 2026-12-26

### Changed
- Profession icons use the data of the current game versions (Retail 12.1.7 and Forever 1.60.1).
- `scripts/build-profession-data.ps1` leaves out First Aid in Retail, where it can no longer be learned. <!-- dev -->

### Removed
- WoW Forever: the repair of other players and its checkbox, because the game does not include durability in the items of other players. Your own repair is still shown.
- About 270 lines that searched the Auction House and Auctionator windows for a count that was never used. The tooltips do not change. <!-- dev -->

### Added
- The release workflow stops before publishing if the tag does not match the TOC version, if a Lua file has a syntax error or if a test fails. <!-- dev -->

### Fixed
- Hovering over a player no longer replaces the data of the player shown in the Inspect window or in their talents.
- Tooltips other than the main one no longer lose the extra lines the second time they show the same item or spell.
- Item and spell values that Retail marks as secret are ignored, to avoid Lua errors.
- The changelog window no longer opens for a version without changes to the addon.
- `CHANGELOG.md` listed 1.7.0 twice. The entries of the second one are now in 1.3.2 and 1.4.3, when they were written. <!-- dev -->
- `LICENSE`, `AGENTS.md`, `build.bat`, `buildRelease.ps1`, `.gitignore` and `.github/FUNDING.yml` (Sponsor button) are now in the repository. They were hidden by `.gitignore`. <!-- dev -->

## [1.10.0] - 2026-12-26

### Changed
- Spec, item level and repair now have separate checkboxes, for other players and for yourself. Your previous settings are kept.
- `/ted playerinfo` and `/ted playerself` accept `spec`, `ilvl` or `repair` to toggle only that value. Without it, they toggle the three.

### Fixed
- The stack count on bag items shows that stack, instead of the total you own or 0. If you have more units outside that stack, the total follows in parentheses: `9/20 (29)`.
- Vendor items show how many units the vendor sells per purchase.
- Your own spec, item level and repair are shown even if those of other players are turned off.
- In the options panel, clicking a checkbox in a row no longer risks changing the one next to it.
- Turning off "Show Stack" no longer hides the ItemID, IconID, profession icons and notes in the Auction House.
- The owned count in the Auction House and Auctionator works again in current clients.
- `scripts/release.ps1` no longer damages accented letters in `CHANGELOG.md`. <!-- dev -->

### Added
- Ko-fi link for donations (`https://ko-fi.com/shadhunt`) in the README and `.github/FUNDING.yml` (Sponsor button on GitHub). <!-- dev -->
- `tests/addon_test.lua` checks the tooltips, options and commands on a mocked WoW API; run it with `scripts/run-tests.py`. <!-- dev -->
- `TODO.md` points to the GitHub issues and board. <!-- dev -->

## [1.9.2] - 2026-12-18

### Fixed
- The changelog window no longer lists changes to the project's maintenance scripts, only changes to the addon.

## [1.9.1] - 2026-12-18

### Fixed
- Version 1.9.0 was published by mistake with the files of 1.8.0 (no changelog window). This version contains the 1.9.0 changes below.

### Added
- Changelog window: after each addon update, a window shows what changed in the latest versions. Check **Don't show again until the next update** at the bottom to stop it from opening on every login until the next version.
- `/ted changelog` and a **Show Changelog** button in the options panel open the window at any time.
- `scripts/build-changelog.ps1` generates the window content (`Data/Changelog.lua`) from `CHANGELOG.md`; `scripts/release.ps1` runs it on each release. <!-- dev -->

## [1.8.0] - 2026-12-17

### Added
- Item notes: short personal notes (up to 120 characters) shown at the end of the item tooltip. Press **Ctrl + Alt + Right click** on any item that shows a tooltip (bags, bank, action bars, loot, vendors, chat links...) to add, edit or remove its note. Notes are saved per ItemID in `TooltipExtraDataDB`.
- "Item Notes" section in the options panel: toggle notes, note color swatch, and the shortcut (Ctrl / Alt / Shift modifiers and left, right or middle mouse button; at least one modifier is required).
- `/ted notes` toggles the notes, `/ted notekey ctrl-alt-right` sets the shortcut and `/ted color note <RRGGBB>` sets the note color.

## [1.7.2] - 2026-12-15

### Fixed
- Player info (spec, ilvl, repair) sometimes never showed when hovering a player, especially on party/raid frames. If an inspect request got no answer (player out of range, or another addon replaced the request), the inspect queue stayed blocked until `/reload`. Requests now time out after 4 seconds.
- Inspect results from Blizzard or other addons (e.g. damage meters that inspect the group) are no longer taken as ours, which could clear our pending request or store data under the wrong player.
- If the mouse moved to another player before the inspect answered, that player's tooltip could get the previous player's data. Data is now read and cached by the GUID that was actually inspected.
- Repair percentage on inspected players sometimes did not show: the item tooltips were often not loaded yet when the inspect answered, and the result without repair stayed cached for 10 minutes. The addon now retries reading durability for up to 2 seconds, and a cached result without repair expires after 30 seconds.
- Repair percentage could be wrong in Retail: lines like "Upgrade Level: Hero 6/6" were read as durability. Durability is now matched with the game's localized durability text.
- Your own repair percentage is now read directly from your equipment (instant, no tooltip parsing).

## [1.7.1] - 2026-12-04

### Changed
- Update interface id. Now 120107 (Retail 12.1.7) and 120200 (PTR 12.2.0), plus 16001 (Forever).

## [1.7.0] - 2026-11-30

### Added
- Color swatches in the options panel to color the stack numbers, the ItemID, SpellID and IconID values, and the repair percentage on player tooltips, for easier reading. Left click opens the color picker, right click resets the default color (gray for stack and repair, white for the IDs).
- `/ted color stack|itemid|spellid|iconid|repair <RRGGBB>` sets a color and `/ted color reset` restores the defaults.

## [1.6.0] - 2026-11-21

### Added
- Profession icons on item tooltips: shows the icons of the professions that use the item as a reagent in some recipe (Retail and Forever).
- Options for profession icons: position (end of tooltip or below the item name), icon size (small, medium, large) and profession filter (all, learned only or manual selection).
- `/ted proficons` to toggle the icons, plus `/ted proficons bottom|title`, `small|medium|large` and `all|learned|manual`.
- `scripts/build-profession-data.ps1` generates the reagent data from the game data tables (wago.tools). <!-- dev -->

### Changed
- The options panel now scrolls, with the profession icon options below the existing ones. The profession checkboxes always show which professions the current filter displays, and can only be changed with "Manual selection".

### Fixed
- The options panel hint no longer overlaps the "Show Own Spec + ItemLvl + Repair" checkbox.

## [1.5.0] - 2026-11-06

### Added
- Support for World of Warcraft: Forever (1.60.1). Added interface 16001 to the TOC.

### Fixed
- Player spec in inspect tooltips now falls back to `C_SpecializationInfo` when the global specialization functions are unavailable (Forever).
- The player's own spec lookup now ignores secret values and uses `C_SpecializationInfo` when the global functions are unavailable.

## [1.4.7] - 2026-10-24

### Added
- Item macros on the action bar now show current/max stack, ItemID and IconID, the same as items placed directly on the bar.

### Changed
- Update interface id. Now 120105, 120107.

### Fixed
- Fixed "attempt to compare local 'specID' (a secret number value)" when inspecting players in restricted contexts.
- Secret spec, item level and repair values returned by inspect APIs are now ignored instead of compared, preventing taint errors in player info tooltips.

## [1.4.6] - 2026-08-11

### Changed
- Update interface id. added 120100


## [1.4.5] - 2026-06-16

### Changed
- Update interface id. added 120007

## [1.4.4] - 2026-05-28

### Added
- Added option to show your own specialization, average item level, and equipment repair percentage on your own player tooltip (`playerself`). This option is enabled by default.
- Added a checkbox in the addon options: "Show Own Spec + ItemLvl + Repair" and a slash toggle `/ted playerself`.

### Changed
- Reused the existing `playerinfo` rendering code for the player's own tooltip when `playerself` is enabled.
- Added local fallbacks to obtain the player's specialization and item level (`GetInspectSpecialization`/`C_SpecializationInfo.GetInspectSpecialization` and `GetAverageItemLevel`) when direct APIs return nil.
- Adjusted inspect/resolve logic to safely allow the `player` unit when `playerself` is enabled while preserving existing taint-safe behavior for mouseover inspections.

## [1.4.3] - 2026-05-23

### Added
- Added player equipment repair percentage to player info tooltips.

### Changed
- Added more spacing between the options panel title/subtitle area and the first checkbox.
- Updated the player info option text to include repair percentage.

### Fixed
- Hardened inspect cache and throttle table access against Retail secret/tainted keys.

## [1.4.2] - 2026-04-30

### Fixed
- Fixed a Retail tooltip taint error caused by using secret/tainted player GUID strings as inspect cache keys.
- Fixed 'attempted to index a table that cannot be indexed with secret keys' during GameTooltip mouseover player info updates.
- Reworked inspect cache/throttle keys to use an internal safe mouseover key instead of 'UnitGUID()', 'UnitName()', or 'UnitFullName()'.
- Added safe table access helpers for inspect cache and inspect request throttling.
- Cleared mouseover inspect state when tooltip unit or mouseover target changes to prevent stale inspect data.

## [1.4.1] - 2026-04-30

### Fixed
- Fixed a critical taint error caused by comparing tooltip text (GetText()) against addon-generated strings in TooltipHasLine.
- Fixed a taint-related error triggered by comparing secret/tainted unit name strings returned by UnitFullName.
- Fixed repeated errors: attempt to compare local 'existing' (a secret string value) in player tooltip handling.
- Fixed repeated errors: attempt to compare local 'name' (a secret string value) in inspect key generation.

### Changed
- Reworked player tooltip deduplication logic to rely exclusively on internal tooltip state instead of scanning and comparing tooltip text.
- Replaced inspect cache key generation from UnitFullName to UnitGUID for safer and taint-free identification.
- Simplified inspect queue validation by removing unnecessary unit string comparisons.

### Improved
- Increased overall stability of the playerinfo module when interacting with secure/tainted tooltip data.
- Reduced risk of UI taint propagation when hovering player tooltips repeatedly.
- Improved compatibility with Blizzard's protected tooltip system in Retail.

## [1.4.0] - 2026-04-24

### Fixed
- Fixed a critical Lua error:
- attempted to index a table that cannot be indexed with secret keys.
- Replaced unsafe GUID-based table indexing with a safe Name-Realm key.
- Fixed player item level (ilvl) disappearing from tooltips after inspect updates.
- Fixed flickering of player ilvl/spec caused by tooltip re-rendering and stale state tracking.

### Changed
- Reworked inspect cache system to use a safe and stable key instead of GUID values.
- Improved tooltip rendering logic to verify actual line presence instead of relying only on internal state flags.
- Adjusted inspect request flow to allow re-fetching data when cache is missing without causing spam.

### Performance
- Prevented inspect requests while in combat.
- Added per-unit inspect throttling to avoid repeated inspect calls.
- Reduced reliance on OnUpdate for inspect triggering.
- Increased inspect ticker interval to lower CPU usage.
- Optimized inspect queue processing to minimize unnecessary API calls.

### Stability
- Improved compatibility with Retail security restrictions related to "secret" values.
- Hardened tooltip update behavior during rapid mouseover changes.
- Improved consistency of player info display across delayed inspect callbacks and tooltip refreshes.

## [1.3.2] - 2026-03-10

### Added
- Option to show/hide IconID in the tooltip.

### Fixed
- Fixed stack display for usable items on action bars.
- Fixed a taint-related error caused by comparing secret GUID string values during the inspect/player tooltip flow.
- Fixed repeated secure execution errors caused by passing tooltip-derived secret unit values into `UnitExists()` and related unit APIs.
- Reworked player inspect resolution to use a safe `mouseover` unit token path for GameTooltip instead of unsafe tooltip unit values.

### Changed
- Simplified inspect queue and inspect-ready handling to avoid unsafe GUID comparisons.
- Hardened player tooltip update logic to rely on cached inspect data without reusing secret tooltip unit references.
- Improved player info tooltip stability in `OnUpdate`, delayed inspect callbacks, and `INSPECT_READY` handling.
- Adjusted the visual alignment of IconID below ItemID/SpellID.

## [1.3.1] - 2026-03-10

### Fixed
- Fixed a taint-related error caused by comparing secret/tainted tooltip string values directly.
- Fixed stack tooltip errors triggered from action bar item tooltips (`SetAction` path).
- Improved duplicate-line detection to avoid unsafe string comparisons in tooltip state tracking.

### Changed
- Added defensive error handling around tooltip text writes and selected API calls.
- Improved stack count normalization for action bar items by safely falling back to owned item count when needed.
- Hardened inspect cleanup flow and tooltip rendering paths to reduce edge-case UI errors.

## [1.3.0] - 2026-03-10

### Added
- Player item level.

## [1.2.0] - 2026-03-07

### Added
- Support for showing stack count in the item tooltip while viewing items in the Auction House.
- Added Auctionator support.

### Fixed
- Prevented a taint error when reading tooltip data in certain secure contexts.

## [1.1.1] - 2026-03-06

### Added
- Initial support for IconID.
- Individual checkboxes in the addon options.

### Changed
- Improved ID presentation inside the tooltip.
