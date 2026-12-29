# VocConsumables

Six macros that always use the best consumable in your bags, for
WoW Forever. You press the key. The addon keeps the macro text
current as your bags, level, and zone change.

I built this for myself. It is only for me. If you find value in
it, go for it.

## The macros

- `AutoPotion`: known heals first, Healthstones next, then the
  strongest potion in bags, fleeting tier ahead of it
- `AutoManaPotion`: strongest mana potion, rejuvenation counted
- `AutoFood`: Well Fed first, then conjured, then plain, strongest
  first
- `AutoDrink`: strongest drink
- `AutoBandage`: best usable bandage for your First Aid
- `AutoScroll`: one best scroll, Stamina first, then Protection,
  Strength, Agility, Intellect, Spirit

Zone items lead in their zone and sit out everywhere else:
battleground draughts and bandages in battlegrounds, the Forever
zone sets on Zephras Isle, Darkspear Islands, the Hinterlands,
Duskwood, Ashenvale, and Feralas. Empty bags mean a bare
showtooltip, never an error. Macros are character-specific, and
writes wait out combat.

## Use

- `/vc` toggles, `/vc on` and `/vc off` are explicit
- `/vc config` opens the one settings toggle
- `/vc help` lists the commands (`/vocconsumables` works too)

The toggle is the whole interface. No per-macro switches, no
options to tune. Strongest usable wins, always.

## Install

Copy the `VocConsumables` folder into
`World of Warcraft\_forever_\Interface\AddOns`, or grab a release
zip and unpack it there. Drag the six macros to your bars once;
the addon creates and maintains them.

Syndicator (Baganator's backend) is read when present so bag
counts come from its cache. It is a guest, never a requirement.

Extracted from the VocUI Consumables module, Dec 2026.

MIT.
