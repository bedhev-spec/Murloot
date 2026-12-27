"""Read the files of public repositories."""

import gzip
import json
from urllib.request import Request, urlopen


def text(url):
    with urlopen(Request(url, headers={'Accept-Encoding': 'gzip'}), timeout=60) as answer:  # a sixth of the size
        found = answer.read()  # with a size, a text cut short would pass
        return (gzip.decompress(found) if answer.headers['Content-Encoding'] == 'gzip' else found).decode('utf-8')


def data(url, path, saved=None):
    """A JSON file, from a folder that holds a copy of it at the same path, or from the internet."""
    return json.loads((saved / path).read_bytes() if saved else text(url + path))
