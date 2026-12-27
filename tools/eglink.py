"""Read the public data of EG Link: what players looted on WoW Forever, and what the game server said about its quests, mobs
and objects. The files are outside data: only expected fields and numbers pass."""

from concurrent.futures import ThreadPoolExecutor
import re

from droptables import identity, plain, whole
import web

URL = 'https://raw.githubusercontent.com/JIVESCORP/eg-link-output-wowf/%s/'
LICENSE = 'CC BY 4.0'
CREDIT = 'Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.'
LIVE = 'wowf'  # the beta has another name


def read(datasets, saved=None, commit='HEAD'):
    """{dataset: its parts, one per game build, oldest first}."""
    url = URL % commit
    index = web.data(url, 'data/index.json', saved)
    if index.get('license') != LICENSE or index.get('attribution') != CREDIT:
        raise ValueError('The license or the credit of EG Link changed: read them first')
    builds = index['products'][LIVE]
    order = sorted(builds, key=lambda build: [int(part) for part in build.split('.')])
    wanted = {name: [build for build in order if name in builds[build]] for name in datasets}
    for name, parts in wanted.items():
        if not parts:
            raise ValueError(f'EG Link has no {name} now')
    with ThreadPoolExecutor(8) as pool:
        return {name: list(pool.map(lambda build: web.data(url, f'data/{LIVE}/{build}/{name}.json', saved), parts))
                for name, parts in wanted.items()}


def quests(parts):
    """({item id: the quests that ask for it}, the ids of the rewards). No build has all quests; the newest answer wins."""
    needed, rewards = {}, set()
    for key, quest in {key: quest for part in parts for key, quest in part['quests'].items()}.items():
        asked = [goal['objectId'] for goal in quest.get('objectives') or () if goal.get('type') == 'item']
        asked += [drop['itemId'] for drop in quest.get('itemDrops') or ()]
        for item in asked:
            needed.setdefault(whole(item), set()).add(identity(key))
        given = quest.get('rewards') or {}
        rewards |= {whole(item['itemId']) for kind in ('items', 'choices') for item in given.get(kind) or ()}
    return needed, rewards


def corpses(parts):
    """({(mob, in a group, scope): counts}, the ids of the items that only drop on a quest). A scope is '' for a mob without
    a quest of the player, 'quest' for one with any, or the id of one such quest."""
    found, only = {}, set()

    def add(place, windows=0, items=(), looked=0, empty=0):
        counts = found.setdefault(place, {'windows': 0, 'looked': 0, 'empty': 0, 'items': {}})
        counts['windows'] += windows
        counts['looked'] += looked
        counts['empty'] += empty
        for item, drops in items:
            counts['items'][item] = counts['items'].get(item, 0) + drops

    def scopes(entries):
        for key, entry in entries.items():
            mob = re.fullmatch(r'npc:(\d+)(\|quest)?(\|group)?', key)  # not skinning, nor with a talent that gives more
            if mob:
                yield identity(mob[1]), bool(mob[3]), 'quest' if mob[2] else '', entry
                for quest, part in (entry.get('quests') or {}).items():
                    yield identity(mob[1]), bool(mob[3]), identity(quest), part

    for part in parts:
        for *place, entry in scopes(part['sources']):
            items = {identity(item): count for item, count in (entry.get('items') or {}).items()}
            only |= {item for item, count in items.items() if count.get('quest')}
            add(tuple(place), whole(entry.get('windows', 0)), [(item, whole(count['drops'])) for item, count in items.items()])
        for *place, entry in scopes(part.get('kills') or {}):
            deaths, empty, unknown = (whole(entry.get(field, 0)) for field in ('deaths', 'empty', 'unknown'))
            add(tuple(place), looked=max(deaths - unknown, 0), empty=empty)
    return found, only


