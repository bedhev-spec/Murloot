"""Write Murloot_Data/Names.lua: item and mob names in English and French from QuestieDB (GPL-3.0).
Run by hand after a game patch, with the new commit of QuestieDB below: python tools/names.py"""

import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import unicodedata
from urllib.request import urlopen

import datafile
import droptables

COMMIT = 'f310acfb7b5ab4b07231596264d84e75794ecbc8'
URL = f'https://raw.githubusercontent.com/Questie/QuestieDB/{COMMIT}/'
FOREVER = 'src/corrections/Forever/'
FILES = {  # a later file wins
    'items': [FOREVER + 'traces/foreverItemTraces.lua', FOREVER + 'generated/foreverBaseItem.lua', 'data/Forever/foreverItemDB.lua'],
    'mobs': [FOREVER + 'traces/foreverNpcTraces.lua', FOREVER + 'generated/foreverBaseNpc.lua', 'data/Forever/foreverNpcDB.lua'],
    'itemsFr': ['l10n/Forever/traces/lookupItems/frFR.lua', 'l10n/Forever/lookupItems/frFR.lua'],
    'mobsFr': ['l10n/Forever/traces/lookupNpcs/frFR.lua', 'l10n/Forever/lookupNpcs/frFR.lua'],
}
LONGEST = 512  # bytes in an item line: how far back Murloot/Search.lua looks for its start
OUTPUT = Path(__file__).resolve().parents[1] / 'Murloot_Data/Names.lua'

STRING = r"(\"(?:[^\"\\\n]|\\.)*\"|'(?:[^'\\\n]|\\.)*')"
NAME = re.compile(r'\[(\d+)\]\s*=\s*(?:\{\s*(?:--[^\n]*\s*)*(?:\[\w+\.name\]\s*=\s*)?)?' + STRING)
# Items made for the developers. One that a mob really dropped stays.
UNUSED = re.compile(r'\btest\b|deprecated|unused|^monster -|\[ph\]|^old\b|^\(?dnd\)?|\bqa\b|\bnpc equip', re.I)
# English words that stay small inside a name. The same list is in Murloot/Names.lua.
SMALL = {'of', 'the', 'and', 'to', 'in', 'a', 'for', 'with', 'from', 'on'}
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
    """{mob id: (low, high, area, hostile to both factions)} from the QuestieDB table of mobs."""
    found = {}
    for key, fields in re.findall(r'^\[(\d+)\] = \{(.*)\},?$', text, re.M):
        fields = re.sub(STRING, lambda part: re.sub(r'[{},]', ' ', part[0]), fields)
        while '{' in fields:
            fields = re.sub(r'\{[^{}]*\}', 'table', fields)
        fields = fields.split(',')
        low, high, area = (int(fields[place]) if fields[place].isdigit() else 0 for place in (3, 4, 8))
        found[int(key)] = *datafile.levels(low, high), area, fields[12] == 'nil'
    return found


def build(texts, looted, dropped):
    """The fields of Names.lua from the QuestieDB texts and the ids of looted mobs and dropped items."""
    item, item_fr, mob, mob_fr = (names(texts[kind]) for kind in ('items', 'itemsFr', 'mobs', 'mobsFr'))
    place = places(texts['mobs'][-1])
    items = {key: item_line(name, item_fr.get(key, '')) for key, name in item.items()
             if key in dropped or not UNUSED.search(name)}
    mobs = {}
    for key, name in mob.items():
        low, high, area, hostile = place.get(key, (0, 0, 0, False))
        if key in looted or hostile:  # the others are friendly to a faction and were never looted
            other = mob_fr.get(key, '')
            mobs[key] = f'{name}|{"" if other == name else other}|{low or ""}|{high or ""}|{area or ""}'.rstrip('|')
    return {'items': datafile.block(items, LONGEST), 'mobs': datafile.block(mobs)}


def download(path):
    with urlopen(URL + path, timeout=60) as answer:
        return answer.read().decode('utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--drops', type=Path, help='a saved copy of the Forever Drop Tables counts')
    args = parser.parse_args()
    with ThreadPoolExecutor(5) as pool:
        texts = {kind: list(pool.map(download, paths)) for kind, paths in FILES.items()}
    looted = droptables.mobs(droptables.read(args.drops))
    datafile.write(OUTPUT, (
        'Generated by tools/names.py. Do not edit.',
        f'Names from QuestieDB, https://github.com/Questie/QuestieDB, commit {COMMIT}. License: GPL-3.0.',
        'Items: code, folded English|folded French|English|French. Mobs: code, English|French|lowest level|highest level|area.',
    ), 'MurlootNames', build(texts, looted, {item for mob in looted.values() for item in mob['items']}))
    print(OUTPUT, OUTPUT.stat().st_size, 'bytes')


if __name__ == '__main__':
    main()
