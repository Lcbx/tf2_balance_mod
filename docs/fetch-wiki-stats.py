"""Fetch TF2 Wiki loadout tooltips for review when updating the guide."""

from concurrent.futures import ThreadPoolExecutor
from html.parser import HTMLParser
import json
from pathlib import Path
from urllib.parse import quote
from urllib.request import Request, urlopen

from stats import CLASSES, VANILLA_OVERRIDES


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
            starts_line = bool(kind and self.current is None)
            self.stack.append((starts_line, 'display:none' in attrs.get('style', '').replace(' ', '')))
            if starts_line:
                self.current = [kind, '']

    def handle_data(self, data):
        if self.current and not any(hidden for _, hidden in self.stack):
            self.current[1] += data

    def handle_endtag(self, tag):
        if not self.in_tooltip or self.done:
            return
        if tag == 'span' and self.stack:
            starts_line, _ = self.stack.pop()
            if starts_line and self.current:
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
    slugs = sorted({wiki for _, _, _, entries in CLASSES for _, _, wiki in entries})
    destination = Path(__file__).with_name('wiki-stats.json')
    previous = json.loads(destination.read_text(encoding='utf-8')) if destination.exists() else {}
    with ThreadPoolExecutor(max_workers=4) as pool:
        data = dict(pool.map(fetch, slugs))
    # Some class and stock weapon pages legitimately have no tooltip. Preserve
    # those known empty entries, but require review for any new empty result or
    # a previously populated entry that stopped parsing.
    missing = [slug for slug in slugs if not data[slug]
               and (slug not in previous or previous[slug])]
    if missing:
        raise ValueError('No tooltip parsed for: ' + ', '.join(missing)
                         + '; existing snapshot was not changed')
    destination.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'Fetched {len(data)} tooltips into {destination}')
    changed_overrides = sorted(slug for slug in slugs
                               if slug in VANILLA_OVERRIDES and data[slug] != previous.get(slug))
    if changed_overrides:
        print('Review vanilla overrides for changed Wiki tooltips: ' + ', '.join(changed_overrides))


if __name__ == '__main__':
    main()
