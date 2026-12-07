===============================================================================
 AP-AK-i  -  Artifact Power, Artifact Knowledge and spec switching in one bar
 Version 1.0.3  -  World of Warcraft: Legion 7.3.5 (build 26972)
===============================================================================

AP-AK-i puts Artifact Power tracking and spec / loot spec switching into a
single compact display with a full in-game options panel.

If you still have TotalAP installed, disable it; otherwise you will see its
frames as well.


-------------------------------------------------------------------------------
 THE DISPLAY
-------------------------------------------------------------------------------

Default layout (vertical, AP icon on the left):

    +------+  [spec 1][==== main bar ====]  [24] 90%
    |  AP  |  [spec 2][==== main bar ====]  x3
    | item |  [spec 3][==== main bar ====]  [26] 58%
    +------+
      4.1m

One row is shown per specialization of your class (2, 3 or 4).


1) AP ITEM ICON
---------------
 - Shown whenever an Artifact Power item is in your bags.
 - Underneath it shows how much AP the item gives, in short format
   (e.g. 100k, 4.1m). Optionally it can show the total AP in your bags instead.
 - Left- or right-click: uses the item (works in combat).
 - Always centred on the spec icons (see "AP icon position" in the options).
 - Glows only when using all AP available in your bags (plus the bank, if
   enabled) would buy at least one new trait for your CURRENT spec's artifact.
 - Shows the item's cooldown.
 - Mouse-over: does nothing.
 - Alt + left-drag: moves the whole addon.


2) SPEC ICONS
-------------
 - Left-click: switch to that specialization. If its equipment set (assigned in
   the Equipment Manager) has legendaries in other slots than the ones you wear,
   the old ones go to your bags first, so the set is not blocked. Needs up to two
   free bag slots, out of combat. The same set is also re-equipped once if
   another way of switching left it incomplete.
 - Right-click: set that spec as your loot specialization. Right-clicking the
   spec that is already your loot spec sets loot back to "current spec".
 - Alt + left-drag: moves the whole addon.
 - Mouse-over: does nothing.
 - Gold border: your active specialization.
 - Pouch in the bottom-left corner: your loot specialization.
     solid pouch  = loot spec explicitly set to this spec
     faded pouch  = loot follows your current spec (shown on the active spec)
 - Optional: glow on every spec icon that can buy a new trait.
 - Below level 10 the icons are dimmed (specs not available yet).


3) MAIN BAR
-----------
 - Shows progress towards the next artifact trait for that spec, using the AP
   already applied to the artifact plus the AP items in your bags (and bank,
   if enabled).
     bright blue = AP already applied to the artifact
     darker blue = AP from items in your bags/bank
 - Text next to the bar:
     [24] 90%   -> 24 traits already purchased, 90% of the next one reached
     x3         -> the bar is full: 3 traits can be bought with your AP
                   (optionally keep the ranks too: "[24] x3")
     [54] MAX   -> artifact cannot gain more traits (gold bar)
     [?]        -> spec not scanned yet; equip its artifact once
 - When the next trait is (or will be) reached, the main bar stays completely
   filled until you buy the traits.
 - Clicking the bar does nothing.

 Costs use the artifact's real tier: tier 1 artifacts (max 54 traits) and
 tier 2 artifacts have different cost curves from trait 35 onwards, and tier 1
 artifacts are never counted past 54 traits.


4) SECONDARY BAR
----------------
 - Thin bar under the main bar.
 - Only moves once the main bar is full, and shows progress towards the trait
   AFTER all the traits you can already buy. It resets once you buy them.


5) TOOLTIP (bars and numbers)
-----------------------------
Hovering a bar, the secondary bar or the numbers shows:
 - Artifact weapon name
 - Total ranks purchased
 - New traits available, and progress towards the next rank
 - AP applied to the artifact, AP in bags, AP in bank (if enabled)
 - Cost of the next rank
 - Artifact Knowledge level
 - Time until the next Artifact Research completion, or
   "No further research necessary" when Artifact Knowledge is maxed


