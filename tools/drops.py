"""Write Murloot_Data/Drops.lua and its license from the public counts of Forever Drop Tables (CC BY-SA 4.0) and, for the
items that it leaves out, such as quest items, of EG Link (CC BY 4.0).
Both files change every day and are never committed. Run: python tools/drops.py"""

import argparse
from datetime import datetime, timezone
from pathlib import Path
import re

import datafile
import droptables
import eglink

FOLDER = Path(__file__).resolve().parents[1] / 'Murloot_Data'
# The same place under its game area id (from QuestieDB) and its map id (from Drop Tables), to count zones only once.
MAP_OF_AREA = {1: 1426, 3: 1418, 4: 1419, 8: 1435, 10: 1431, 11: 1437, 12: 1429, 14: 1411, 15: 1445, 16: 1447, 17: 1413,
               28: 1422, 33: 1434, 36: 1416, 38: 1432, 40: 1436, 41: 1430, 44: 1433, 45: 1417, 46: 1428, 47: 1425,
               51: 1427, 85: 1420, 130: 1421, 139: 1423, 141: 1438, 148: 1439, 215: 1412, 267: 1424, 331: 1440,
               357: 1444, 361: 1448, 400: 1441, 405: 1443, 406: 1442, 440: 1446, 490: 1449, 616: 2482, 618: 1452,
               718: 279, 1377: 1451, 1519: 1453, 1637: 1454, 2437: 213, 16591: 2548, 16593: 2521, 16651: 2652}


def lowest(drops, opened):
    """The lowest chance these counts support: lower bound of the 99% Wilson interval."""
    chance, weight = drops / opened, 2.58 ** 2 / opened
    spread = 2.58 * (chance * (1 - chance) / opened + weight / (4 * opened)) ** .5
    return (chance + weight / 2 - spread) / (1 + weight)


def lucky(drops, opened):
    """One or two drops on few corpses say almost nothing."""
    return opened < 30 and drops < 3


def places(names):
    """{mob id: (low, high, zone)} that QuestieDB gives, from Names.lua. A zone is a map id, or below 0 an area id."""
    found = {}
    for key, text in datafile.rows(names, 'mobs').items():
        low, high, area = (int(field or 0) for field in (text.split('|') + [''] * 5)[2:5])
        found[key] = low, high, MAP_OF_AREA.get(area, -area)
    return found


def world(sources, mobs, place):
    """(lowest level, highest level, drops, kills) when mobs of three zones drop the item and none stands out, or None.
    Mobs without a known level count for the zones only: their kills cannot be compared with those of the others."""
    zones = {place[key][2] for key, _ in sources} - {0}
    levels = [place[key][:2] for key, _ in sources if place[key][1]]
    drops = sum(count for key, count in sources if place[key][1])
    if len(zones) < 3 or drops < 2:  # one drop gives no chance
        return None
    low, high = min(level[0] for level in levels), max(level[1] for level in levels)
    # Every kill of mobs of these levels counts, also of those that never gave the item.
    kills = sum(mob['opened'] / mob['share'] for key, mob in mobs.items()
                if place[key][0] <= high and place[key][1] >= low)
    best = max((mobs[key]['share'] * lowest(count, mobs[key]['opened']) for key, count in sources
                if not lucky(count, mobs[key]['opened'])), default=0)
    rate = drops / kills
    return (low, high, drops, round(kills)) if rate < .02 and best < max(3 * rate, .01) else None


