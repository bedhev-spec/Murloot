"""Build the versioned Murloot ZIP: the addon, and its data addon that loads on demand."""

import argparse
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parents[1]
TAG = re.compile(r'v((?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)(?:-rc\.[1-9][0-9]*)?)')
# Folder -> files outside the TOC. Every other file is an error.
ADDONS = {'Murloot': ('LICENSE', 'Media/*.tga'), 'Murloot_Data': ()}
# Bytes of Lua that the game may read at every login. Bigger things belong in Murloot_Data.
LOGIN_LIMIT = 200_000


def collect(name, version):
    """The (path, contents) of one addon folder, or ValueError when something in it is not expected."""
    folder = ROOT / name
    toc = folder / f'{name}.toc'
    if any(path.is_symlink() for path in (folder, *folder.rglob('*'))):
        raise ValueError(f'{name}/ must hold ordinary files only')
    lines = toc.read_text(encoding='utf-8').splitlines()
    versions = [index for index, line in enumerate(lines) if line.startswith('## Version:')]
    if len(versions) != 1:
        raise ValueError(f'{toc.name} must have exactly one Version field')
    lines[versions[0]] = f'## Version: {version}'

    code = []
    for entry in filter(None, map(str.strip, lines)):
        if entry.startswith('#'):
            continue
        if not re.fullmatch(r'[A-Za-z][A-Za-z0-9]*\.lua', entry):
            raise ValueError(f'Invalid TOC entry {entry!r}')
        code.append(folder / entry)
    files = [toc, *code, *(path for pattern in ADDONS[name] for path in sorted(folder.glob(pattern)))]
    if len(set(files)) != len(files):
        raise ValueError(f'Duplicate file in {toc.name}')
    for path in files:
        if not path.is_file():
            raise ValueError(f'Expected regular file {path.relative_to(ROOT)}')
    unexpected = {path for path in folder.rglob('*') if not path.is_dir()} - set(files)
    if unexpected:
        raise ValueError(f'Unexpected file {min(unexpected).relative_to(ROOT)}')

    on_demand = '## LoadOnDemand: 1' in lines
    if on_demand != (name == 'Murloot_Data'):
        raise ValueError(f'Only Murloot_Data loads on demand, see {toc.name}')
    size = sum(path.stat().st_size for path in code)
    if not on_demand and size > LOGIN_LIMIT:
        raise ValueError(f'{name} loads {size} bytes of Lua at login, the limit is {LOGIN_LIMIT}')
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