def drops(parts, needed, known, least=0):
    """{item: (only on a quest, {mob: (drops, corpses, the empty ones too, rough)})} for all but the known items. rough: counted
    on players in a group, or without the quest of the item. Fewer than least items is an error."""
    found, only = corpses(parts)

    def total(mob, group, scopes, item):
        both = [found[mob, group, scope] for scope in scopes if (mob, group, scope) in found]
        return {field: sum(counts[field] for counts in both) for field in ('windows', 'looked', 'empty')} | {
            'drops': sum(counts['items'].get(item, 0) for counts in both)}

    def choices(mob, group, item):
        """The scopes that tell the chance of the item, best first: those of its own quest, or all when it needs none, and
        whether others are in them too. The game does not always say which quest a mob belongs to, or that it belongs to one."""
        if item not in only:
            return [(('', 'quest'), False)]
        own = [((quest,), False) for quest in needed.get(item, ()) if (mob, group, quest) in found]
        return sorted(own, key=lambda choice: -found[mob, group, choice[0][0]]['windows']) + [(('quest',), True), (('',), True)]

    result = {}
    for mob, item in {(place[0], item) for place, counts in found.items() for item in counts['items'] if item not in known}:
        # Alone first: in a group the others can have looted before, and a corpse for them counts as empty.
        for group, scopes, mixed in [(group, *choice) for group in (False, True) for choice in choices(mob, group, item)]:
            best = total(mob, group, scopes, item)
            if best['drops']:
                break
        kills = best
        if group:  # the empty corpses of players who were alone, when there are enough
            alone = [total(mob, False, other, item) for other in (scopes, *([('quest',)] if scopes[0] else []))]
            kills = next((counts for counts in alone if counts['looked'] >= 10), {'looked': 0, 'empty': 0})
        full, opened = kills['looked'] - kills['empty'], best['windows']
        if kills['looked']:
            opened = round(opened * kills['looked'] / full) if full > 0 else opened + kills['looked']
        if opened:
            result.setdefault(item, (item in only, {}))[1][mob] = min(best['drops'], opened), opened, group or mixed
    if len(result) < least:
        raise ValueError(f'Only {len(result)} new items in the counts of EG Link, expected at least {least}')
    return result


def sources(files):
    """{item: {field: ids}} with the fields of tools/sources.py, and the ids of the items whose mobs the server listed."""
    found, listed = {}, set()

    def add(item, field, key):
        key = identity(key) if field == 'npcDrops' else whole(int(key))  # objects have higher ids
        found.setdefault(whole(item, 1), {}).setdefault(field, set()).add(key)

    for part in files['vendors']:
        for key, vendor in part['vendors'].items():
            for entry in vendor.get('entries', {}).values():
                if entry.get('itemId'):
                    add(entry['itemId'], 'vendors', key)
    for name, things, field in (('creature_details.enUS', 'creatures', 'npcDrops'), ('object_details.enUS', 'objects', 'objectDrops')):
        for part in files[name]:
            for key, thing in part[things].items():
                for item in thing.get('questItems') or ():
                    add(item, field, key)
                    if field == 'npcDrops':
                        listed.add(item)
    for part in files['loot']:
        for key, source in part['sources'].items():
            kind, number = re.match(r'(\w+):(\d+)', key).groups()
            field = {'npc': 'npcDrops', 'object': 'objectDrops', 'item': 'itemDrops', 'fishing': 'fishing'}.get(kind)
            if field and not (kind == 'npc' and 'spell:' in key):
                for item in source.get('items') or {}:
                    add(int(item), field, number)
    for item in quests(files['quests.enUS'])[1]:
        add(item, 'questRewards', 0)
    return found, listed


def mobs(parts):
    """{mob id: (name, rank)} as the server says them, the newest answer last."""
    found = {}
    for part in parts:
        for key, mob in part['creatures'].items():
            rank = whole(mob.get('classification', 0), 0, 6)
            found[identity(key)] = plain(mob.get('name')), rank if rank < 5 else 0  # 5 and 6 are weak ones
    return found