6) AP ITEM TOOLTIPS (in your bags)
----------------------------------
Hovering an Artifact Power item anywhere adds:
 - Total AP in bags and the number of AP items (and bank, if enabled)
 - "N new traits available - use AP now to level up!", or
   "Progress towards next trait: X%" and "This item will add: Y%"
 - "Maximum number of traits unlocked" for maxed artifacts


7) DATA THAT IS REMEMBERED
--------------------------
 - Each spec's artifact (ranks, applied AP, tier) is saved per character, so
   all specs show progress even while you are in another spec. A spec is
   updated whenever its artifact is equipped.
 - Bank contents are remembered after each visit to the bank.
 - On the first login, data already collected by TotalAP is imported if
   TotalAP is still enabled.


-------------------------------------------------------------------------------
 OPTIONS PANEL
-------------------------------------------------------------------------------

Open with:  /apaki   (or Esc > Interface > AddOns > AP-AK-i)
All changes apply immediately. Layout changes made in combat are applied as
soon as combat ends.

The main page is AP-AK-i. The other three pages are under the + next to it.
A setting that depends on another one is indented under it, and greyed out
while that one is off.

AP-AK-i (main page)
 Display
  - Show AP-AK-i
  - Hide in combat, vehicles, pet battles and taxis
  - Show the minimap button
  - Show a message at login
 Position
  - Hold Alt and drag; "Reset position" button
 Layout
  - Orientation:
      Vertical   = specs stacked, one row each: icon, bar, numbers
      Horizontal = specs side by side, one column each: icon, bar, numbers
  - Anchor point (the end that stays put when there are more specs):
      Vertical:   Top / Bottom
      Horizontal: Left / Right
  - Spacing
 Counting
  - Count AP items stored in the bank
 Specialization change
  - Fix the legendary swap order
 Reset all (asks first)

AP ITEM ICON
 - Show the AP item icon
     Position: left, right, above or below the spec icons
     Size
     Show the AP amount under the icon
         Show the total in your bags instead
     Glow when a new trait can be bought
 The AP icon is always centred on the spec icons: on their total height when
 it is left/right of them, on their total length when it is above/below them.

SPEC ROWS & BARS
 Spec icons
  - Size
  - Glow the icons that can buy a trait
 Bars
  - Show progress bars            (turn off to keep only the numbers)
      Length, height, texture (built-in and SharedMedia textures)
      Show the secondary bar
          Secondary bar height
 Numbers
  - Show numbers                  ([ranks] % or x N)
      Keep [ranks] next to x N
 Mouse-over
  - Show a tooltip on the bars and numbers

TEXT & TOOLTIPS
 Font
  - Font (built-in and SharedMedia fonts), outline, size
 Numbers
  - Number format: short (4.1m / 100k) or your game client's language
 AP item tooltips (bags)
  - Add an AP summary to AP item tooltips
      Show the AP total and item counter
      Show the progress report

The game's own "Defaults" button can reset only the page you are on.


-------------------------------------------------------------------------------
 SLASH COMMANDS
-------------------------------------------------------------------------------
 /apaki or /apak    open the options panel
 /apaki toggle      show / hide the addon
 /apaki minimap     hide / show the minimap button
 /apaki pos         reset the position to the centre of the screen
 /apaki reset       reset all settings to default (asks first)
 /apaki help        list the commands


-------------------------------------------------------------------------------
 MOVING THE ADDON
-------------------------------------------------------------------------------
 Hold Alt and drag the AP icon or any spec icon. The position is saved
 account-wide. The frame cannot be moved during combat.


-------------------------------------------------------------------------------
 NOTES
-------------------------------------------------------------------------------
 - In combat, the AP icon cannot be shown, hidden or moved (Blizzard
   restriction on clickable item buttons). If you run out of AP items during
   combat, the icon fades out and is updated when combat ends.
 - Not included from TotalAP: "ignore spec", state icons, relic
   recommendations, key bindings and Masque skinning.


-------------------------------------------------------------------------------
 CREDITS AND LICENCE
-------------------------------------------------------------------------------
 The idea comes from TotalAP by RDW (Cakechart): thank you.
 https://www.curseforge.com/wow/addons/totalap
 The AP item database,
 artifact list, number formats and parts of the calculations come from
 TotalAP, which is licensed under the GNU GPL v3; AP-AK-i is therefore also
 distributed under the GNU GPL v3.
