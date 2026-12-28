"""Check tools/names.py on a small sample. The results, tests/sample/Names.lua and Sources.lua, are
what the Lua specs read.
After a wanted change of the format: python tests/names_test.py --write, then read the difference."""

from pathlib import Path
import re
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / 'tests/sample'
sys.path.insert(0, str(ROOT / 'tools'))
import datafile  # noqa: E402
import names  # noqa: E402
import sources  # noqa: E402

KEYS = '''QuestieDB.itemKeys = {
    ['name'] = 1, -- string
    ['npcDrops'] = 2,
    ['objectDrops'] = 3,
    ['itemDrops'] = 4,
    ['startQuest'] = 5,
    ['questRewards'] = 6,
    ['vendors'] = 14,
}
'''
TEXTS = {
    'items': ['''[2589] = {
            [itemKeys.name] = "Old Name", -- a later file wins
        },
        [40000] = { -- Orb of Noh'Orahil
            [itemKeys.name] = "Orb of Noh'Orahil",
            [itemKeys.class] = 12,
        },''', '''
[17] = {'Test Item',{},{}},
[18] = {'Old Test |Boot',{},{}},
[19] = {'Old Key',{40,589},{},{},nil,nil,0,0,1,0,nil,12,0,nil,nil},
[772] = {'Large Candle',{},{}},
[873] = {'Staff of Jordan',{1,2},{}},
[2406] = {'Pattern: Fine Leather Boots',{6,40,116,589,250000,250005},{},{},nil,nil,0,0,1,0,nil,9,0,nil,nil},
[2581] = {'Heavy Linen Bandage',{},{}},
[2589] = {'Linen Cloth',{589},{}},
[2592] = {'Wool Cloth',{},{}},
[2996] = {'Bolt of Linen Cloth',{},{}},
[3685] = {'Raptor Egg',nil,{180},{5},nil,{7788},0,0,1,0,nil,12,0,nil,nil},
[4306] = {'Silk  Cloth',{},{}},
[7077] = {'Heart of Fire',{9},nil,nil,nil,nil,0,0,1,0,nil,7,0,{54},nil},
[19019] = {'Thunderfury, Blessed Blade of the Windseeker',nil,nil,nil,nil,{7787},0,0,1,0,nil,2,0,nil,nil},
[40001] = {'The \\'Good\\' Book',{6},{},{}},
[40002] = {'The Butcher',{},{}},
'''],
    'sources': [KEYS + '''
[19] = {'Old Key',{6},{},{},nil,nil,0,0,1,0,nil,12,0,nil,nil},
[873] = {'Staff of Jordan',{1,2},{180}},
[2406] = {'Pattern: Fine Leather Boots',{6,40,116,589,250000,250005},{},{},nil,nil,0,0,1,0,nil,9,0,nil,nil},
[3685] = {'Raptor Egg',nil,{180},{5},nil,{7788},0,0,1,0,nil,12,0,nil,nil},
[7077] = {'Heart of Fire',{9},nil,nil,nil,nil,0,0,1,0,nil,7,0,{54},nil},
[40001] = {'The \\'Good\\' Book',{6},{},{}},
''', '''    return {
        [40001] = { -- The Good Book
            [itemKeys.npcDrops] = {}, -- was {6}
            [itemKeys.startQuest] = 5,
        },
    }
    return {
        [7077] = {
            [itemKeys.npcDrops] = {}, -- only for one faction
        },
    }
''', '''    return {
        [40002] = {
            [itemKeys.npcDrops_add] = {250000,116,54,250003,9,77777}, -- nothing is known of the last one
            [itemKeys.objectDrops_add] = {5},
        },
        [99998] = {
            [itemKeys.npcDrops_add] = {40}, -- an item without a name
        },
    }
''', '''    return {
        [40001] = {
            [itemKeys.vendors_add] = {54},
        },
    }
'''],
    'itemsFr': ['''[873] = "Bâton de Jordan",
[772] = "Grande bougie",
[2406] = "Patron\u00a0: Bottes en cuir fin",
[2581] = "Bandage épais en lin",
[2589] = "Étoffe de lin",
[2592] = "Etoffe de laine",
[2996] = "Rouleau d’étoffe de lin",
[3685] = "Œuf de raptor",
[4306] = "Étoffe de soie",
[7077] = "Cœur de feu",
[19019] = "Lame-tonnerre, épée bénie du Cherchevent",
[99999] = "Objet sans nom anglais",
'''],
    'mobs': ['''[250002] = {
            [npcKeys.name] = "Seen By Nobody",
        },
        [250003] = {
            [npcKeys.name] = "Looted Newcomer",
        },
        [250004] = {
            [npcKeys.name] = "Whole Newcomer",
            [npcKeys.minLevel] = 1,
            [npcKeys.maxLevel] = 61,
            [npcKeys.rank] = 1,
        },''', '''
        [8] = { -- Late Level
            [npcKeys.minLevel] = 20,
            [npcKeys.maxLevel] = 21,
            [npcKeys.spawns] = {
                [zoneIDs.THE_BARROW_DEEPS] = {{1.0,2.0}},
            },
            [npcKeys.zoneID] = zoneIDs.THE_BARROW_DEEPS,
            [npcKeys.rank] = npcRanks.BOSS,
        },
        [589] = {
            [npcKeys.minLevel] = 1,
            [npcKeys.maxLevel] = 2,
            [npcKeys.zoneID] = zoneIDs.THE_BARROW_DEEPS,
            [npcKeys.rank] = npcRanks.BOSS,
        },
        [250004] = {
            [npcKeys.minLevel] = 60,
            [npcKeys.zoneID] = zoneIDs.THE_BARROW_DEEPS,
            [npcKeys.rank] = npcRanks.RARE_ELITE,
        },
        [250005] = {
            [npcKeys.name] = "No Real Level",
            [npcKeys.minLevel] = 9999,
            [npcKeys.maxLevel] = 9999,
            [npcKeys.zoneID] = 16871,
        },
        [5] = { -- has no name in the main table either
            [npcKeys.zoneID] = 16871,
        },
        [250000] = { -- without a name, but looted
            [npcKeys.zoneID] = 16871,
        },
        [250007] = {
            [npcKeys.zoneID] = 16871,
        },''', '''
[5] = {'',1,1,3,3,0,nil,nil,0,nil,nil,26,nil,nil,0},
[7] = {'Half Level',1,1,3,0,0,{[12]={{1.0,2.0}}},{},12,nil,nil,26,nil,nil,0},
[8] = {'Late Level',1,1,0,0,0,nil,{},0,nil,nil,26,nil,nil,0},
[643] = {'Sneed',2420,2420,20,20,1,nil,nil,0,nil,nil,17,nil,"Lumbermaster",0},
[9] = {'Shadowforge Guard',1,1,50,51,3,nil,{},1585,nil,nil,26,nil,nil,0},
[6] = {'Kobold Vermin',42,55,1,2,0,{[12]={{47.4,41.7}}},{},12,nil,nil,25,nil,nil,0},
[40] = {'Kobold Miner',120,137,6,7,0,{[12]={{61.1,49.6},{61.5,47.5}}},{},12,nil,nil,26,nil,nil,0},
[54] = {'Corina Steele',500,500,10,10,0,{[12]={{41.5,65.9}}},{},12,nil,nil,12,'A',nil,0},
[68] = {'Stormwind, City {Guard}',3000,3000,55,55,2,{[1519]={{1.0,2.0}}},{},1519,nil,nil,11,'A',nil,0},
[116] = {'Defias Bandit',176,198,7,10,4,{[12]={{24.4,75.2}}},{},12,nil,nil,17,nil,nil,0},
[589] = {'Defias Pillager',263,285,14,15,1,{[40]={{29.2,51.0},{28.8,49.5}}},{},40,nil,nil,17,nil,nil,0},
'''],
    'mobsFr': ['''[40] = {"Mineur kobold",nil},
[116] = {"Defias Bandit",nil},
[589] = {"Pilleur défias",nil},
'''],
    'zones': ['''  -- Dungeons
  THE_BARROW_DEEPS = 16871, -- new in Forever
'''],
}
sources.MANY = 5
SEEN = {772: {'npcDrops': {6, 40, 589}}, 19: {'npcDrops': {40, 589, 643, 88888}}, 7077: {'vendors': {54}}, 19019: {'questRewards': {0}},
        18: {'npcDrops': {6}, 'vendors': {54}}, 2589: {'npcDrops': {6}}, 99998: {'vendors': {54}}}
