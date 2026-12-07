# AP-AK-i

Artifact Power, Artifact Knowledge and specialisation switching in one compact bar, for **World of Warcraft: Legion 7.3.5**.

Everything is set from an in-game options panel.

> **Version 1.0.3**

## What it does

- One row (or column) per specialisation, with its progress to the next artifact trait.
- One click to switch specialisation or set the loot specialisation.
- An icon to use the Artifact Power item in your bags, also in combat.
- Artifact Power summary on item tooltips, Artifact Knowledge and research time.

## Install

1. Download `AP-AK-i-<version>.zip` from [Releases](../../releases/latest).
2. Unpack it into `World of Warcraft\Interface\AddOns`, so that you have `AddOns\AP-AK-i`.
3. Restart the game.

If you have TotalAP installed, disable it, or you will see its frames too.

## Quick start

Type `/apaki` (or `/apak`), click the minimap button, or go to `Esc` → Interface → AddOns → AP-AK-i. Hold **Alt** and drag an icon to move the display.

---

# Manual

## The display

Default layout (vertical, AP icon on the left):

```
+------+  [spec 1][==== main bar ====]  [24] 90%
|  AP  |  [spec 2][==== main bar ====]  x3
| item |  [spec 3][==== main bar ====]  [26] 58%
+------+
  4.1m
```

## AP item icon

- Shown while an Artifact Power item is in your bags, with the amount it gives under it (or the total in your bags).
- Left or right click uses the item (works in combat).
- Glows only when all the AP in your bags (and bank, if enabled) would buy at least one new trait for your **current** specialisation.
- Shows the item's cooldown.

## Specialisation icons

| Action or mark | Meaning |
|---|---|
| Left click | Switch to that specialisation |
| Right click | Set it as your loot specialisation; again to follow the current one |
| Alt + left drag | Move the whole addon |
| Gold border | Your active specialisation |
| Solid pouch | Loot specialisation set to this one |
| Faded pouch | Loot follows your current specialisation |
| Dimmed icons | Below level 10 |

Optionally, every icon that can buy a new trait glows.

## Legendaries and equipment sets

If your specialisations use equipment sets with legendaries in **different slots**, the game may try to put a new legendary on before an old one has come off, and refuse the swap. AP-AK-i is not an equipment manager (your sets stay in the game's own one), but it clears the way:

- **Click on a spec icon:** with a set assigned to that specialisation, the old legendaries that are leaving go to your bags first, then the specialisation changes and the game equips the set. If the change is cancelled, they go back on.
- **Any other swap** (talent window, the Equip button): if the set ends up incomplete, the old legendaries come off and the same set is equipped once more. You may see the game's error once.

Needed: sets assigned to their specialisations (Equipment Manager), up to two free bag slots, and no combat. Slots a set ignores are never touched. Turn it off in the options (General).

## Bars and numbers

The **main bar** shows progress to the next trait: the AP already applied (bright blue) plus the AP in your bags and bank (darker blue).

| Text | Meaning |
|---|---|
| `[24] 90%` | 24 traits bought, 90% of the next one reached |
| `x3` | 3 traits can be bought now |
| `[54] MAX` | No more traits (gold bar) |
| `[?]` | Not seen yet: equip that specialisation's artifact once |

The thin **secondary bar** moves only when the main bar is full, and shows progress to the trait after the ones you can already buy.

Costs follow the artifact's tier: tier 1 stops at 54 traits and tier 2 has its own cost curve from trait 35.

**Tooltip** (on the bars and numbers): weapon name, ranks, new traits available, AP applied, in bags and in the bank, next cost, Artifact Knowledge level and the time to the next research.

## Item tooltips

Hovering an AP item adds the total in your bags (and bank), how many items, and either the new traits available or how far this item takes you.

## What is remembered

- Each specialisation's artifact, per character, so all of them show progress. It updates while that artifact is equipped.
- The bank's contents, after each visit.
- On the first login, data from TotalAP is imported if TotalAP is still enabled.

## Options

All changes apply at once; layout changes made in combat apply when it ends. The main page is **AP-AK-i**; the other three are under the **+** next to it. A setting that depends on another one is indented under it, and greyed out while that one is off.

| Page | Settings |
|---|---|
| AP-AK-i | Show or hide in combat, vehicles, pet battles and taxis; minimap button; login message; reset position; orientation, anchor point, spacing; count bank items; legendary swap order fix; **Reset all** |
| AP item icon | Show icon, position, size, amount (or total in bags), glow |
| Spec rows & bars | Spec icon size and glow; bars (length, height, texture, secondary bar); numbers; mouse-over tooltip |
| Text & tooltips | Font, outline, size; number format; AP summary on item tooltips |

**Reset all** and `/apaki reset` ask before they change anything. The game's own **Defaults** button can reset only the page you are on.

## Minimap button

| Action | Result |
|---|---|
| Left click | Open the options |
| Right click | Show or hide the bar |
| Drag | Move it round the map |
| `/apaki minimap` | Hide or show the button |

## Commands

| Command | Result |
|---|---|
| `/apaki` or `/apak` | Open the options |
| `/apaki toggle` | Show or hide the addon |
| `/apaki minimap` | Hide or show the minimap button |
| `/apaki pos` | Position back to the centre |
| `/apaki reset` | All settings back to default (asks first) |
| `/apaki help` | List the commands |

## Limits

- In combat the AP icon cannot be shown, hidden or moved (a game restriction). If your AP items run out during combat, the icon fades and updates afterwards.
- Not taken from TotalAP: "ignore spec", state icons, relic recommendations, key bindings and Masque skins.

## Support

AP-AK-i is free. If you enjoy it and would like to leave a tip, you can do so on Ko-fi:
<https://ko-fi.com/apaki>

## Credits and licence

The idea comes from [**TotalAP**](https://www.curseforge.com/wow/addons/totalap) by RDW (Cakechart): thank you. The AP item database, artifact list, number formats and parts of the calculations come from TotalAP, which is licensed under the GNU GPL v3; AP-AK-i is therefore distributed under the **GNU GPL v3** (see [LICENSE](LICENSE)).

Includes **LibStub** and **LibButtonGlow-1.0** (© Hendrik "nevcairiel" Leppkes, licence in the file).
