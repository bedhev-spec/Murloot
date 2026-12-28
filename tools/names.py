"""Write Murloot_Data/Names.lua, item and mob names in English and French, and Sources.lua, from QuestieDB (GPL-3.0) and
EG Link (CC BY 4.0). Run by hand after a game patch, with the new commits of both below: python tools/names.py"""

import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import unicodedata

import datafile
import droptables
import eglink
import sources
import web

COMMIT = 'f310acfb7b5ab4b07231596264d84e75794ecbc8'
URL = f'https://raw.githubusercontent.com/Questie/QuestieDB/{COMMIT}/'
EGLINK = '7ae4f66e7c4d73f371a40a4108e64f7e21739cb1'
FOREVER = 'src/corrections/Forever/'
FILES = {  # a later file wins
    'items': [FOREVER + 'traces/foreverItemTraces.lua', FOREVER + 'generated/foreverBaseItem.lua', 'data/Forever/foreverItemDB.lua'],
    'mobs': [FOREVER + 'traces/foreverNpcTraces.lua', FOREVER + 'generated/foreverBaseNpc.lua', 'data/Forever/foreverNpcDB.lua'],
    'itemsFr': ['l10n/Forever/traces/lookupItems/frFR.lua', 'l10n/Forever/lookupItems/frFR.lua'],
    'mobsFr': ['l10n/Forever/traces/lookupNpcs/frFR.lua', 'l10n/Forever/lookupNpcs/frFR.lua'],
    # In the order of QuestieDB itself, less its table generated from the pages of a website.
    'sources': ['data/Forever/foreverItemDB.lua', FOREVER + 'legacy/classicItemFixes.lua', FOREVER + 'traces/foreverItemTraces.lua',
                FOREVER + 'foreverItemFixes.lua'],
    'zones': ['src/corrections/enum/zones.lua'],
}
OUTPUT = Path(__file__).resolve().parents[1] / 'Murloot_Data'

STRING = r"(\"(?:[^\"\\\n]|\\.)*\"|'(?:[^'\\\n]|\\.)*')"
NAME = re.compile(r'\[(\d+)\]\s*=\s*(?:\{\s*(?:--[^\n]*\s*)*(?:\[\w+\.name\]\s*=\s*)?)?' + STRING)
# Items made for the developers. One that a mob really dropped stays.
UNUSED = re.compile(r'\btest\b|deprecated|unused|^monster -|\[ph\]|^\(?dnd\)?|\bqa\b|\bnpc equip', re.I)
# English words that stay small inside a name. The same list is in Murloot/Names.lua.
SMALL = {'of', 'the', 'and', 'to', 'in', 'a', 'for', 'with', 'from', 'on'}
RANKS = 'NORMAL', 'ELITE', 'RARE_ELITE', 'BOSS', 'RARE'  # the numbers 0 to 4 of QuestieDB
PART_OF = {1585: 1584}  # Shadowforge City is inside Blackrock Depths, the name that players look for
# Dungeon -> its mobs that QuestieDB has without a place, most of them because an event brings them.
SUMMONED = {
    209: (4627,), 718: (3654, 3671, 5762, 5763), 719: (4978, 12876), 721: (6215, 7361), 722: (7349, 7351, 7355, 7356),
    796: (6575,), 1176: (7273, 7275, 7276, 7286, 7796), 1337: (7091, 7228), 1477: (5720, 5721, 8336, 8438, 8440, 8497, 8580),
    1581: (643,), 1583: (10258, 10263, 10264, 10268, 10339, 10429, 10442, 10447, 10584, 10683, 10742, 16042, 16080),
    1584: (8925, 8926, 8927, 8928, 8932, 8933, 9027, 9028, 9029, 9030, 9031, 9032, 9437, 9438, 9443, 9445, 9476, 9537, 9541),
    2017: (10394, 10439, 10808, 11058, 11120, 11121, 11143, 16101),
    2057: (1853, 10506, 11598, 14516, 14518, 14519, 14520, 16118), 2100: (11783, 13696), 2557: (14351, 14506, 16097),
}
SUMMONED_IN = {mob: area for area, mobs in SUMMONED.items() for mob in mobs}
# Signs without a plain letter inside. The same list is in Murloot/Fold.lua.
SIGNS = {'œ': 'oe', 'Œ': 'oe', '’': "'", '–': '-', '\u00a0': ' ', '…': '...'}