fields = names.build(TEXTS, {589, 40, 116, 68, 250000, 250003, 250004, 250005}, {2589, 873, 18}, SEEN, {19, 772}, {19, 772, 3685, 40000}, {})

with TemporaryDirectory(prefix='murloot-names-') as folder:
    made = []
    for name, data in zip(('Names', 'Sources'), fields):
        path = (SAMPLE if '--write' in sys.argv else Path(folder)) / f'{name}.lua'
        datafile.write(path, ('Sample made by tests/names_test.py.',), f'Murloot{name}', data)
        made.append(path.read_text(encoding='utf-8'))
        assert made[-1] == (SAMPLE / f'{name}.lua').read_text(encoding='utf-8'), 'The result changed. See the top of this file.'

items, mobs = datafile.rows(made[0], 'items'), datafile.rows(made[0], 'mobs')
assert items == {
    18: "old test boot|||",  # a developer's word, but a mob dropped it; Test Item is left out
    19: 'old key|||',
    772: 'large candle|grande bougie||',
    873: 'staff of jordan|baton de jordan||Bâton de Jordan',
    2406: 'pattern: fine leather boots|patron : bottes en cuir fin||Patron\u00a0: Bottes en cuir fin',
    2581: 'heavy linen bandage|bandage epais en lin||Bandage épais en lin',
    2589: 'linen cloth|etoffe de lin||Étoffe de lin',
    2592: 'wool cloth|etoffe de laine||',
    2996: "bolt of linen cloth|rouleau d'etoffe de lin||Rouleau d’étoffe de lin",
    3685: 'raptor egg|oeuf de raptor||Œuf de raptor',
    4306: 'silk cloth|etoffe de soie||Étoffe de soie',
    7077: 'heart of fire|coeur de feu||Cœur de feu',
    19019: 'thunderfury, blessed blade of the windseeker|lame-tonnerre, epee benie du cherchevent||Lame-tonnerre, épée bénie du Cherchevent',
    40000: "orb of noh'orahil||Orb of Noh'Orahil|",
    40001: "the 'good' book||The 'Good' Book|",
    40002: 'the butcher|||',
}, items
assert mobs == {
    6: 'Kobold Vermin||1|2|12',  # never looted, but hostile to everybody
    7: 'Half Level||||12',
    8: 'Late Level||20|21|16871',  # the main table knows its rank, normal, but no level and no zone
    9: 'Shadowforge Guard||50|51|1584|3',  # that city is inside Blackrock Depths
    40: 'Kobold Miner|Mineur kobold|6|7|12',
    54: 'Corina Steele||10|10|12',  # friendly and never looted, but a source of an item without a drop
    68: 'Stormwind, City {Guard}||55|55|1519|2',  # friendly, but looted; its name holds the signs of a table
    116: 'Defias Bandit||7|10|12|4',  # the same name in French
    589: 'Defias Pillager|Pilleur défias|14|15|40|1',  # the main table wins
    250000: '||||16871|?',  # looted, and no file names it
    643: 'Sneed||20|20|1581|1',  # comes out of the Shredder: no table has his place
    250003: 'Looted Newcomer|||||?',  # nothing known but its name
    250004: 'Whole Newcomer||60|61|16871|2',  # a later file wins, field by field
    250005: 'No Real Level||||16871|?',
}, mobs

