# Changelog

## Unreleased

- **The cheapest route**: click **Cheapest** in the auction house panel (or `/craft cheapest`) and
  Craftbound scans the reagents of every recipe you can use, then builds the cheapest route from
  those prices as a guide of its own, next to Tried & Tested: the cheapest recipe per skill-up at
  each point, priced for the whole amount (a thin auction house counts), with training, tools and
  disenchanting kept. It may buy recipes from vendors of your faction or on the auction house when
  that is cheaper (`/craft toggle buyrecipes` turns that off). All eight professions.
- **Prices from TradeSkillMaster and Auctioneer** too, next to Auctionator: with a recent scan in
  one of them, `/craft cheapest` builds the route without scanning again.
- **The crafting cost cuts of 9 December 2026**: 195 recipes in Blacksmithing, Enchanting,
  Engineering, Leatherworking and Tailoring need fewer reagents, and the cheapest route and the
  shopping lists count the new amounts.

## 0.3.1-alpha (2026-11-26)

- **Overwrite** is a small checkbox on the guide's line now, not a full-width button: the
  route gets the room back.

## 0.3.0-alpha (2026-11-26)

- **Enchanting skips the Runed Arcanite Rod**: it was one skill point (294-295) for an Arcanite Rod
  (3 Arcanite Bars) and dear shards, and no enchant on the route needs it. Enchant Shield - Greater
  Stamina takes you to 295 instead (one more Dream Dust craft).
- **Craft another recipe instead**: right-click a step in the route list (profession panel) and
  pick any learned recipe that still gives skill-ups, for example when the guide's recipe is
  far away or not on the auction house. The step, Craft, the tracker and the shopping list all
  follow your pick; "Back to ..." in the same list undoes it. Kept per character.
- **Enchant on: items to enchant instead of your gear.** A sidebar beside the profession panel
  (Enchanting guides) with a slot per kind the route enchants: drag a cheap item from your bags
  onto it, and those enchants go on that item. The game's "replace the enchant?" and "bind it?"
  questions for it are answered for you. Without a pick the slot shows what you wear (that gets
  the enchant), and Craft's tooltip says which item the enchant goes on.
- **Overwrite my enchants** (top of the panel, off by default): enchants go on your equipped gear
  and replace whatever is on it: Craftbound answers the game's question for you. It warns you
  before it turns on.
- **Reagents in the bank**: they always counted as owned (nothing to buy), but now the
  profession panel shows "N in bank" on the reagent, the tracker says "Fetch: ...", and Craft
  says to fetch them instead of "Missing reagents". The mailbox likewise.
- The profession panel's route lists the steps up to your stop, and the rest as one line
  ("After your stop at 150: 14 more steps"; click it to change the stop), not ticked off as if
  they were done.
- The tracker's title fits on one line again ("Alchemy 75/150"; the logo says Craftbound).
- Screenshots in the docs, the README and on the CurseForge page (the trainer panel and the
  auction house too).
- The merchant's **Buy route reagents** button sits just above the vendor window, on the right:
  below it, the tab row covered it.
- The profession panel's footer no longer says to go to the auction house when you have every
  reagent.

## 0.2.2-alpha (2026-11-22)

- First version on CurseForge.
- **Waypoints** (`/craft way`, or the map button on the profession panel and the tracker): to the
  nearest trainer for your next rank or recipe, the recipe's vendor, or a vendor selling a
  reagent you're missing, on your side and continent. Map waypoint plus TomTom. Trainer and
  vendor places come from QuestieDB (Questie, GPLv3); Craftbound is now GPL-3.0-or-later.