def fold(text):
    """Lower case without accents, like Murloot/Fold.lua does for the typed text."""
    for sign, plain in SIGNS.items():
        text = text.replace(sign, plain)
    return ''.join(letter for letter in unicodedata.normalize('NFD', text) if not unicodedata.combining(letter)).lower()


def english(folded):
    """The usual capitals of an English name. The same rule is in Murloot/Names.lua."""
    words = folded.split(' ')
    return ' '.join(word if place and word in SMALL else word[:1].upper() + word[1:] for place, word in enumerate(words))


def french(folded):
    return folded[:1].upper() + folded[1:]


def names(texts):
    found = {}
    for text in texts:
        for key, name in NAME.findall(text):
            name = re.sub(r'\\(.)', r'\1', name[1:-1]).strip()
            if name:
                found[int(key)] = re.sub(r' {2,}', ' ', name.replace('|', ''))
    return found


def item_line(name, name_fr):
    """folded English|folded French|English|French; a real name is left out when the usual capitals give it back."""
    folded, folded_fr = fold(name), fold(name_fr)
    return '|'.join((folded, folded_fr, '' if english(folded) == name else name, '' if french(folded_fr) == name_fr else name_fr))


def places(text):
    """{mob id: (low, high, area, rank, hostile to both factions)} from the QuestieDB table of mobs."""
    found = {}
    for key, fields in re.findall(r'^\[(\d+)\] = \{(.*)\},?$', text, re.M):
        fields = re.sub(STRING, lambda part: re.sub(r'[{},]', ' ', part[0]), fields)
        inner = 1
        while inner:
            fields, inner = re.subn(r'\{[^{}]*\}', 'table', fields)
        fields = fields.split(',')
        low, high, area, rank = (int(fields[place]) if fields[place].isdigit() else 0 for place in (3, 4, 8, 5))
        found[int(key)] = *datafile.levels(low, high), area, rank, fields[12] == 'nil'
    return found


def additions(texts):
    """{mob id: {field: number}}: levels, zone and rank from the other two tables of mobs."""
    zones = {name: int(area) for name, area in re.findall(r'^ +(\w+) = (\d+),', texts['zones'][-1], re.M)}
    found = {}
    for text in texts['mobs'][:-1]:
        for key, body in re.findall(r'^ {8}\[(\d+)\] = \{(.*?)^ {8}\},', text, re.M | re.S):
            for field, value in re.findall(r'\[npcKeys\.(minLevel|maxLevel|zoneID|rank)\] = (?:\w+\.)?(\w+)', body):
                found.setdefault(int(key), {})[field] = (
                    int(value) if value.isdigit() else zones[value] if field == 'zoneID' else RANKS.index(value))
    return found


def mob_line(key, name, name_fr, place, more, server=None):
    """English|French|lowest level|highest level|area|rank. The rank of the game server wins, then the main table; the others
    fill what it does not know."""
    low, high, area, rank, _ = place or (0, 0, 0, more.get('rank', '?'), False)
    rank = server[1] if server else rank
    if not high:
        low, high = datafile.levels(more.get('minLevel', 0), more.get('maxLevel', 0))
    area = area or more.get('zoneID', 0) or SUMMONED_IN.get(key, 0)
    fields = '' if name_fr == name else name_fr, low or '', high or '', PART_OF.get(area, area) or '', rank or ''
    return '|'.join(map(str, (name, *fields))).rstrip('|')


