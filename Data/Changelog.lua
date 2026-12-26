-- Generado por scripts/build-changelog.ps1 desde CHANGELOG.md. No editar a mano.
local _, TED = ...

TED.Changelog = {
  {
    version = "1.10.0",
    date = "2026-12-26",
    sections = {
      {
        title = [=[Changed]=],
        items = {
          [=[Spec, item level and repair now have separate checkboxes, for other players and for yourself. Your previous settings are kept.]=],
          [=[|cffffd100/ted playerinfo|r and |cffffd100/ted playerself|r accept |cffffd100spec|r, |cffffd100ilvl|r or |cffffd100repair|r to toggle only that value. Without it, they toggle the three.]=],
        },
      },
      {
        title = [=[Fixed]=],
        items = {
          [=[The stack count on bag items shows that stack, instead of the total you own or 0. If you have more units outside that stack, the total follows in parentheses: |cffffd1009/20 (29)|r.]=],
          [=[Vendor items show how many units the vendor sells per purchase.]=],
          [=[Your own spec, item level and repair are shown even if those of other players are turned off.]=],
          [=[In the options panel, clicking a checkbox in a row no longer risks changing the one next to it.]=],
          [=[Turning off "Show Stack" no longer hides the ItemID, IconID, profession icons and notes in the Auction House.]=],
          [=[The owned count in the Auction House and Auctionator works again in current clients.]=],
        },
      },
    },
  },
  {
    version = "1.9.2",
    date = "2026-12-18",
    sections = {
      {
        title = [=[Fixed]=],
        items = {
          [=[The changelog window no longer lists changes to the project's maintenance scripts, only changes to the addon.]=],
        },
      },
    },
  },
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
}