def build(mobs, names, others=None):
    """The fields of Drops.lua. names is the text of Names.lua; others comes from eglink.drops, for items that mobs has not."""
    known, place, items = places(names), {}, {}
    named = {key for key, text in datafile.rows(names, 'mobs').items() if text.split('|')[0]}
    for key, mob in mobs.items():
        mob['share'] = max(round(mob['share'], 4), .0001)  # as written: the game must rank and show the same numbers
        low, high, zone = known.get(key, (0, 0, 0))
        if mob['high']:
            low, high = mob['low'], mob['high']
        place[key] = low, high, mob['map'] or zone
        for item, count in mob['items'].items():
            items.setdefault(item, []).append((key, min(count, mob['opened'])))

    def rank(source):
        key, count = source
        opened, share = mobs[key]['opened'], mobs[key]['share']
        return lucky(count, opened), -share * lowest(count, opened), key

    lines = {}
    for item, sources in items.items():
        kind = world(sources, mobs, place)
        lines[item] = ('%d-%d/%d/%d;' % kind if kind else '') + ''.join(
            f'{datafile.code(key)}{count}' for key, count in sorted(sources, key=rank))
    for item, (only, sources) in (others or {}).items():  # these counts have their own corpses
        best = sorted(sources, key=lambda key: (lucky(*sources[key][:2]), -lowest(*sources[key][:2]), key))
        lines[item] = ('q' if only else '') + ''.join(
            f'{datafile.code(key)}{count}/{opened}{"r" * rough}' for key in best for count, opened, rough in [sources[key]])
    mob_lines = {}
    for key, mob in mobs.items():
        share = '' if mob['share'] == 1 else round(mob['share'] * 10000)
        level = (mob['low'], mob['high']) if mob['high'] else ('', '')
        name = '' if key in named else droptables.plain(mob['name'])
        mob_lines[key] = f'{mob["opened"]}|{share}|{level[0]}|{level[1]}|{mob["map"] or ""}|{name}'.rstrip('|')
    return {'items': datafile.block(lines), 'mobs': datafile.block(mob_lines)}


def notice(source):
    """The license, the credit and the notices of the sources, for LICENSE-DATA."""
    parts = [f'''Drops.lua holds data from Forever Drop Tables.
Credit: {droptables.CREDIT}
License: Creative Commons Attribution-ShareAlike 4.0, https://creativecommons.org/licenses/by-sa/4.0/
Changes made for Murloot: the counts of all group sizes are added up, sorted by item, and written in a short form.
Skinning, coins and quantities are left out. Drops.lua stays under the same license.

The items with corpses of their own in Drops.lua, such as quest items: {eglink.CREDIT}
Source: https://github.com/JIVESCORP/eg-link-output-wowf, license: https://creativecommons.org/licenses/by/4.0/
Changes made for Murloot: the counts of all game builds are added up, those of the quest that needs the item where known,
those of players who were alone where there are some, and the corpses without loot are counted too.

Forever Drop Tables includes data from these sources:''']
    for entry in source['imports']:
        parts.append('\n'.join(str(entry[field]) for field in ('name', 'url', 'copyright', 'license', 'notice')))
    text = '\n\n'.join(parts) + '\n'
    return re.sub(r'[\x00-\x09\x0b-\x1f\x7f]', '', text)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--saved', type=Path, help='a folder with saved copies of the counts, instead of the internet')
    parser.add_argument('--folder', type=Path, default=FOLDER, help='where Names.lua is and the files go')
    parser.add_argument('--least', type=int, default=3000, help='fewer looted mobs than this stop the build')
    args = parser.parse_args()
    source = droptables.read(args.saved)
    mobs = droptables.mobs(source)
    if len(mobs) < args.least:
        parser.exit(1, f'Only {len(mobs)} looted mobs in the source, expected at least {args.least}\n')
    seen = eglink.read(('loot', 'quests.enUS'), args.saved)
    others = eglink.drops(seen['loot'], eglink.quests(seen['quests.enUS'])[0],
                          {item for mob in mobs.values() for item in mob['items']}, args.least // 10)
    fields = build(mobs, (args.folder / 'Names.lua').read_text(encoding='utf-8'), others)
    day = datetime.fromtimestamp(source['built'], timezone.utc).strftime('%Y-%m-%d')
    datafile.save(args.folder / 'LICENSE-DATA', notice(source))  # first: no new data with an old notice
    datafile.write(args.folder / 'Drops.lua', (
        'Generated by tools/drops.py. Do not edit.',
        f'Data: {droptables.CREDIT}. License: CC BY-SA 4.0. Changes and notices: LICENSE-DATA.',
        f'Items with corpses of their own: {eglink.CREDIT}',
        'Items: code, [world drop: lowest level-highest level/drops/kills;] then per mob, best first: its code and its drops.',
        'With their own corpses: code, [q if it drops only on its quest] then per mob, best first: its code, its drops/the '
        'corpses, [r if counted on players in a group or without its quest].',
        'Mobs: code, looted corpses|kills with loot per 10,000|lowest level|highest level|map|name if Names.lua has none.',
    ), 'MurlootDrops', {'day': f'"{day}"', **fields})
    print(args.folder / 'Drops.lua', (args.folder / 'Drops.lua').stat().st_size, 'bytes')


if __name__ == '__main__':
    main()