def build(texts, looted, dropped, seen, listed, quest_items, server, least=0):
    """The fields of Names.lua and those of Sources.lua. texts: from QuestieDB; looted, dropped: the ids of the mobs and items
    of Forever Drop Tables; seen, listed: from eglink.sources; quest_items: ids; server: from eglink.mobs. Fewer mobs or
    sources than least in one of the tables is an error."""
    item, item_fr, mob, mob_fr = (names(texts[kind]) for kind in ('items', 'itemsFr', 'mobs', 'mobsFr'))
    place, more = places(texts['mobs'][-1]), additions(texts)
    items = {key: item_line(name, item_fr.get(key, '')) for key, name in item.items()
             if key in dropped or not UNUSED.search(name)}
    if len(place) < least or len(more) < least:
        raise ValueError(f'Only {len(place)} and {len(more)} mobs read: QuestieDB has another form now')
    mobs = {key: mob_line(key, mob.get(key) or server.get(key, ('',))[0], mob_fr.get(key, ''), place.get(key), more.get(key, {}),
                          server.get(key)) for key in mob.keys() | more.keys() | server.keys()}
    ways, named = sources.build(sources.older(texts['sources']), seen, listed, items, quest_items, mobs, least, dropped)
    # The mobs left out are friendly to a faction, or only the other tables have them, and nobody looted them or says that
    # they drop something. A mob without a name keeps its line when something else is known of it.
    mobs = {key: line for key, line in mobs.items()
            if key in looted or key in named or mob.get(key) and key in place and place[key][-1]}
    return {'items': datafile.block(items), 'mobs': datafile.block(mobs)}, {'items': datafile.block(ways)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--saved', type=Path, help='a folder with saved copies of the counts, instead of the internet')
    args = parser.parse_args()
    with ThreadPoolExecutor(5) as pool:
        texts = {kind: list(pool.map(lambda path: web.text(URL + path), paths)) for kind, paths in FILES.items()}
    looted = droptables.mobs(droptables.read(args.saved))
    seen = eglink.read(('loot', 'vendors', 'quests.enUS', 'creature_details.enUS', 'object_details.enUS'), args.saved, EGLINK)
    names_fields, source_fields = build(texts, looted, {item for mob in looted.values() for item in mob['items']},
                                        *eglink.sources(seen), droptables.quest_items(args.saved),
                                        eglink.mobs(seen['creature_details.enUS']), 3000)
    credit = (f'From QuestieDB, https://github.com/Questie/QuestieDB, commit {COMMIT}. License: GPL-3.0.',
              f'{eglink.CREDIT} https://github.com/JIVESCORP/eg-link-output-wowf, commit {EGLINK}, '
              'https://creativecommons.org/licenses/by/4.0/',
              'Changed for Murloot: both are joined and sorted by id, and only what is named below is kept, in a short form.')
    datafile.write(OUTPUT / 'Names.lua', (
        'Generated by tools/names.py. Do not edit.',
        *credit,
        'Items: code, folded English|folded French|English|French. Mobs: code, English|French|lowest level|highest level|area|'
        'rank if not normal (1 elite, 2 rare elite, 3 boss, 4 rare, ? unknown).',
    ), 'MurlootNames', names_fields)
    datafile.write(OUTPUT / 'Sources.lua', (
        'Generated by tools/names.py. Do not edit.',
        *credit,
        f'Which items are quest items: {droptables.CREDIT}. License: CC BY-SA 4.0.',
        'Items: code, a letter for each other way (v vendor, o chest, plant or vein, f fished, r quest reward, c inside an '
        'item, q quest item), x if a part comes from older data, then the codes of the mobs, or the levels of many mobs. Items '
        'of Forever Drop Tables have only the other ways seen on WoW Forever.',
    ), 'MurlootSources', source_fields)
    for name in 'Names.lua', 'Sources.lua':
        print(name, (OUTPUT / name).stat().st_size, 'bytes')


if __name__ == '__main__':
    main()