# The game server knows the rank, and the name of a mob that no table has.
assert names.mob_line(8, 'Late Level', '', (20, 21, 1, 0, True), {}, ('Other', 4)) == 'Late Level||20|21|1|4'
assert names.mob_line(8, 'Late Level', '', None, {'rank': 3}, ('', 0)) == 'Late Level'
_, more = names.build(TEXTS, {40}, set(), {40000: {'npcDrops': {300000}}}, set(), set(), {300000: ('Server Mob', 1), 300001: ('Not Named', 0)})
assert re.findall(r'[A-Z]{4}q?x?(?:%s)' % datafile.code(300000), more['items']) == [datafile.code(40000) + datafile.code(300000)]
assert '\n' + datafile.code(8) + 'Late Level|' in names.build(TEXTS, {8}, set(), {}, set(), set(), {8: ('Other', 4)})[0]['mobs']
assert not any('generated' in path for path in names.FILES['sources'])  # made from the pages of a website: never a source
made_mobs = names.build(TEXTS, {40}, set(), {40000: {'npcDrops': {300000}}}, set(), set(), {300000: ('Server Mob', 1), 300001: ('Not Named', 0)})[0]['mobs']
assert f'{datafile.code(300000)}Server Mob|||||1\n' in made_mobs and 'Not Named' not in made_mobs

# Each way once, "x" when a part is only in the older data, then the mobs.
def coded(ways, *ids):
    return ways + ''.join(map(datafile.code, ids))


