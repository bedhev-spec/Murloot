"""Check tools/drops.py on the counts of tests/sample/data. Its result, tests/sample/Drops.lua, is what the Lua
specs read. After a wanted change of the format: python tests/drops_test.py --write, then read the difference."""

import copy
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / 'tests/sample'
sys.path.insert(0, str(ROOT / 'tools'))
import datafile  # noqa: E402
import drops  # noqa: E402
import droptables  # noqa: E402
import eglink  # noqa: E402

with TemporaryDirectory(prefix='murloot-drops-') as folder:
    folder = Path(folder)
    shutil.copy(SAMPLE / 'Names.lua', folder)
    subprocess.run([sys.executable, str(ROOT / 'tools/drops.py'), '--saved', str(SAMPLE),
                    '--folder', str(folder), '--least', '6'], check=True, stdout=subprocess.DEVNULL)
    if '--write' in sys.argv:
        shutil.copy(folder / 'Drops.lua', SAMPLE)
    text = (folder / 'Drops.lua').read_text(encoding='utf-8')
    notice = (folder / 'LICENSE-DATA').read_bytes().decode('utf-8')  # line breaks as they are
    few = subprocess.run([sys.executable, str(ROOT / 'tools/drops.py'), '--saved', str(SAMPLE),
                          '--folder', str(folder / 'missing')], capture_output=True, text=True)
with TemporaryDirectory(prefix='murloot-drops-') as folder:
    folder = Path(folder)
    shutil.copy(SAMPLE / 'Names.lua', folder)
    shutil.copytree(SAMPLE / 'data', folder / 'data')
    (folder / 'data/shared.json').write_text((SAMPLE / 'data/shared.json').read_text(encoding='utf-8').replace('First line', '\\ud800'), encoding='utf-8')
    bad = subprocess.run([sys.executable, str(ROOT / 'tools/drops.py'), '--saved', str(folder),
                          '--folder', str(folder), '--least', '6'], capture_output=True)
    assert bad.returncode and not (folder / 'Drops.lua').exists()  # never the data without its notice
    (folder / 'data/shared.json').write_bytes((SAMPLE / 'data/shared.json').read_bytes())
    for loot in (folder / 'data/wowf').glob('*/loot.json'):
        loot.write_text('{"sources": {}}', encoding='utf-8')
    bad = subprocess.run([sys.executable, str(ROOT / 'tools/drops.py'), '--saved', str(folder),
                          '--folder', str(folder), '--least', '6'], capture_output=True, text=True)
    assert bad.returncode and 'Only 0 new items' in bad.stderr and not (folder / 'Drops.lua').exists(), bad.stderr
assert few.returncode == 1 and 'Only 6 looted mobs in the source, expected at least 3000' in few.stderr, few.stderr  # half a source is refused before anything
assert text == (SAMPLE / 'Drops.lua').read_text(encoding='utf-8'), 'The result changed. See the top of this file.'

assert '\n    day = "2026-12-26",\n' in text
for needed in (droptables.CREDIT, eglink.CREDIT, 'creativecommons.org/licenses/by/4.0/', 'creativecommons.org/licenses/by-sa/4.0', 'Copyright (c) Sample\nMIT\nFirst line\nSecond line'):
    assert needed in notice, needed

PILLAGER, MINER, BANDIT, GUARD, UNKNOWN, UNNAMED = map(datafile.code, (589, 40, 116, 68, 250000, 250001))
assert datafile.rows(text, 'items') == {
    18: f'{GUARD}1',
    # A quest item, counted by EG Link on its own corpses. The surest mob comes first, the other was looted in a group.
    772: f'q{MINER}12/19{datafile.code(6)}2/3r',
    # Three mobs in three zones, one drop each: a world drop. The kills of all mobs of levels 6 to 15 count,
    # 312 / 0.93 + 412 + 500 with the share of kills that had loot; the guard of level 55 does not.
    # Nor does the drop of the mob without a level.
    873: f'6-15/3/1247;{PILLAGER}1{MINER}1{BANDIT}1{UNNAMED}1',
    # One drop on one corpse is 100%, and still comes last.
    2592: f'{MINER}3{GUARD}1',
    # 10 of 10 is surer than 94 of 312. Both group sizes of the Pillager count together.
    2589: f'{UNKNOWN}10{PILLAGER}94{MINER}40',
    250100: f'{UNNAMED}3',
}, datafile.rows(text, 'items')
assert datafile.rows(text, 'mobs') == {
    40: '412',  # its level and zone are in Names.lua
    68: '1',
    116: '500||8|9|1433',
    589: '312|9300|14|15|1436',  # 372 of 400 kills had loot; the zone where it was seen most
    250000: '10|||||New Mob',  # not in Names.lua: the source's own name, without the signs the game would read
    250001: '3',
}, datafile.rows(text, 'mobs')

