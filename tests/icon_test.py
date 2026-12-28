"""Verify that the minimap button has a picture of its own, not a small copy of the large logo."""

from pathlib import Path


MEDIA = Path(__file__).resolve().parents[1] / 'Murloot/Media'


def averages(name, side):
    """The colors of 8 by 8 equal parts of an uncompressed 32-bit TGA, bottom row first; clear pixels count as black."""
    data = (MEDIA / f'{name}.tga').read_bytes()
    sides = int.from_bytes(data[12:14], 'little'), int.from_bytes(data[14:16], 'little')
    assert (data[2], data[16], *sides) == (2, 32, side, side) and not data[17] & 0x30, name
    start, part, sums = 18 + data[0], side // 8, [0] * 192
    for i in range(side * side):
        *color, alpha = data[start + i * 4:start + i * 4 + 4]
        for channel in range(3):
            sums[(i // side // part * 8 + i % side // part) * 3 + channel] += color[channel] * alpha / 255
    return [total / part ** 2 for total in sums]


# Parts this large keep their average when a copy is softened, so a blurred logo is still found.
logo, minimap = averages('Icon', 256), averages('Minimap', 64)
difference = sum(abs(a - b) for a, b in zip(logo, minimap)) / len(logo)
assert difference > 20, f'The minimap picture is a small copy of the logo: {difference:.1f} of 255 apart'
print(f'Minimap picture: {difference:.1f} of 255 away from the logo')