assert datafile.rows(made[1], 'items') == {  # 18, 873 and 2589 have a recorded drop
    18: 'v',
    19: coded('q', 40, 589, 643),
    772: coded('q', 6, 40, 589),
    2406: 'x1-15',  # too many mobs: their levels, and two of them have none
    3685: 'orcqx',
    7077: coded('vx', 9),
    19019: 'r',
    40000: 'q',
    40001: 'vx',
    40002: coded('ox', 9, 54, 250003, 116, 250000),  # boss, normal, unknown rank, rare, without a name
}, made[1]


def line(old, seen, listed=(), quest_items=(), dropped=()):
    """The line of item 1, for the mobs 1 (normal), 2 (boss) and 3 (elite)."""
    mobs = {1: 'A', 2: 'B|||||3', 3: 'C|||||1'}
    return sources.build({1: old}, {1: seen}, listed, {1}, quest_items, mobs, dropped=dropped)[0].get(1)


assert line({'npcDrops': {2, 3}}, {'npcDrops': {1}}) == coded('x', 1, 2, 3)  # first what players saw
assert line({'npcDrops': {2, 3}}, {'npcDrops': {1}}, listed={1}) == coded('', 1)  # the server's list is whole
assert line({'npcDrops': {2, 3}}, {'npcDrops': {9}}, listed={1}) == coded('x', 2, 3)  # nothing is known of its mob
assert line({'npcDrops': {1}, 'vendors': {4}}, {'npcDrops': {1}, 'vendors': {5}}) == coded('v', 1)
assert line({'vendors': set(), 'questRewards': {4}}, {'vendors': {5}}) == 'vrx'
assert line({'npcDrops': {1}}, {'fishing': {1429}}) == coded('fx', 1)
ranked = {mob: f'{mob}|||||{rank}' for mob, rank in enumerate(('4', '2', '?', '1', '', '3'), 1)}
for order in (6, 5), (5, 4, 3, 2, 1):  # boss, normal, elite, unknown, rare elite, rare
    assert sources.build({}, {1: {'npcDrops': {*order}}}, (), {1}, (), ranked)[0] == {1: coded('', *order)}
assert line({}, {}, quest_items={1}) == 'q' and line({}, {}) is None
# With a recorded drop: no mobs, and nothing of the older data.
assert line({'questRewards': {4}, 'npcDrops': {2}}, {'npcDrops': {1}, 'vendors': {5}, 'itemDrops': {6}}, dropped={1}) == 'vc'
assert line({'objectDrops': {4}}, {'npcDrops': {1}}, listed={1}, dropped={1}) is None

# The corrections of QuestieDB: a field alone replaces, the others change it, and both can stand in one entry.
found = {1: {'npcDrops': {1, 2}, 'vendors': {7}}}
sources.correct(found, '''    return {
        [1] = {
            [itemKeys.npcDrops_add] = {3,4},
            [itemKeys.npcDrops_remove] = {1,3,9}, -- first
            [itemKeys.vendors] = nil,
            [itemKeys.name] = "Any {1} text",
        },
        [2] = {
            [itemKeys.objectDrops_add] = {5}, -- not {6}
        },
        [3] = {
            [itemKeys.vendors_remove] = {8},
            [itemKeys.vendors] = {7,8},
        },
    }
''')
assert found == {1: {'npcDrops': {2, 3, 4}, 'vendors': set()}, 2: {'objectDrops': {5}}, 3: {'vendors': {7}}}, found
# Another place of a field in the main table is followed.
moved = KEYS.replace("['vendors'] = 14", "['vendors'] = 15") + "[7] = {'A',{1},nil,nil,nil,nil,0,0,1,0,nil,7,0,{8},{54},nil},\n"
assert sources.table(moved)[7]['vendors'] == {54}

ENTRY = '    return {\n        [1] = {\n            [itemKeys.npcDrops] = {1},\n        },\n    }\n'
sources.correct({}, ENTRY)
for change in (('_KEY', ''), ('        [1]', '      [1]'), ('npcDrops]', 'npcDrops_swap]'), ('{1}', '{1,'), ('{1}', '{first}'), ('{1}', '{1} or others'),
               ('{1}', 'others'), ('    return', '  return')):
    try:
        sources.correct({}, ENTRY.replace(*change) if change[1] or change[0] != '_KEY' else 'return {}')
    except ValueError:
        continue
    raise AssertionError(f'Accepted {change}')
for text in (KEYS.replace("['vendors'] = 14", "['sellers'] = 14"), KEYS.replace("['name'] = 1", "['name'] = 2"), '',
             KEYS + '[7] = {"Other quotes",{1}},\n'):
    try:
        sources.table(text)
    except ValueError:
        continue
    raise AssertionError(f'Accepted {text}')