# World drops: what must not be one.
MOBS = {key: {'opened': 1000, 'share': 1} for key in range(1, 7)}
PLACE = {1: (10, 12, 1429), 2: (11, 13, 1436), 3: (20, 22, 1433), 4: (21, 22, 1433), 5: (0, 0, 0), 6: (60, 60, 1450)}
assert drops.world([(1, 1), (2, 1), (3, 1)], MOBS, PLACE) == (10, 22, 3, 4000)
MOBS[7], PLACE[7] = {'opened': 1000, 'share': 1}, (8, 9, 1440)
MOBS[8], PLACE[8] = {'opened': 1000, 'share': 1}, (0, 0, 1440)
assert drops.world([(1, 1), (2, 1), (3, 1)], MOBS, PLACE) == (10, 22, 3, 4000)  # not the kills of lower or unknown levels
MOBS[9], PLACE[9], MOBS[10], PLACE[10] = MOBS[8], (0, 0, 1441), MOBS[8], (0, 0, 1442)
assert drops.world([(8, 1), (9, 1), (10, 1)], MOBS, PLACE) is None  # no level at all
assert drops.world([(8, 1), (1, 1), (3, 1)], MOBS, PLACE) == (10, 22, 2, 4000)  # one mob without a level: not its drops
assert drops.world([(8, 1), (9, 1), (1, 1)], MOBS, PLACE) is None  # one drop left to count
EDGE = {41: (9, 10, 1440), 42: (22, 30, 1440)}  # mobs that share only the lowest or the highest level
assert drops.world([(1, 1), (2, 1), (3, 1)], MOBS | dict.fromkeys(EDGE, MOBS[1]), PLACE | EDGE) == (10, 22, 3, 6000)
assert drops.world([(1, 1), (3, 1), (4, 1)], MOBS, PLACE) is None  # two zones
assert drops.world([(1, 1), (2, 1), (5, 1)], MOBS, PLACE) is None  # a zone nobody knows does not count
MORE = {key: {'opened': 1000, 'share': 1} for key in range(11, 34)}  # mobs of these levels that never gave it
MORE_PLACE = {key: (15, 16, 1440) for key in MORE}
assert drops.world([(1, 1), (2, 1), (3, 5)], MOBS | MORE, PLACE | MORE_PLACE) == (10, 22, 7, 27000)
assert drops.world([(1, 1), (2, 1), (3, 60)], MOBS | MORE, PLACE | MORE_PLACE) is None  # one mob stands out
assert drops.world([(1, 30), (2, 30), (3, 30)], MOBS, PLACE) is None  # over 2% of kills
MOBS[3]['opened'] = 1
assert drops.world([(1, 1), (2, 1), (3, 1)], MOBS, PLACE)  # one lucky drop does not stand out
assert abs(drops.lowest(49, 113) - .320) < .001 and abs(drops.lowest(1, 1) - .131) < .001

assert [drops.lucky(*counts) for counts in ((2, 29), (3, 29), (2, 30))] == [True, False, False]


def made(names, others=None, **mobs):
    """The lines of Drops.lua for these mobs; each is (opened, share, low, high, map, {item: drops})."""
    fields = ('opened', 'share', 'low', 'high', 'map', 'items')
    mobs = {int(key[1:]): {'name': '', **dict(zip(fields, mob))} for key, mob in mobs.items()}
    text = '\n'.join(f'    {name} = {value},' for name, value in drops.build(mobs, names, others).items())
    return {field: {key: re.sub('[A-Z]{4}', lambda code: f'<{datafile.number(code[0])}>', line)
                    for key, line in datafile.rows(text, field).items()} for field in ('items', 'mobs')}


