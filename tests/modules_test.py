"""Keep Murloot modular: small files, and dependencies that only point to files loaded earlier.
That a file leaves the other modules alone is checked when it loads, in support.lua."""

from pathlib import Path
import re
import xml.etree.ElementTree as ElementTree


ADDON = Path(__file__).resolve().parents[1] / 'Murloot'
LONGEST = 300  # lines; a longer file holds more than one concern


def problems(files):
    """What breaks the rules in (name, text) pairs given in load order."""
    found, loaded = [], set()
    for name, text in files:
        module = name.removesuffix('.lua')
        code = re.sub(r"""(["'])(?:\\.|(?!\1)[^\\\n])*\1|--.*""", lambda part: '""' if part[1] else '', text)
        for used in sorted(set(re.findall(r'\bns\.(\w+)', code)) - {module} - loaded):
            found.append(f'{name} uses or defines ns.{used}, which no earlier file provides')
        if re.search(r'\bns\s*\[', code):
            found.append(f'{name} hides a dependency: write ns.Name')
        for table in re.findall(r'^\S.*\{\n(.*?)^\}', text, re.M | re.S):
            keys = re.findall(r'^    (\w+) = ', table, re.M)
            for key in sorted({key for key in keys if keys.count(key) > 1}):
                found.append(f'{name} gives {key} twice in one table')
        if text.count('\n') > LONGEST:
            found.append(f'{name} has more than {LONGEST} lines')
        loaded.add(module)
    return found


# The check itself first: each rule must be able to fail.
assert not problems([('A.lua', 'ns.A = {}\n'), ('B.lua', 'ns.B = ns.A -- ns.C later\n')])
assert not problems([('A.lua', 'local a = {\n    x = 1,\n}\nlocal b = {\n    x = 1,\n}\n')])
for case in ([('A.lua', 'ns.A = ns.B\n'), ('B.lua', 'ns.B = {}\n')],
             [('A.lua', 'ns.A = {}\nns.Other = {}\n')],
             [('A.lua', 'print("--" .. ns.B)\n')],
             [('A.lua', "print('--' .. ns.B)\n")],
             [('A.lua', "print('\"' .. ns.B .. '\"')\n")],
             [('A.lua', 'print(ns["B"])\n')],
             [('A.lua', 'local a = {\n    x = 1,\n    y = 1,\n    x = 2,\n}\n')],
             [('A.lua', 'local x\n' * (LONGEST + 1))]):
    assert len(problems(case)) == 1, case

toc = (ADDON / 'Murloot.toc').read_text(encoding='utf-8').splitlines()
files = [(line, (ADDON / line).read_text(encoding='utf-8')) for line in toc if line.endswith('.lua')]
support = (ADDON.parent / 'tests/support.lua').read_text(encoding='utf-8')
listed = re.findall(r'"(\w+)"', re.search(r'files = \{(.*?)\}', support, re.S)[1])
assert listed == [name.removesuffix('.lua') for name, _ in files], 'tests/support.lua and Murloot.toc differ'
# The game calls the key by the names in Bindings.xml, and only the code can give them.
key, = ElementTree.parse(ADDON / 'Bindings.xml').getroot()
code = dict(files)['HoverKey.lua']
assert key.attrib == {'name': 'MURLOOT_ITEM', 'category': 'Murloot'} and f'\nBINDING_NAME_{key.get("name")} = ' in code
call = key.text.strip()
assert call.endswith('()') and f'\n{call[:-2]} = ' in code
found = problems(files)
assert not found, '\n'.join(found)
print(f'Modules: {len(files)} files, one concern each')