# A few far away levels do not stretch the range of many mobs.
assert sources.levels([('', '', str(level), str(level + 1)) for level in (1, *range(20, 37), 60)]) == '20-37'

for names_only in (lambda: sources.levels([('', '', '', '')]), lambda: sources.build({}, {1: {'vendors': {5}}}, (), {1}, (), {}, 2),
                   # Enough mobs in both tables, but only five items with a source.
                   lambda: names.build(TEXTS, set(), {19, 873}, {}, set(), set(), {}, 6)):
    try:
        names_only()
    except ValueError as error:
        assert 'QuestieDB has another form now' in str(error)
        continue
    raise AssertionError('Accepted too little')

# Another form of a source stops the build, and so does a line with a table that never closes.
fewer = {**TEXTS, 'mobs': TEXTS['mobs'][:2] + [TEXTS['mobs'][2].replace('\n[', '\n [')]}
for texts, least in ((fewer, 1), (TEXTS, 9), ({**TEXTS, 'mobs': TEXTS['mobs'][:2] + ["\n[7] = {'Open',1,1,3,{,0},\n"]}, 0)):
    try:
        names.build(texts, set(), set(), SEEN, set(), set(), {}, least)
    except (ValueError, IndexError):
        continue
    raise AssertionError('Accepted another form')
names.build(TEXTS, set(), set(), SEEN, set(), {40000}, {}, 5)

assert [datafile.levels(*pair) for pair in ((1, 2), (5, 5), (0, 5), (5, 0), (6, 5), (99, 99), (60, 100))] == [
    (1, 2), (5, 5), (0, 0), (0, 0), (0, 0), (99, 99), (0, 0)]

# Codes sort like numbers, and nothing that could end the Lua text gets through.
assert [datafile.code(key) for key in (1, 26, 589, 456975)] == ['AAAB', 'AABA', 'AAWR', 'ZZZZ']
assert all(datafile.number(datafile.code(key)) == key for key in (1, 25, 26, 2589, 291005, 456975))
for refused in ({0: 'x'}, {26 ** 4: 'x'}, {1: 'a\nb'}, {1: 'a\rb'}, {1: 'a]]b'}, {1: 'a[[b'}):
    try:
        datafile.block(refused)
    except ValueError:
        continue
    raise AssertionError(f'Accepted {refused}')

# A write that stops leaves the old file.
with TemporaryDirectory(prefix='murloot-save-') as folder:
    path, replace = Path(folder) / 'Names.lua', datafile.os.replace
    datafile.save(path, 'old')
    datafile.os.replace = lambda *_: 1 / 0
    for save in (lambda: datafile.save(path, 'new'), lambda: datafile.save(path, 'not \ud800 text'),
                 lambda: datafile.write(path, (), 'New', {})):
        try:
            save()
        except (ZeroDivisionError, UnicodeError):
            assert path.read_text(encoding='utf-8') == 'old' and len(list(path.parent.iterdir())) == 1  # and no rest
        else:
            raise AssertionError('The write was not stopped')
    datafile.os.replace = replace
    datafile.save(path, 'new')
    assert path.read_text(encoding='utf-8') == 'new'

# No mob has two dungeons, and none of the list is lost from the committed names.
assert len(names.SUMMONED_IN) == sum(map(len, names.SUMMONED.values()))
# The committed names were made by these tools, and the game puts back the capitals that names.py left out.
made = {name: (ROOT / f'Murloot_Data/{name}.lua').read_text(encoding='utf-8') for name in ('Names', 'Sources')}
for name, text in made.items():
    assert f'\n    format = {datafile.FORMAT},\n' in text
    assert all(commit in text.split(f'Murloot{name}')[0] for commit in (names.COMMIT, names.EGLINK))
committed = datafile.rows(made['Names'], 'mobs')
# Both files come from the same run: every mob of a source has a line, every item a name.
ways, items = datafile.rows(made['Sources'], 'items'), datafile.rows(made['Names'], 'items')
listed = {datafile.number(code) for line in ways.values() for code in re.findall('[A-Z]{4}', line)}
assert ways.keys() <= items.keys() and listed <= committed.keys()
assert all(committed[key].split('|')[4] == str(area) for key, area in names.SUMMONED_IN.items())
small = re.search(r'local small = \{(.*?)\}', (ROOT / 'Murloot/Names.lua').read_text(encoding='utf-8'), re.S)[1]
assert set(re.findall(r'\w+(?="?\]? = true)', small)) == names.SMALL
print('Names: sample as expected')
