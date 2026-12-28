"""Verify that the minimap button has a picture of its own, not a small copy of the large logo."""

from pathlib import Path


MEDIA = Path(__file__).resolve().parents[1] / 'Murloot/Media'


def pixels(name, side):
    """The BGRA bytes of an uncompressed 32-bit TGA, bottom row first."""
    data = (MEDIA / f'{name}.tga').read_bytes()
    sides = int.from_bytes(data[12:14], 'little'), int.from_bytes(data[14:16], 'little')
    assert (data[2], data[16], *sides) == (2, 32, side, side) and not data[17] & 0x30, name
    return data[18 + data[0]:][:side * side * 4]


logo, minimap = pixels('Icon', 256), pixels('Minimap', 64)
# Each value of the small picture against the average of the 4 by 4 logo pixels at its place.
difference = sum(abs(minimap[(y * 64 + x) * 4 + channel] - sum(
    logo[((y * 4 + row) * 256 + x * 4 + column) * 4 + channel] for row in range(4) for column in range(4)) / 16)
    for y in range(64) for x in range(64) for channel in range(4)) / len(minimap)
assert difference > 30, f'The minimap picture is a small copy of the logo: {difference:.1f} of 255 apart'
print(f'Minimap picture: {difference:.1f} of 255 away from the logo')
