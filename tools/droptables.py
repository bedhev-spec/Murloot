"""Read the public counts of Forever Drop Tables. The file is outside data: only expected fields and numbers pass."""

import re

import datafile
import web

URL = 'https://raw.githubusercontent.com/valcheffnet/DropTables/HEAD/'
LICENSE = 'CC-BY-SA-4.0'
CONTINENTS = {947, 1414, 1415}  # the map of a place without its own map, such as a new dungeon: says nothing
CREDIT = 'Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables'


def whole(value, least=0, most=10 ** 8):
    if type(value) is not int or not least <= value <= most:
        raise ValueError(f'Expected a whole number from {least} to {most}, got {value!r}')
    return value


def identity(text):
    return whole(int(text), 1, 26 ** 4 - 1)


def plain(name):
    """A name without the signs that mean something in the data files."""
    return re.sub(r'[|\[\]\x00-\x1f\x7f]', '', str(name or ''))[:60].strip()


def read(saved=None):
    """The whole source, from a folder of saved copies or from the internet, with its license checked."""
    source = web.data(URL, 'data/shared.json', saved)
    if source.get('license') != LICENSE or source.get('attribution') != CREDIT or not source.get('imports'):
        raise ValueError('The license, the credit or the notices of Forever Drop Tables changed: read them first')
    whole(source['built'], 1, 10 ** 10)
    return source


def quest_items(saved=None):
    """The ids of the items that Forever Drop Tables leaves out on purpose, the quest items of the game."""
    return {whole(item, 1) for item in web.data(URL, 'data/quest-items.json', saved)['items']}


def mobs(source):
    """{mob id: name, low and high level, map, opened corpses, share of kills with loot, items {item id: drops}}."""
    found = {}
    for key, mob in source['mobs'].items():
        items, kills, lootable, opened = {}, 0, 0, 0
        for bucket in mob['buckets'].values():  # one per group size
            kills += whole(bucket['kills'])
            lootable += whole(bucket['lootable'])
            opened += whole(bucket['opened'])
            for item, count in bucket['items'].items():
                item = identity(item)
                items[item] = items.get(item, 0) + whole(count['drops'], 1)
        if not opened:
            continue  # killed, but nobody saw its loot
        low, high = datafile.levels(whole(mob.get('minLevel') or 0, 0, 100), whole(mob.get('maxLevel') or 0, 0, 100))
        maps = {identity(place): whole(count) for place, count in (mob.get('maps') or {}).items()}
        for place in CONTINENTS:
            maps.pop(place, None)
        found[identity(key)] = {
            'name': str(mob.get('name') or ''), 'low': low, 'high': high,
            'map': max(maps, key=lambda place: (maps[place], -place), default=0),
            'opened': opened, 'share': min(1, lootable / kills) if kills else 1, 'items': items,
        }
    return found
