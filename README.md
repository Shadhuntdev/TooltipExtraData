TooltipExtraData is a simple addon that adds extra data to tooltip.
Available from [Curseforge](https://www.curseforge.com/wow/addons/tooltipextradata)

## Features

*   shows current/max on right side of title, plus the total you own in bags: `9/20 (29)`
*   shows ItemID on item tooltips
*   shows SpellID on spell tooltips
*   shows IconID (texture FileID) below ItemID/SpellID
*   shows Player Ilvl
*   shows icons of the professions that use the item as a reagent in some recipe
*   shows your own short notes at the end of item tooltips
*   shows a changelog window after each update (can be hidden until the next update)

Supports Retail (Midnight) and WoW Forever

## Profession icons

Item tooltips show the icons of the professions that use the item as a reagent. Options (Settings → AddOns → TooltipExtraData):

*   **Position:** end of the tooltip (default) or below the item name
*   **Icon size:** small, medium (default) or large
*   **Professions:** all (default), learned only, or a manual selection

## Item notes

Press **Ctrl + Alt + Right click** on any item that shows a tooltip to add, edit or remove a short note (up to 120 characters). The note is shown at the end of the item tooltip for every copy of that item. The shortcut (modifiers and mouse button) and the note color can be changed in the options panel or with `/ted notekey` and `/ted color note`.

## Commands

*   `/ted on | off` enables or disables the addon
*   `/ted changelog` shows the changelog window
*   `/ted stack | itemid | spellid | iconid | proficons | notes` toggles each feature
*   `/ted playerinfo | playerself` toggles the spec, item level and repair of other players or your own; add `spec`, `ilvl` or `repair` to toggle only one (WoW Forever does not provide the repair of other players)
*   `/ted notekey ctrl-alt-right` sets the item note shortcut (any of `ctrl`, `alt`, `shift` plus `left`, `right` or `middle`)
*   `/ted proficons bottom | title` sets the profession icon position
*   `/ted proficons small | medium | large` sets the profession icon size
*   `/ted proficons all | learned | manual` sets the profession filter
*   `/ted color stack | itemid | spellid | iconid | repair | note <RRGGBB>` sets the color of a value (also available as color swatches in the options panel); `/ted color reset` restores the defaults

## Support

TooltipExtraData is free. If you find it useful, you can support it on [Ko-fi](https://ko-fi.com/shadhunt).

## Releasing

Releases are packaged and uploaded to CurseForge by the [BigWigs packager](https://github.com/BigWigsMods/packager) GitHub Action (`.github/workflows/release.yml`).

1.  Run `scripts/release.ps1 -Version X.Y.Z` to move `[Unreleased]` in `CHANGELOG.md` to the new version, update `## Version` in the TOC and regenerate `Data/Changelog.lua` (the in-game changelog window, built by `scripts/build-changelog.ps1`). End a `CHANGELOG.md` bullet with `<!-- dev -->` when it only concerns the project (scripts, build, repository): it stays in `CHANGELOG.md` but is left out of the in-game window.
2.  Commit and push to `main`.
3.  Push a tag: `git tag vX.Y.Z` and `git push origin vX.Y.Z`.

The workflow stops before publishing if the tag does not match `## Version` in the TOC or if a test fails (`python scripts/run-tests.py`, needs `pip install lupa`). It reads the CurseForge project ID and game versions from the TOC (`## X-Curse-Project-ID`, `## Interface`), uses `CHANGELOG.md` as the release notes and excludes the files listed in `.pkgmeta`. Tags containing `alpha` or `beta` are uploaded with that release type.

### Profession data

`Data/ProfessionData_Retail.lua` and `Data/ProfessionData_Forever.lua` are generated from the game data tables published by [wago.tools](https://wago.tools). Regenerate them after each game patch that adds or changes recipes:

```
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build-profession-data.ps1
```

By default it uses the latest Retail (`wow`) and Forever (`wowf`) builds; pass `-RetailBuild` / `-ForeverBuild` to pin a build.

Required repository secret: `CF_API_KEY` (CurseForge API token). Optional: `WOWI_API_TOKEN` for WoWInterface.