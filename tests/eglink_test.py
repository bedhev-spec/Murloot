"""Check tools/eglink.py on the files of tests/sample/data and on small counts."""

import copy
import gzip
from http.client import HTTPException
import json
from pathlib import Path
import shutil
import socket
import sys
from tempfile import TemporaryDirectory
import threading

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / 'tests/sample'
sys.path.insert(0, str(ROOT / 'tools'))
import droptables  # noqa: E402
import eglink  # noqa: E402
import web  # noqa: E402

files = eglink.read(('loot', 'quests.enUS'), SAMPLE)
assert [len(part['sources']) for part in files['loot']] == [2, 5]  # build 9 before build 10, and nothing of the beta
assert [len(part['quests']) for part in files['quests.enUS']] == [2, 1]
needed, rewards = eglink.quests(files['quests.enUS'])
assert needed == {772: {60}, 19: {62}} and rewards == {2581, 2589}
assert eglink.quests([{'quests': {'1': {'itemDrops': [{'itemId': 5}]}, '2': {'itemDrops': [{'itemId': 5}]}}},
                      {'quests': {'2': {'rewards': {'items': [{'itemId': 6}]}}}}]) == ({5: {1}}, {6})  # the newest answer wins
# Quest 60 asks for the item: 12 drops on 15 looted corpses of it. 4 of the 20 dead mobs had nothing, so they stand for 19 corpses.
# The other mob was only looted in a group, and the game did not say for which quest.
assert eglink.drops(files['loot'], needed, {2589}) == {772: (True, {40: (12, 19, False), 6: (2, 3, True)})}
assert droptables.quest_items(SAMPLE) == {19, 772, 40000}

# Every kind of source, and the list of the game server.
found, listed = eglink.sources({
    **files, 'vendors': [{'vendors': {'54': {'entries': {'item:7077': {'itemId': 7077}, 'currency:3': {'currencyId': 3}}}, '55': {}}}],
    'creature_details.enUS': [{'creatures': {'40': {'questItems': [772]}, '41': {}}}, {'creatures': {'589': {'questItems': [772]}}}],
    'object_details.enUS': [{'objects': {'554626': {'questItems': [3685]}}}]})
assert listed == {772}
assert found == {
    772: {'npcDrops': {6, 40, 589}}, 2589: {'npcDrops': {40}, 'questRewards': {0}}, 7077: {'vendors': {54}}, 3685: {'objectDrops': {554626}},
    2581: {'objectDrops': {900000}, 'questRewards': {0}}, 2996: {'fishing': {1429}}, 19: {'itemDrops': {2406}},
}, found  # skinning is no drop
assert eglink.mobs([{'creatures': {'1': {'name': 'Old', 'classification': 1}, '2': {'name': 'Boar', 'classification': 6}}},
                    {'creatures': {'1': {'name': 'N|ew[[ '}, '3': {'classification': 4}}}]) == {1: ('New', 0), 2: ('Boar', 0), 3: ('', 4)}


def counted(sources, kills=None, needed=None, only=False):
    """What item 9 gives for these counts, each (windows, drops) or (deaths, empty, unknown); "|quest/7" is one quest."""
    part = {'sources': {}, 'kills': {}}
    for field, entries in ('sources', sources), ('kills', kills or {}):
        for key, counts in entries.items():
            key, _, quest = key.partition('/')
            entry = part[field].setdefault(f'npc:1{key}', {})
            if quest:
                entry = entry.setdefault('quests', {}).setdefault(quest, {})
            if field == 'kills':
                entry.update(zip(('deaths', 'empty', 'unknown'), counts))
            else:
                entry.update(windows=counts[0], items={'9': {'drops': counts[1], **({'quest': True} if '|quest' in key or only else {})}} if counts[1] else {})
    return eglink.drops([part], {9: needed or set()}, set()).get(9)


