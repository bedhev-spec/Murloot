"""Check tools/drops.py on the counts of tests/sample/shared.json. Its result, tests/sample/Drops.lua, is what the Lua
specs read. After a wanted change of the format: python tests/drops_test.py --write, then read the difference."""

import copy
import json
from pathlib import Path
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

with TemporaryDirectory(prefix='murloot-drops-') as folder:
    folder = Path(folder)
    shutil.copy(SAMPLE / 'Names.lua', folder)
    subprocess.run([sys.executable, str(ROOT / 'tools/drops.py'), '--source', str(SAMPLE / 'shared.json'),
                    '--folder', str(folder)], check=True, stdout=subprocess.DEVNULL)
    if '--write' in sys.argv:
        shutil.copy(folder / 'Drops.lua', SAMPLE)
    text = (folder / 'Drops.lua').read_text(encoding='utf-8')
    notice = (folder / 'LICENSE-DATA').read_text(encoding='utf-8')
assert text == (SAMPLE / 'Drops.lua').read_text(encoding='utf-8'), 'The result changed. See the top of this file.'

assert '\n    day = "2026-12-26",\n' in text
for needed in (droptables.CREDIT, 'creativecommons.org/licenses/by-sa/4.0', 'Copyright (c) Sample\nMIT\nFirst line\nSecond line'):
    assert needed in notice, needed

PILLAGER, MINER, BANDIT, GUARD, UNKNOWN, UNNAMED = map(datafile.code, (589, 40, 116, 68, 250000, 250001))
assert datafile.rows(text, 'items') == {
    18: f'{GUARD}1',
    # Three mobs in three zones, one drop each: a world drop. The kills of all mobs of levels 6 to 15 count,
    # 312 / 0.93 + 412 + 500 with the share of kills that had loot; the guard of level 55 does not.
    873: f'6-15/1247;{PILLAGER}1{MINER}1{BANDIT}1',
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
assert drops.world([(1, 1), (2, 1), (3, 1)], MOBS, PLACE) == (10, 22, 4000)
assert drops.world([(1, 2), (2, 2)], MOBS, PLACE) is None  # two mobs
assert drops.world([(1, 1), (3, 1), (4, 1)], MOBS, PLACE) is None  # two zones
assert drops.world([(1, 1), (2, 1), (5, 1)], MOBS, PLACE) is None  # a zone nobody knows does not count
MORE = {key: {'opened': 1000, 'share': 1} for key in range(7, 30)}  # mobs of these levels that never gave it
MORE_PLACE = {key: (15, 16, 1440) for key in MORE}
assert drops.world([(1, 1), (2, 1), (3, 5)], MOBS | MORE, PLACE | MORE_PLACE) == (10, 22, 27000)
assert drops.world([(1, 1), (2, 1), (3, 60)], MOBS | MORE, PLACE | MORE_PLACE) is None  # one mob stands out
assert drops.world([(1, 30), (2, 30), (3, 30)], MOBS, PLACE) is None  # over 2% of kills
MOBS[3]['opened'] = 1
assert drops.world([(1, 1), (2, 1), (3, 1)], MOBS, PLACE)  # one lucky drop does not stand out
assert abs(drops.lowest(49, 113) - .320) < .001 and abs(drops.lowest(1, 1) - .131) < .001

# The source is outside data. Whatever looks wrong stops the build.
good = json.loads((SAMPLE / 'shared.json').read_text(encoding='utf-8'))
assert len(droptables.mobs(good)) == 6  # the Kobold Vermin was never looted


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
        path = Path(folder) / 'shared.json'
        path.write_text(json.dumps(damaged(change)), encoding='utf-8')
        try:
            droptables.mobs(droptables.read(path))
        except (ValueError, KeyError, TypeError):
            continue
    raise AssertionError('Accepted damaged data')
print('Drops: sample as expected')
