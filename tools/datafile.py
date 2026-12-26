"""The form of the data files the game reads: one long text of sorted lines, each starting with the item or mob id as
four capital letters. One text takes far less memory than a table, and the game can find a line in it by halving."""

import os
from pathlib import Path
import re
from string import ascii_uppercase

FORMAT = 2  # Murloot/Data.lua refuses another number: raise both when the form of a line changes


def code(number):
    """589 -> 'AAWR'. Codes sort like the numbers."""
    if not 0 < number < 26 ** 4:
        raise ValueError(f'Id {number} does not fit in four letters')
    letters = ''
    for _ in range(4):
        number, rest = divmod(number, 26)
        letters = ascii_uppercase[rest] + letters
    return letters


def number(letters):
    total = 0
    for letter in letters:
        total = total * 26 + ascii_uppercase.index(letter)
    return total


def levels(low, high):
    """Both levels of a mob, or 0 and 0: the game shows no level rather than half of one or a wrong one."""
    return (low, high) if 0 < low <= high < 100 else (0, 0)  # QuestieDB writes 9999 for some


def block(rows):
    """{id: text} as a Lua long text that starts and ends with a line break."""
    lines = [code(key) + text for key, text in sorted(rows.items())]
    for line in lines:
        if re.search(r'[\x00-\x1f\x7f]|\[\[|\]\]', line):  # Lua 5.1 refuses both pairs inside a long text
            raise ValueError(f'Unsafe text {line!r}')
    # Lua drops the line break right after the brackets.
    return '[[\n\n' + ''.join(line + '\n' for line in lines) + ']]'


def rows(text, name):
    """The {id: text} of one field of a data file."""
    lines = re.search(rf'^    {name} = \[\[\n(.*?)\]\]', text, re.M | re.S)[1].split('\n')
    return {number(line[:4]): line[4:] for line in lines if line}


def save(path, text):
    """Replaces the file in one go: a stop in the middle leaves the old one, and nobody ever reads half of the new one."""
    path = Path(path)
    part = path.with_name(f'{path.name}.{os.getpid()}.part')
    try:
        part.write_bytes(text.encode('utf-8'))
        os.replace(part, path)
    finally:
        part.unlink(missing_ok=True)


def write(path, comment, variable, fields):
    """fields: name -> Lua value. One statement for the whole file: an error in it leaves nothing half defined."""
    body = ''.join(f'    {name} = {value},\n' for name, value in {'format': FORMAT, **fields}.items())
    head = ''.join(f'-- {line}\n' for line in comment)
    save(path, f'{head}{variable} = {{\n{body}}}\n')
