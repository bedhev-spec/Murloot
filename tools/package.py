"""Build the versioned Murloot ZIP: the addon, and its data addon that loads on demand."""

import argparse
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parents[1]
TAG = re.compile(r'v((?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)(?:-rc\.[1-9][0-9]*)?)')
FIELDS = {'Interface', 'Title', 'Version', 'Notes', 'Notes-frFR', 'IconTexture'}
# Folder -> its exact TOC fields, and its files outside the TOC. Anything else is an error: a field such as LoadWith
# would load the data at login.
ADDONS = {
    'Murloot': (FIELDS | {'X-License', 'SavedVariables'}, ('LICENSE', 'Bindings.xml', 'Media/Icon.tga', 'Media/Minimap.tga')),
    'Murloot_Data': (FIELDS | {'Dependencies', 'LoadOnDemand'}, ('LICENSE-DATA',)),
}
# Bytes of Lua. Murloot loads at every login, so bigger things belong in Murloot_Data. Raise neither without approval.
LIMITS = {'Murloot': 200_000, 'Murloot_Data': 3_000_000}


def collect(name, version):
    """The (path, contents) of one addon folder, or ValueError when something in it is not expected."""
    fields, others = ADDONS[name]
    folder = ROOT / name
    toc = folder / f'{name}.toc'
    if any(path.is_symlink() for path in (folder, *folder.rglob('*'))):
        raise ValueError(f'{name}/ must hold ordinary files only')
    lines = toc.read_text(encoding='utf-8').splitlines()
    code, found = [], []
    for index, entry in enumerate(map(str.strip, lines)):
        field = re.match(r'##\s*([^:]+?)\s*:', entry)
        if field:
            found.append(field[1])
            if field[1] == 'Version':
                lines[index] = f'## Version: {version}'
        if not entry or entry.startswith('#'):
            continue
        if not re.fullmatch(r'[A-Za-z][A-Za-z0-9]*\.lua', entry):
            raise ValueError(f'Invalid TOC entry {entry!r}')
        code.append(folder / entry)
    if sorted(found) != sorted(fields):
        raise ValueError(f'{toc.name} must have exactly the fields {", ".join(sorted(fields))}')
    if 'LoadOnDemand' in fields and '## LoadOnDemand: 1' not in lines:
        raise ValueError(f'{toc.name} must load on demand')
    files = [toc, *code, *(folder / other for other in others)]
    if len(set(files)) != len(files):
        raise ValueError(f'Duplicate file in {toc.name}')
    for path in files:
        if not path.is_file():
            raise ValueError(f'Expected regular file {path.relative_to(ROOT)}')
    unexpected = {path for path in folder.rglob('*') if not path.is_dir()} - set(files)
    if unexpected:
        raise ValueError(f'Unexpected file {min(unexpected).relative_to(ROOT)}')

    size = sum(path.stat().st_size for path in code)
    if size > LIMITS[name]:
        raise ValueError(f'{name} has {size} bytes of Lua, the limit is {LIMITS[name]}')
    contents = {toc: ('\n'.join(lines) + '\n').encode('utf-8')}
    return [(path, contents.get(path) or path.read_bytes()) for path in files]


def build(tag, output):
    match = TAG.fullmatch(tag)
    if not match:
        raise ValueError('Expected vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH-rc.N (N starts at 1)')
    files = [file for name in ADDONS for file in collect(name, match[1])]
    output.mkdir(parents=True, exist_ok=True)
    archive = output / f'Murloot-{match[1]}.zip'
    with ZipFile(archive, 'x') as package:
        for path, data in files:
            # A fixed date and mode: the same source always gives the same archive.
            entry = ZipInfo(path.relative_to(ROOT).as_posix())
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            package.writestr(entry, data, compress_type=ZIP_DEFLATED)
    return archive


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('tag')
    parser.add_argument('--output', type=Path, default=ROOT / 'dist')
    args = parser.parse_args()
    try:
        print(build(args.tag, args.output))
    except (OSError, ValueError) as error:
        parser.exit(1, f'{error}\n')
