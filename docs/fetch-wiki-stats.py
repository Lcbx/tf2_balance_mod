"""Fetch TF2 Wiki loadout tooltips for review when updating the guide."""

from concurrent.futures import ThreadPoolExecutor
from html.parser import HTMLParser
import json
from pathlib import Path
from urllib.parse import quote
from urllib.request import Request, urlopen

from build import CLASSES


class TooltipParser(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.in_tooltip = False
        self.done = False
        self.stack = []
        self.current = None
        self.lines = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'td' and 'loadout-tooltip-container' in attrs.get('class', ''):
            self.in_tooltip = True
        if not self.in_tooltip or self.done:
            return
        if tag == 'br' and self.current:
            self.current[1] += ' '
        if tag == 'span':
            kind = next((c[4:] for c in attrs.get('class', '').split()
                         if c in ('att_positive', 'att_negative', 'att_neutral')), None)
            self.stack.append((kind, 'display:none' in attrs.get('style', '').replace(' ', '')))
            if kind and self.current is None:
                self.current = [kind, '']

    def handle_data(self, data):
        if self.current and not any(hidden for _, hidden in self.stack):
            self.current[1] += data

    def handle_endtag(self, tag):
        if not self.in_tooltip or self.done:
            return
        if tag == 'span' and self.stack:
            kind, _ = self.stack.pop()
            if kind and self.current:
                text = ' '.join(self.current[1].split()).replace('�ber', 'Über')
                if text:
                    self.lines.append([self.current[0], text])
                self.current = None
        elif tag == 'td':
            self.done = True


def fetch(wiki):
    url = 'https://wiki.teamfortress.com/wiki/' + quote(wiki, safe='%._-')
    request = Request(url, headers={'User-Agent': 'TF2BalanceGuide/1.0'})
    with urlopen(request, timeout=30) as response:
        parser = TooltipParser()
        parser.feed(response.read().decode('utf-8'))
    return wiki, parser.lines


def main():
    slugs = sorted({entry[3] for _, _, _, _, entries in CLASSES for entry in entries})
    with ThreadPoolExecutor(max_workers=4) as pool:
        data = dict(pool.map(fetch, slugs))
    destination = Path(__file__).with_name('wiki-stats.json')
    destination.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'Fetched {len(data)} tooltips into {destination}')


if __name__ == '__main__':
    main()
