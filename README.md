**English** · [Français](README.fr.md)

<img src="logo/icon.png" width="160" alt="A murloc with round goggles, looking for loot">

# Murloot

Murloot tells you where an item drops in World of Warcraft: Forever. Type its name in English or French and see the best mob, the chance, and every other mob that gives it.

## Install

Download `Murloot-*.zip` from [GitHub Releases](../../releases). With the game closed, extract both folders, `Murloot` and `Murloot_Data`, into `Interface/AddOns`. Then start Forever.

## Use

Click the murloc on the minimap or type `/murloot`. You can add a name, as in `/murloot linen cloth`, or an item link.

Capitals and accents do not matter, and both languages work whatever the language of your game.

Click an item to see its sheet and its mobs, the surest first, with their level and zone. The boxes **Elite**, **Rare** and **Dungeon** hide the mobs you do not want to fight. Murloot remembers your choice for all your characters.

You can also choose a key: open the game's **Options**, then **Keybindings**, then **Murloot**. Press it while you point at an item, and Murloot opens on that item.

**Wowhead link** gives you the address of the item to copy with Ctrl+C.

## What the chance means

Players recorded what they looted on WoW Forever. The chance is the number of times the item dropped, divided by the number of corpses looted. It is lower for mobs that often leave nothing to loot. Point at a chance to see both numbers. A world drop, which many mobs give, is counted per kill.

A `?` after a chance means there is little data, or that some of these players may not have been able to get the item. A `?` alone means that no drop is recorded, so the chance is unknown. Murloot then shows where the item can come from: the mobs that may drop it, a vendor, a quest, a chest, plant or vein, fishing, or another item. Some of this comes from older data, and the text under the mouse says so. An item with a chance can also have such other ways, for example a plant that some mobs carry: a box on its page names them.

Some items show "No recorded drop". Many of them are crafted, fished or skinned, and Murloot has no data for them.

## Data and thanks

| Source | What it gives | License |
| --- | --- | --- |
| [Forever Drop Tables](https://github.com/valcheffnet/DropTables) | Most of the chances, and which items are quest items | CC BY-SA 4.0 |
| [Efficient Games](https://efficient.games), [EG Link](https://github.com/JIVESCORP/eg-link-output-wowf) | Chances of quest items and others, sources, mob ranks | CC BY 4.0 |
| [QuestieDB](https://github.com/Questie/QuestieDB) | Names, levels and zones, and the sources nobody has recorded yet | GPL-3.0 |

Murloot changes this data: it joins the sources, adds up the counts and keeps a short form. Forever Drop Tables itself holds data from [Everloot](https://everloot.app) and [Blackthornes Farmer](https://github.com/Blackthornes/Blackthornes_Farmer). The notices are in `Murloot_Data/LICENSE-DATA` and at the top of the data files, inside the ZIP. Thank you to everyone who records their loot.

The code of Murloot is under [GPL-3.0](LICENSE).

## Build it yourself

You need Node.js 24 and Python 3.

```
npm ci
python tools/drops.py
python tests/run_tests.py
python tools/package.py v0.1.0-rc.1
```

`tools/drops.py` downloads the newest drops. The ZIP goes to `dist/`.

## Feedback

Report a problem or an idea in [GitHub Issues](https://github.com/bedhev-spec/Murloot/issues).
