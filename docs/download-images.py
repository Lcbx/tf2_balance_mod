"""Download the TF2 Wiki artwork used by the static guide."""

from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen
import json

from build import CLASS_IMAGES, card_image, wiki_image_url
from stats import CLASSES


def download(filename):
    destination = Path(__file__).with_name('assets') / 'wiki' / filename
    if destination.exists():
        return filename, None
    request = Request(wiki_image_url(filename), headers={'User-Agent': 'TF2BalanceModGuide/1.0'})
    try:
        with urlopen(request, timeout=30) as response:
            data = response.read()
        if not data.startswith(b'\x89PNG\r\n\x1a\n'):
            return filename, 'response was not a PNG image'
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(data)
        return filename, None
    except (HTTPError, URLError, TimeoutError, OSError) as exc:
        return filename, str(exc)


def main():
    filenames = set(CLASS_IMAGES.values())
    for key, _, _, entries in CLASSES:
        for _, slot, wiki, _, _ in entries:
            if wiki:
                filenames.add(card_image(key, slot, wiki))
    with ThreadPoolExecutor(max_workers=4) as executor:
        results = list(executor.map(download, sorted(filenames)))
    missing = [(name, error) for name, error in results if error]
    print(f'{len(results) - len(missing)} of {len(results)} wiki images available locally.')
    for name, error in missing:
        print(f'{name}: {error}')
        page = name.removeprefix('Backpack_').removesuffix('.png')
        params = urlencode({'action': 'query', 'prop': 'images', 'titles': page,
                            'imlimit': 500, 'format': 'json'})
        try:
            request = Request('https://wiki.teamfortress.com/w/api.php?' + params,
                              headers={'User-Agent': 'TF2BalanceModGuide/1.0'})
            with urlopen(request, timeout=30) as response:
                pages = json.load(response)['query']['pages']
            for result in pages.values():
                for image in result.get('images', []):
                    if 'backpack' in image['title'].lower():
                        print('  candidate:', image['title'])
        except (HTTPError, URLError, TimeoutError, OSError, ValueError, KeyError) as exc:
            print('  could not look up alternatives:', exc)
    return bool(missing)


if __name__ == '__main__':
    raise SystemExit(main())
