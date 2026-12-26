"""Read the files of public repositories."""

import json
from urllib.request import urlopen


def text(url):
    with urlopen(url, timeout=60) as answer:
        return answer.read().decode('utf-8')  # with a size, a text cut short would pass


def data(url, path, saved=None):
    """A JSON file, from a folder that holds a copy of it at the same path, or from the internet."""
    return json.loads((saved / path).read_bytes() if saved else text(url + path))