# No quest needed: all corpses count, with and without a quest of the player.
assert counted({'': (10, 4)}, {'': (20, 10, 0)}) == (False, {1: (4, 20, False)})
assert counted({'': (10, 4)}, {'': (20, 5, 10)}) == (False, {1: (4, 20, False)})  # the game said nothing about 10 of them
assert counted({'': (10, 4)}) == (False, {1: (4, 10, False)})
assert counted({'': (3, 1)}, {'': (2, 2, 0)}) == (False, {1: (1, 5, False)})  # looted, though all seemed empty
# On a quest: the mob without the quest says nothing, nor does another quest.
assert counted({'': (50, 0), '|quest': (30, 6), '|quest/7': (10, 6), '|quest/8': (30, 6)}, needed={7}) == (True, {1: (6, 10, False)})
assert counted({'|quest': (30, 6), '|quest/7': (10, 6), '|quest/8': (20, 6)}, needed={7, 8}) == (True, {1: (6, 20, False)})
assert counted({'|quest': (30, 6), '|quest/7': (10, 0), '|quest/8': (20, 6)}, needed={7}) == (True, {1: (6, 30, True)})
assert counted({'': (6, 3), '|quest': (4, 0)}, only=True) == (True, {1: (3, 6, True)})  # the game did not say that it was of a quest
# In a group: only when nobody found it alone, with the empty corpses of those who were alone when there are enough.
assert counted({'|quest': (10, 1), '|quest|group': (10, 9)}) == (True, {1: (1, 10, True)})
assert counted({'|quest': (10, 0), '|quest|group': (10, 9)}, {'|quest': (20, 10, 0), '|quest|group': (99, 98, 0)}) == (True, {1: (9, 20, True)})
assert counted({'|quest|group': (10, 9)}, {'|quest': (9, 5, 0)}) == (True, {1: (9, 10, True)})
assert counted({'|quest|group/7': (10, 9), '|quest|group': (30, 9)}, {'|quest': (40, 30, 0), '|quest/7': (20, 10, 0)}, {7}) == (True, {1: (9, 20, True)})
assert counted({'|quest|group/7': (10, 9), '|quest|group': (30, 9)}, {'|quest': (40, 30, 0), '|quest/7': (9, 0, 0)}, {7}) == (True, {1: (9, 40, True)})
assert counted({'|group': (10, 9)}, {'': (5, 0, 0), '|quest': (5, 5, 0)}) == (False, {1: (9, 20, True)})
assert counted({'|group': (10, 9)}, {'|quest': (40, 30, 0)}, only=True) == (True, {1: (9, 10, True)})
assert counted({'': (2, 5)}) == (False, {1: (2, 2, False)})  # never more drops than corpses
assert counted({'': (2, 0)}) is None and counted({'': (0, 1)}) is None  # a drop without a corpse gives no chance
assert counted({'': (10, 4), '|luremaster:2': (90, 90), '|spell:921': (90, 90)}) == (False, {1: (4, 10, False)})  # a talent gives more
assert counted({'': (50, 1), '|quest': (4, 2)}, only=True) == (True, {1: (2, 4, True)})

for least in 1, 2:
    try:
        assert len(eglink.drops(files['loot'], needed, {2589}, least)) == least == 1
    except ValueError:
        assert least == 2

# Outside data: whatever looks wrong stops the build.
good = files['loot'][0]
for change in (lambda part: part['sources']['npc:40|quest'].update(windows='12'),
               lambda part: part['sources']['npc:40|quest']['items'].update({'772': {'drops': -1}}),
               lambda part: part['sources']['npc:40|quest']['items'].update({'x]]': {'drops': 1}}),
               lambda part: part['kills']['npc:40|quest'].update(deaths=1.5),
               lambda part: part['sources'].update({'npc:99999999': {'windows': 1}}),
               lambda part: part.pop('sources')):
    part = copy.deepcopy(good)
    change(part)
    try:
        eglink.drops([part], needed, set())
    except (ValueError, KeyError):
        continue
    raise AssertionError('Accepted damaged data')
with TemporaryDirectory(prefix='murloot-eglink-') as folder:
    folder = Path(folder)
    shutil.copytree(SAMPLE / 'data', folder / 'data')
    for wrong in '["19"]', '[0]', '[1.5]':
        (folder / 'data/quest-items.json').write_text(f'{{"items": {wrong}}}', encoding='utf-8')
        try:
            droptables.quest_items(folder)
        except ValueError:
            continue
        raise AssertionError('Accepted a damaged list')
    index = json.loads((folder / 'data/index.json').read_text(encoding='utf-8'))
    for wrong in {**index, 'license': 'CC BY-NC 4.0'}, {**index, 'attribution': 'x'}, {**index, 'products': {'wowf': {}}}:
        (folder / 'data/index.json').write_text(json.dumps(wrong), encoding='utf-8')
        try:
            eglink.read(('loot',), folder)
        except ValueError:
            continue
        raise AssertionError('Accepted another license or no data')


def download(body, size, *headers):
    """What web.text makes of an answer that promises size bytes."""
    def answer():
        client, _ = server.accept()
        with client:
            assert b'Accept-Encoding: gzip' in client.recv(9999)
            client.sendall('\r\n'.join(('HTTP/1.1 200 OK', f'Content-Length: {size}', *headers, '', '')).encode() + body)

    with socket.create_server(('127.0.0.1', 0)) as server:
        threading.Thread(target=answer, daemon=True).start()
        return web.text(f'http://127.0.0.1:{server.getsockname()[1]}/')


PACKED, SAYS = gzip.compress('épée'.encode()), 'Content-Encoding: gzip'
assert download('épée'.encode(), 6) == download(PACKED, len(PACKED), SAYS) == 'épée'
for short in (b'x' * 50, 100), (PACKED[:-9], len(PACKED), SAYS), (PACKED[:-9], len(PACKED) - 9, SAYS):
    try:
        download(*short)
    except (HTTPException, EOFError):
        continue
    raise AssertionError('Accepted a download that was cut short')
print('EG Link: sample as expected')
