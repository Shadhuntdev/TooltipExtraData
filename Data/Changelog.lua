-- Generado por scripts/build-changelog.ps1 desde CHANGELOG.md. No editar a mano.
local _, TED = ...

TED.Changelog = {
  {
    version = "1.9.1",
    date = "2026-12-18",
    sections = {
      {
        title = [=[Fixed]=],
        items = {
          [=[Version 1.9.0 was published by mistake with the files of 1.8.0 (no changelog window). This version contains the 1.9.0 changes below.]=],
        },
      },
      {
        title = [=[Added]=],
        items = {
          [=[Changelog window: after each addon update, a window shows what changed in the latest versions. Check |cffffffffDon't show again until the next update|r at the bottom to stop it from opening on every login until the next version.]=],
          [=[|cffffd100/ted changelog|r and a |cffffffffShow Changelog|r button in the options panel open the window at any time.]=],
          [=[|cffffd100scripts/build-changelog.ps1|r generates the window content (|cffffd100Data/Changelog.lua|r) from |cffffd100CHANGELOG.md|r; |cffffd100scripts/release.ps1|r runs it on each release.]=],
        },
      },
    },
  },
  {
    version = "1.8.0",
    date = "2026-12-17",
    sections = {
      {
        title = [=[Added]=],
        items = {
          [=[Item notes: short personal notes (up to 120 characters) shown at the end of the item tooltip. Press |cffffffffCtrl + Alt + Right click|r on any item that shows a tooltip (bags, bank, action bars, loot, vendors, chat links...) to add, edit or remove its note. Notes are saved per ItemID in |cffffd100TooltipExtraDataDB|r.]=],
          [=["Item Notes" section in the options panel: toggle notes, note color swatch, and the shortcut (Ctrl / Alt / Shift modifiers and left, right or middle mouse button; at least one modifier is required).]=],
          [=[|cffffd100/ted notes|r toggles the notes, |cffffd100/ted notekey ctrl-alt-right|r sets the shortcut and |cffffd100/ted color note <RRGGBB>|r sets the note color.]=],
        },
      },
    },
  },
  {
    version = "1.7.2",
    date = "2026-12-15",
    sections = {
      {
        title = [=[Fixed]=],
        items = {
          [=[Player info (spec, ilvl, repair) sometimes never showed when hovering a player, especially on party/raid frames. If an inspect request got no answer (player out of range, or another addon replaced the request), the inspect queue stayed blocked until |cffffd100/reload|r. Requests now time out after 4 seconds.]=],
          [=[Inspect results from Blizzard or other addons (e.g. damage meters that inspect the group) are no longer taken as ours, which could clear our pending request or store data under the wrong player.]=],
          [=[If the mouse moved to another player before the inspect answered, that player's tooltip could get the previous player's data. Data is now read and cached by the GUID that was actually inspected.]=],
          [=[Repair percentage on inspected players sometimes did not show: the item tooltips were often not loaded yet when the inspect answered, and the result without repair stayed cached for 10 minutes. The addon now retries reading durability for up to 2 seconds, and a cached result without repair expires after 30 seconds.]=],
          [=[Repair percentage could be wrong in Retail: lines like "Upgrade Level: Hero 6/6" were read as durability. Durability is now matched with the game's localized durability text.]=],
          [=[Your own repair percentage is now read directly from your equipment (instant, no tooltip parsing).]=],
        },
      },
    },
  },
  {
    version = "1.7.1",
    date = "2026-12-04",
    sections = {
      {
        title = [=[Changed]=],
        items = {
          [=[Update interface id. Now 120107 (Retail 12.1.7) and 120200 (PTR 12.2.0), plus 16001 (Forever).]=],
        },
      },
    },
  },
  {
    version = "1.7.0",
    date = "2026-11-30",
    sections = {
      {
        title = [=[Added]=],
        items = {
          [=[Color swatches in the options panel to color the stack numbers, the ItemID, SpellID and IconID values, and the repair percentage on player tooltips, for easier reading. Left click opens the color picker, right click resets the default color (gray for stack and repair, white for the IDs).]=],
          [=[|cffffd100/ted color stack||itemid||spellid||iconid||repair <RRGGBB>|r sets a color and |cffffd100/ted color reset|r restores the defaults.]=],
        },
      },
    },
  },
  {
    version = "1.6.0",
    date = "2026-11-21",
    sections = {
      {
        title = [=[Added]=],
        items = {
          [=[Profession icons on item tooltips: shows the icons of the professions that use the item as a reagent in some recipe (Retail and Forever).]=],
          [=[Options for profession icons: position (end of tooltip or below the item name), icon size (small, medium, large) and profession filter (all, learned only or manual selection).]=],
          [=[|cffffd100/ted proficons|r to toggle the icons, plus |cffffd100/ted proficons bottom||title|r, |cffffd100small||medium||large|r and |cffffd100all||learned||manual|r.]=],
          [=[|cffffd100scripts/build-profession-data.ps1|r generates the reagent data from the game data tables (wago.tools).]=],
        },
      },
      {
        title = [=[Changed]=],
        items = {
          [=[The options panel now scrolls, with the profession icon options below the existing ones. The profession checkboxes always show which professions the current filter displays, and can only be changed with "Manual selection".]=],
        },
      },
      {
        title = [=[Fixed]=],
        items = {
          [=[The options panel hint no longer overlaps the "Show Own Spec + ItemLvl + Repair" checkbox.]=],
        },
      },
    },
  },
  {
    version = "1.5.0",
    date = "2026-11-06",
    sections = {
      {
        title = [=[Added]=],
        items = {
          [=[Support for World of Warcraft: Forever (1.60.1). Added interface 16001 to the TOC.]=],
        },
      },
      {
        title = [=[Fixed]=],
        items = {
          [=[Player spec in inspect tooltips now falls back to |cffffd100C_SpecializationInfo|r when the global specialization functions are unavailable (Forever).]=],
          [=[The player's own spec lookup now ignores secret values and uses |cffffd100C_SpecializationInfo|r when the global functions are unavailable.]=],
        },
      },
    },
  },
  {
    version = "1.4.7",
    date = "2026-10-24",
    sections = {
      {
        title = [=[Added]=],
        items = {
          [=[Item macros on the action bar now show current/max stack, ItemID and IconID, the same as items placed directly on the bar.]=],
        },
      },
      {
        title = [=[Changed]=],
        items = {
          [=[Update interface id. Now 120105, 120107.]=],
        },
      },
      {
        title = [=[Fixed]=],
        items = {
          [=[Fixed "attempt to compare local 'specID' (a secret number value)" when inspecting players in restricted contexts.]=],
          [=[Secret spec, item level and repair values returned by inspect APIs are now ignored instead of compared, preventing taint errors in player info tooltips.]=],
        },
      },
    },
  },
}
