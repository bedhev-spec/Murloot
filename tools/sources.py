"""Where an item comes from when nobody has recorded it on a corpse yet: the mobs and the other ways in the item tables of
QuestieDB. They hold no chance, and a part of them comes from the older game. Used by tools/names.py."""

import re

import datafile

MANY = 50  # more mobs than this: none of them stands out, so only their levels are kept
# Place in the main table of the fields used, the item's name being 0.
PLACES = {'npcDrops': 1, 'objectDrops': 2, 'itemDrops': 3, 'questRewards': 5, 'class': 11, 'vendors': 13}
# A letter for each way that is not a mob, the most useful first: a quest gives its reward only once. The same letters are in
# Murloot/Sources.lua.
WAYS = {'vendors': 'v', 'objectDrops': 'o', 'questRewards': 'r', 'itemDrops': 'c'}
QUEST_CLASS, QUEST_ITEM = 12, 'q'
# As written in Names.lua: boss, normal, elite, unknown, rare elite, rare. The mob that is easy to find comes before the rare one.
RANKS = '3', '', '1', '?', '2', '4'


def numbers(text):
    return [int(number) for number in re.findall(r'\d+', text)]


def read(texts):
    """{item id: {field: numbers}} from the texts of the three tables: what players' games saw, the newer Forever table, and
    the main one. The newer table replaces or adds, the first one adds."""
    seen, newer, main = texts
    found = {}
    for key, rest in re.findall(r"^\[(\d+)\] = \{'(?:[^'\\\n]|\\.)*',(.*)\},?$", main, re.M):
        fields = re.findall(r'\{[^{}]*\}|[^,{}]+', rest)
        found[int(key)] = {name: numbers(fields[place - 1]) for name, place in PLACES.items() if place <= len(fields)}
    for text in newer, seen:
        for key, body in re.findall(r'^ {8}\[(\d+)\] = \{(.*?)^ {8}\},', text, re.M | re.S):
            item = found.setdefault(int(key), {})
            for name, more, value in re.findall(r'\[itemKeys\.(\w+?)(_add)?\] = (\{[^{}]*\}|\d+)', body):
                item[name] = (item.get(name, []) if more else []) + numbers(value)
    return found


def levels(mobs):
    """The levels of eight mobs in ten, as "35-50": a few far away ones would make the range useless."""
    low, high = (sorted(int(mob[place]) for mob in mobs if mob[place]) for place in (2, 3))
    if not low:
        raise ValueError('Many mobs, and none with a level: QuestieDB has another form now')
    skip = len(low) // 10
    return f'{low[skip]}-{high[-1 - skip]}'


def build(texts, items, mobs, least=0):
    """({item id: line}, the ids of the mobs named in them). items: the ids to look up; mobs: {id: line of Names.lua}.
    Fewer lines than least is an error. A line: the letters of the ways, then the codes of the mobs or the levels of many."""
    found, named = {}, set()
    fields = {key: (line.split('|') + [''] * 6)[:6] for key, line in mobs.items()}
    for key, item in read(texts).items():
        if key not in items:
            continue
        ways = ''.join(letter for name, letter in WAYS.items() if item.get(name))
        if item.get('class') == [QUEST_CLASS]:
            ways += QUEST_ITEM
        drops = {mob for mob in item.get('npcDrops', ()) if mob in fields}
        if len(drops) > MANY:
            ways += levels([fields[mob] for mob in drops])
        else:
            named |= drops
            handy = sorted(drops, key=lambda mob: (not fields[mob][0], RANKS.index(fields[mob][5]), mob))  # nameless last
            ways += ''.join(map(datafile.code, handy))
        if ways:
            found[key] = ways
    if len(found) < least:
        raise ValueError(f'Only {len(found)} sources read: QuestieDB has another form now')
    return found, named