- **At the trainer**: a panel beside the profession trainer lists what the route needs from it,
  up to your stop (the next rank, the recipes of the steps ahead, the recipes of their parts), and
  **Train N** trains only those, not everything the trainer has.
  It reads each recipe's skill and level requirements itself, since Forever's trainer window
  doesn't always mark what you can learn, and knows Forever's rank names ("Journeyman
  Alchemist"). `/craft trainerinfo` prints what the trainer's list says, for bug reports.
- The vendor's "Buy route reagents" button sits below the vendor window on the right, no longer
  over the Merchant and Buyback tabs.
- **At a rank's cap** (75/75, 150/150, 225/225) Blizzard's Create and Create All buttons ask
  before they craft, since crafting gives no skill-up there; "Craft anyway" lets the clicks
  through until the skill or the cap changes. Craftbound's own Craft button already stopped.
  `/craft toggle cap` turns the question off.

## 0.2.1-alpha (2026-11-22)

- `/craft shots` takes screenshots of every Craftbound frame for the docs (the window, the
  editor, the export box, the tracker, and the profession window it opens itself; the auction
  house panel when the auction house is open).
- Releases are packed and published by GitHub Actions when a version is tagged.

## 0.2.0-alpha (2026-11-22)

- **Every guide is now Wowhead's "Tried & Tested in Forever" route, 1-300**, with the recipe
  data from its Forever catalog. They replace the "Easiest" routes, which the planner had worked
  out for one character (Blacksmithing started at 125). A character on an old guide moves to the
  new one for the same profession at login, keeping its history and stop; ticked steps are
  cleared because the steps changed.
- Blacksmithing from 1. The Blacksmith Hammer is a buy step, and Forever's better hammers count.
- Parts can be made of other parts (Engineering's Unstable Trigger needs Solid Blasting Powder):
  the shopping list goes down to the raw reagents.
- **The Craftbound window** (`/craft`, minimap left-click): every guide, built-in and your own,
  with its route and your skill. It replaces the guide picker; the tracker is now
  `/craft tracker` and the minimap's right-click.
- **Stop at 150, 225 or 300**: per character and guide. The route, the shopping list, the
  progress bar and "finished" all end there (`/craft stop 150` does the same).
- **What each stop costs** from your skill now: missing reagents at remembered prices plus
  recipes still to learn. Prices come from your own auction house scans (now remembered between
  sessions), Auctionator's database when it is installed, and vendor prices. Items without a
  price and old prices are said, never hidden.
- **Your own guides**: copy any guide and edit it (name, skill ranges, crafts, order, delete
  steps), or start a new one with your profession window open and add its recipes.
- **Share guides as text**: Export gives a `CB1:` string to paste anywhere; Import turns one into
  a custom guide. Imported text is read as data only and checked field by field.
- Three more guides from Wowhead's Forever data: Tailoring, Cooking and First Aid (1-300). They
  keep Forever's own recipes (Runecloth Cuffs, the Venomspew set), stations (Loom, Spinning
  Wheel, Iron Oven) and reputation. Bolts are made along the way.
- Recipe hints name the vendors of your own faction, and say when a recipe is known from the
  start, a quest reward or a drop. Cooking and First Aid say how to learn Expert (a book) and
  Artisan (a quest).
- Vendor reagents from the imported data (spices, bleach, dyes, threads) are bought at
  merchants, never searched at the auction house.
- A painted icon: in the addon list, on a new minimap button (collected by minimap addons
  through LibDBIcon when one is loaded), beside the panel titles and as the docs logo.
- Steps can need several tools (hammer, spanner, micro-adjustor) and a station (anvil, loom,
  oven). A bought tool (the Blacksmith Hammer) is its own step, shopped for and bought at the
  merchant.
- Parts made along the way (grinding stones, bolts, cured hides): the shopping list buys
  their reagents, and **Craft** makes the parts before the step that needs them.
- Recipe notes name the reputation they need.
- Button labels are cut off inside the button instead of spilling past it.
- Fixes from the first in-game look: the panel docks beside the profession window's side tabs
  instead of over them, and route steps you can't learn yet are grey instead of orange.

## 0.1.0-alpha (2026-11-22)

First version, not yet tested in game.

- Two guides from 1 to 300: Enchanting (Easiest) and Alchemy (Easiest).
- A panel beside the profession window. It shows the current step and its skill-up colour,
  your reagents (what you have and what you need), and the whole route. It selects the step's
  recipe for you. The **Craft** button crafts what the step still needs, and enchants go on
  the matching equipped item.
- A **Craft the next step** key binding. Press it again to answer "replace the enchant?".
- A shopping panel beside the auction house. It lists what the rest of the route needs minus
  what is in your bags and bank, scans the prices, and buys with **Buy → Confirm** at the
  server's price. It warns you when the price has jumped.
- Reagents you buy count as yours while they wait in the mailbox, so they aren't offered again.
- A **Buy route reagents** button at merchants for vials and the Copper Rod.
- Progress is saved per character. A tracker shows where you left off, a message at login says
  what comes next, and steps you finish by hand can be ticked off.
- When you open a recipe in the profession window, Craftbound uses its real reagents instead
  of the guide's.
