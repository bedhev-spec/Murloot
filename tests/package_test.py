"""Verify the release ZIPs: their files, contents and versions, and what the builder must refuse."""

from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
ADDONS = 'Murloot', 'Murloot_Data'
MADE = 'Drops.lua', 'LICENSE-DATA'  # made by tools/drops.py and never committed: a small sample stands in for them


def source(root):
    """A copy of what package.py reads, to change at will."""
    for folder in (*ADDONS, 'tools'):
        shutil.copytree(ROOT / folder, root / folder, ignore=shutil.ignore_patterns('__pycache__'))
    for name in MADE:
        (root / 'Murloot_Data' / name).unlink(missing_ok=True)
    shutil.copy(ROOT / 'tests/sample/Drops.lua', root / 'Murloot_Data')
    (root / 'Murloot_Data/LICENSE-DATA').write_text('Sample notice', encoding='utf-8')
    return root


ignored = (ROOT / '.gitignore').read_text(encoding='utf-8').splitlines()
assert all(f'/Murloot_Data/{name}' in ignored for name in MADE)
with TemporaryDirectory(prefix='murloot-package-') as folder:
    root = source(Path(folder))
    expected = {path.relative_to(root).as_posix(): path.read_bytes()
                for name in ADDONS for path in (root / name).rglob('*') if path.is_file()}
tocs = {f'{name}/{name}.toc': expected[f'{name}/{name}.toc'].decode('utf-8').splitlines() for name in ADDONS}
main, data = tocs.values()
for lines in (main, data):
    assert '## Interface: 16001' in lines
    assert r'## IconTexture: Interface\AddOns\Murloot\Media\Icon' in lines
assert '## Title: Murloot' in main
assert '## LoadOnDemand: 1' in data and '## Dependencies: Murloot' in data
assert [line for line in data if line and not line.startswith('#')] == ['Names.lua', 'Sources.lua', 'Drops.lua']
assert expected['Murloot/LICENSE'] == (ROOT / 'LICENSE').read_bytes()
assert b'GNU GENERAL PUBLIC LICENSE' in expected['Murloot/LICENSE']

# The client only draws an uncompressed 32-bit texture whose sides are powers of two.
for name in ('Icon', 'Minimap'):
    head = expected[f'Murloot/Media/{name}.tga']
    sides = int.from_bytes(head[12:14], 'little'), int.from_bytes(head[14:16], 'little')
    assert head[2] == 2 and head[16] == 32 and all(side and side & (side - 1) == 0 for side in sides), name


def package(root, tag, *options):
    return subprocess.run([sys.executable, str(root / 'tools/package.py'), tag, *options], capture_output=True, text=True)


def versioned(lines, version):
    lines = [f'## Version: {version}' if line.startswith('## Version:') else line for line in lines]
    return ('\n'.join(lines) + '\n').encode('utf-8')


with TemporaryDirectory(prefix='murloot-package-') as output:
    whole = source(Path(output) / 'whole')
    for tag in ('v1.0.0-rc.1', 'v1.0.0'):
        built = package(whole, tag, '--output', output)
        assert built.returncode == 0, built.stderr
        version = tag.removeprefix('v')
        with ZipFile(Path(output) / f'Murloot-{version}.zip') as archive:
            assert sorted(archive.namelist()) == sorted(expected)
            assert {entry.date_time for entry in archive.infolist()} == {(1980, 1, 1, 0, 0, 0)}
            for name, contents in expected.items():
                if name in tocs:
                    contents = versioned(tocs[name], version)
                assert archive.read(name) == contents, name
    again = package(whole, 'v1.0.0', '--output', output)
    assert again.returncode != 0 and 'exists' in again.stderr

    for tag in ('v1.0.0-rc.0', '1.0.0', 'v1.0'):
        invalid = package(whole, tag, '--output', output)
        assert invalid.returncode != 0 and 'Expected vMAJOR' in invalid.stderr, tag

    # What the builder must refuse, each in a fresh copy.
    MAIN, DATA = tocs
    other_code = sum(len(expected[f'Murloot/{line}']) for line in main if line.endswith('.lua') and line != 'Text.lua')
    full = '-' * (200_000 - other_code)  # with the other files, exactly the limit at login
    full_data = '-' * (3_000_000 - sum(len(expected[f'Murloot_Data/{name}.lua']) for name in ('Names', 'Sources')))
    for reason, name, text in (
            ('Unexpected file', 'Murloot/Stray.lua', ''),
            ('Unexpected file', 'Murloot/Media/Stray.png', ''),
            ('Unexpected file', 'Murloot_Data/Stray.lua', ''),
            ('Unexpected file', 'Murloot_Data/Bindings.xml', ''),
            ('Duplicate file', MAIN, '\n'.join(main + ['Text.lua'])),
            ('exactly the fields', MAIN, '\n'.join(main + ['## Version: 2'])),
            ('exactly the fields', DATA, '\n'.join(line for line in data if 'Version' not in line)),
            ('exactly the fields', MAIN, '\n'.join(main + ['## Dependencies: Murloot_Data'])),
            ('exactly the fields', MAIN, '\n'.join(main + ['##LoadOnDemand:1'])),
            ('exactly the fields', DATA, '\n'.join(data + ['## LoadWith: Murloot'])),
            ('exactly the fields', DATA, '\n'.join(data + ['## SavedVariables: MurlootDB'])),
            ('must load on demand', DATA, '\n'.join(data).replace('LoadOnDemand: 1', 'LoadOnDemand: 0')),
            ('Invalid TOC entry', MAIN, '\n'.join(main + ['Sub/Text.lua'])),
            ('Expected regular file', MAIN, '\n'.join(main + ['Missing.lua'])),
            ('Expected regular file', 'Murloot/LICENSE', None),
            ('Expected regular file', 'Murloot/Bindings.xml', None),
            ('Expected regular file', 'Murloot/Media/Icon.tga', None),
            ('Expected regular file', 'Murloot/Media/Minimap.tga', None),
            ('Expected regular file', 'Murloot_Data/Drops.lua', None),
            ('Expected regular file', 'Murloot_Data/LICENSE-DATA', None),
            ('the limit is 200000', 'Murloot/Text.lua', full + '-'),
            ('the limit is 3000000', 'Murloot_Data/Drops.lua', full_data + '-')):
        copy = source(Path(output) / 'copy')
        (copy / name).unlink(missing_ok=True)
        if text is not None:
            (copy / name).write_text(text, encoding='utf-8')
        refused = package(copy, 'v1.0.0')
        assert refused.returncode != 0 and reason in refused.stderr, (reason, name, refused.stderr)
        assert not (copy / 'dist').exists(), reason
        shutil.rmtree(copy)

    # The limits themselves are fine.
    copy = source(Path(output) / 'copy')
    (copy / 'Murloot/Text.lua').write_text(full, encoding='utf-8')
    (copy / 'Murloot_Data/Drops.lua').write_text(full_data, encoding='utf-8')
    built = package(copy, 'v1.0.0')
    assert built.returncode == 0, built.stderr

    # Windows only makes links for developers; the automatic checks run on Linux.
    try:
        (copy / 'Murloot/Link.lua').symlink_to(copy / 'Murloot/Text.lua')
    except OSError:
        print('Symlink check skipped: this computer cannot make one')
    else:
        refused = package(copy, 'v1.0.1')
        assert refused.returncode != 0 and 'ordinary files only' in refused.stderr
print(f'Murloot RC and production ZIPs: {len(expected)} exact entries each')
