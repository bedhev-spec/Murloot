"""Check tools/names.py on a small sample. Its result, tests/sample/Names.lua, is what the Lua specs read.
After a wanted change of the format: python tests/names_test.py --write, then read the difference."""

from pathlib import Path
import re
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / 'tests/sample/Names.lua'
sys.path.insert(0, str(ROOT / 'tools'))
import datafile  # noqa: E402
import names  # noqa: E402

TEXTS = {
    'items': ['''return {
        [2589] = {
            [itemKeys.name] = "Old Name", -- a later file wins
        },
        [40000] = { -- Orb of Noh'Orahil
            [itemKeys.name] = "Orb of Noh'Orahil",
        },''', '''
[17] = {'Test Item',{},{}},
[18] = {'Old Test |Boot',{},{}},
[19] = {'Old Key',{},{}},
[873] = {'Staff of Jordan',{1,2},{}},
[2406] = {'Pattern: Fine Leather Boots',{},{}},
[2581] = {'Heavy Linen Bandage',{},{}},
[2589] = {'Linen Cloth',{589},{}},
[2592] = {'Wool Cloth',{},{}},
[2996] = {'Bolt of Linen Cloth',{},{}},
[3685] = {'Raptor Egg',{},{}},
[4306] = {'Silk  Cloth',{},{}},
[7077] = {'Heart of Fire',{},{}},
[19019] = {'Thunderfury, Blessed Blade of the Windseeker',{},{}},
[40001] = {'The \\'Good\\' Book',{},{}},
[40002] = {'The Butcher',{},{}},
'''],
    'itemsFr': ['''[873] = "Bâton de Jordan",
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
        },''', '''
[7] = {'Half Level',1,1,3,0,0,{[12]={{1.0,2.0}}},{},12,nil,nil,26,nil,nil,0},
[6] = {'Kobold Vermin',42,55,1,2,0,{[12]={{47.4,41.7}}},{},12,nil,nil,25,nil,nil,0},
[40] = {'Kobold Miner',120,137,6,7,0,{[12]={{61.1,49.6},{61.5,47.5}}},{},12,nil,nil,26,nil,nil,0},
[54] = {'Corina Steele',500,500,10,10,0,{[12]={{41.5,65.9}}},{},12,nil,nil,12,'A',nil,0},
[68] = {'Stormwind, City {Guard}',3000,3000,55,55,0,{[1519]={{1.0,2.0}}},{},1519,nil,nil,11,'A',nil,0},
[116] = {'Defias Bandit',176,198,7,10,0,{[12]={{24.4,75.2}}},{},12,nil,nil,17,nil,nil,0},
[589] = {'Defias Pillager',263,285,14,15,0,{[40]={{29.2,51.0},{28.8,49.5}}},{},40,nil,nil,17,nil,nil,0},
'''],
    'mobsFr': ['''[40] = {"Mineur kobold",nil},
[116] = {"Defias Bandit",nil},
[589] = {"Pilleur défias",nil},
'''],
}
fields = names.build(TEXTS, looted={589, 40, 116, 68, 250000, 250003}, dropped={2589, 873, 18})

with TemporaryDirectory(prefix='murloot-names-') as folder:
    path = SAMPLE if '--write' in sys.argv else Path(folder) / 'Names.lua'
    datafile.write(path, ('Sample made by tests/names_test.py.',), 'MurlootNames', fields)
    text = path.read_text(encoding='utf-8')
assert text == SAMPLE.read_text(encoding='utf-8'), 'The result changed. See the top of this file.'

items, mobs = datafile.rows(text, 'items'), datafile.rows(text, 'mobs')
assert items == {
    18: "old test boot|||",  # a developer's word, but a mob dropped it; Test Item is left out
    19: 'old key|||',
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
    40: 'Kobold Miner|Mineur kobold|6|7|12',
    68: 'Stormwind, City {Guard}||55|55|1519',  # friendly, but looted; its name holds the signs of a table
    116: 'Defias Bandit||7|10|12',  # the same name in French
    589: 'Defias Pillager|Pilleur défias|14|15|40',
    250003: 'Looted Newcomer',  # nothing known but its name
}, mobs

assert [datafile.levels(*pair) for pair in ((1, 2), (5, 5), (0, 5), (5, 0), (6, 5))] == [(1, 2), (5, 5), (0, 0), (0, 0), (0, 0)]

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

# The committed names were made by these tools, and the game puts back the capitals that names.py left out.
made = (ROOT / 'Murloot_Data/Names.lua').read_text(encoding='utf-8')
assert f'\n    format = {datafile.FORMAT},\n' in made and names.COMMIT in made.split('MurlootNames')[0]
small = re.search(r'local small = \{(.*?)\}', (ROOT / 'Murloot/Names.lua').read_text(encoding='utf-8'), re.S)[1]
assert set(re.findall(r'\w+(?="?\]? = true)', small)) == names.SMALL
print('Names: sample as expected')
