"""Where an item comes from when nobody has recorded its drop yet: mobs without a chance, and other ways. EG Link comes
first, as seen on WoW Forever. QuestieDB adds what is missing, much of it from the older game. An item of Forever Drop
Tables keeps only the other ways of EG Link. Used by tools/names.py."""

import re

import datafile

MANY = 50  # more mobs than this: none of them stands out, so only their levels are kept
# A letter for each way that is not a mob, the most useful first: a quest gives its reward only once. The same letters are in
# Murloot/Sources.lua.
WAYS = {'vendors': 'v', 'objectDrops': 'o', 'fishing': 'f', 'questRewards': 'r', 'itemDrops': 'c'}
QUEST_ITEM, OLDER = 'q', 'x'
FIELDS = {'npcDrops', *WAYS} - {'fishing'}  # of QuestieDB
# As written in Names.lua: boss, normal, elite, unknown, rare elite, rare. The mob that is easy to find comes before the rare one.
RANKS = '3', '', '1', '?', '2', '4'


def numbers(text):
    return {int(number) for number in re.findall(r'\d+', text)}


def refuse(what):
    raise ValueError(f'QuestieDB has another form now: {what}')


def table(text):
    """{item id: {field: ids}} from the main table, which names the place of each field."""
    places = {name: int(place) for name, place in re.findall(r"^    \['(\w+)'\] = (\d+),", text, re.M)}
    if places.get('name') != 1 or not FIELDS <= places.keys():
        refuse('the fields of the main table')
    found = {}
    for key, rest in re.findall(r"^\[(\d+)\] = \{'(?:[^'\\\n]|\\.)*',(.*)\},?$", text, re.M):
        fields = re.findall(r'\{[^{}]*\}|[^,{}]+', rest)
        found[int(key)] = {name: numbers(fields[places[name] - 2]) for name in FIELDS if places[name] - 2 < len(fields)}
    if len(found) != len(re.findall(r'^\[\d+\] =', text, re.M)):
        refuse('the lines of the main table')
    return found


def correct(found, text):
    """Applies a file of corrections: a field as it is replaces, with _add or _remove it changes. Only what counts for every
    character is read, the first table."""
    body = re.search(r'^    return \{\n(.*?)^    \}', text, re.M | re.S) or refuse('the table of a correction')
    entries = re.findall(r'^ {8}\[(\d+)\] = \{(.*?)^ {8}\},', body[1], re.M | re.S)
    if len(entries) != len(re.findall(r'^\s*\[\d+\] = \{', body[1], re.M)):
        refuse('the lines of a correction')
    for key, lines in entries:
        item, changes = found.setdefault(int(key), {}), {'': {}, '_remove': {}, '_add': {}}
        for name, value in re.findall(r'^\s*\[itemKeys\.(\w+)\] = (.*)', lines, re.M):
            field, change = re.fullmatch(r'(\w+?)(_[a-z]+)?', name).groups('')
            if field in FIELDS:
                if change not in changes or not re.fullmatch(r'(\{[\d,\s]*\}|nil),?\s*(--.*)?', value):
                    refuse(f'{name} of item {key}')
                changes[change][field] = numbers(value.split('--')[0])
        for change, fields in changes.items():
            for field, ids in fields.items():
                old = item.get(field, set())
                item[field] = old | ids if change == '_add' else old - ids if change else ids


def older(texts):
    """What QuestieDB knows. texts: its main table, then its corrections in the order in which it applies them itself."""
    found = table(texts[0])
    for text in texts[1:]:
        correct(found, text)
    return found


def levels(mobs):
    """The levels of eight mobs in ten, as "35-50": a few far away ones would make the range useless."""
    low, high = (sorted(int(mob[place]) for mob in mobs if mob[place]) for place in (2, 3))
    if not low:
        refuse('many mobs, and none with a level')
    skip = len(low) // 10
    return f'{low[skip]}-{high[-1 - skip]}'


def build(old, seen, listed, items, quest_items, mobs, least=0, dropped=()):
    """({item id: line}, the ids of the mobs named in them). old: from QuestieDB; seen: from EG Link; listed: the items whose
    mobs the game server itself named; items: the ids to look up; mobs: {id: line of Names.lua}; dropped: the items of
    Forever Drop Tables. Fewer lines than least is an error. A line: the letters of the ways, then the codes of the mobs or the levels of many."""
    found, named = {}, set()
    fields = {key: (line.split('|') + [''] * 6)[:6] for key, line in mobs.items()}
    for key in items:
        now, before = seen.get(key, {}), old.get(key, {})
        if key in dropped:  # its mobs have a chance; the older data would add 1,800 items, nearly all gear from chests
            now, before = {**now, 'npcDrops': ()}, {}
        ways = ''.join(letter for name, letter in WAYS.items() if now.get(name) or before.get(name))
        first = {mob for mob in now.get('npcDrops', ()) if mob in fields}
        drops = first if key in listed and first else first | {mob for mob in before.get('npcDrops', ()) if mob in fields}
        if key in quest_items:
            ways += QUEST_ITEM
        if drops - first or any(before.get(name) and not now.get(name) for name in WAYS):
            ways += OLDER
        if len(drops) > MANY:
            ways += levels([fields[mob] for mob in drops])
        else:
            named |= drops
            ways += ''.join(datafile.code(mob) for mob in sorted(drops, key=lambda mob: (
                mob not in first, not fields[mob][0], RANKS.index(fields[mob][5]), mob)))  # nameless last
        if ways:
            found[key] = ways
    if len(found) < least:
        refuse(f'only {len(found)} sources')
    return found, named