NAMES = '    mobs = [[\n\n' + ''.join(f'{datafile.code(key)}{line}\n' for key, line in (
    (1, 'A||5|6|40'), (2, 'B||5|6|12'), (3, 'C||5|6|1'))) + ']],\n'
# Sure before high: 50 of 100 beats 6 of 10. Kills without loot count: 70 of 100 on half of them is 35%.
found = made(NAMES, m1=(10, 1, 0, 0, 0, {9: 6}), m2=(100, 1, 0, 0, 0, {9: 50}), m3=(100, .5, 0, 0, 0, {9: 70}))
assert found['items'] == {9: '<2>50<3>70<1>6'}, found
# Items that only EG Link counted have corpses of their own: the surest mob first.
found = made(NAMES, {10: (False, {1: (1, 1, False), 2: (4, 40, False), 3: (9, 40, True)}), 11: (True, {2: (2, 4, True)})}, m1=(10, 1, 0, 0, 0, {9: 6}))
assert found['items'] == {9: '<1>6', 10: '<3>9/40r<2>4/40<1>1/1', 11: 'q<2>2/4r'}, found
# Never more drops than corpses. A share too small to write is not 0: nothing can be divided by it.
found = made(NAMES, m1=(10, 0, 0, 0, 0, {9: 30}))
assert found == {'items': {9: '<1>10'}, 'mobs': {1: '10|1'}}, found
# The level where it was killed counts before the one in Names.lua.
found = made(NAMES, m1=(1000, 1, 7, 8, 0, {9: 1}), m2=(1000, 1, 0, 0, 0, {9: 1}), m3=(1000, 1, 0, 0, 0, {9: 1}))
assert found['items'][9].startswith('5-8/3/3000;'), found
# Westfall is one zone, as game area 40 or as map 1436.
found = made(NAMES, m1=(1000, 1, 0, 0, 0, {9: 1}), m2=(1000, 1, 0, 0, 1436, {9: 1}), m3=(1000, 1, 0, 0, 0, {9: 1}))
assert found['items'] == {9: '<1>1<2>1<3>1'}, found

# The source is outside data. Whatever looks wrong stops the build.
good = json.loads((SAMPLE / 'data/shared.json').read_text(encoding='utf-8'))
assert len(droptables.mobs(good)) == 6  # the Kobold Vermin was never looted
odd = copy.deepcopy(good)
odd['mobs']['40'].update(minLevel=7, maxLevel=6)
odd['mobs']['40']['buckets']['1']['lootable'] = 500  # more than kills
assert [droptables.mobs(odd)[40][field] for field in ('low', 'high', 'share')] == [0, 0, 1]


def damaged(change):
    source = copy.deepcopy(good)
    change(source, source['mobs']['40']['buckets']['1'])
    return source


for change in (
        lambda source, bucket: source.update(license='MIT'),
        lambda source, bucket: source.update(attribution='x\rprint(1)'),
        lambda source, bucket: source.update(imports=[]),
        lambda source, bucket: source.update(built='today'),
        lambda source, bucket: bucket.update(opened='400'),
        lambda source, bucket: bucket.update(kills=-1),
        lambda source, bucket: bucket.update(lootable=1.5),
        lambda source, bucket: bucket.update(opened=True),
        lambda source, bucket: bucket['items'].update({'2589': {'drops': 0}}),
        lambda source, bucket: bucket['items'].update({'999999999': {'drops': 1}}),
        lambda source, bucket: bucket['items'].update({'x]]': {'drops': 1}}),
        lambda source, bucket: bucket.pop('items'),
        lambda source, bucket: source['mobs']['40'].update(maxLevel=1000),
        lambda source, bucket: source['mobs']['40'].update(maps={'-1': 3})):
    with TemporaryDirectory(prefix='murloot-drops-') as folder:
        path = Path(folder) / 'data/shared.json'
        path.parent.mkdir()
        path.write_text(json.dumps(damaged(change)), encoding='utf-8')
        try:
            droptables.mobs(droptables.read(Path(folder)))
        except (ValueError, KeyError, TypeError):
            continue
    raise AssertionError('Accepted damaged data')
print('Drops: sample as expected')
