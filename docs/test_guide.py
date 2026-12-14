"""Tests for the ordered guide data and static page generator."""

import importlib.util
import io
import json
from pathlib import Path
import re
import tempfile
import unicodedata
import unittest
from unittest.mock import patch

import build
import stats
from stats import Kind, Status

ROOT = Path(__file__).parent
spec = importlib.util.spec_from_file_location('fetch_wiki_stats', ROOT / 'fetch-wiki-stats.py')
fetch_wiki = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fetch_wiki)


class GuideTests(unittest.TestCase):
    def test_attributes_are_grouped_by_kind_and_change(self):
        kinds = {Kind.POSITIVE: 0, Kind.NEGATIVE: 1, Kind.NEUTRAL: 2}
        for _, class_name, _, cards in stats.CLASSES:
            for name, _, _, _, attributes in cards:
                with self.subTest(class_name=class_name, card=name):
                    keys = [(kinds[kind], status is Status.UNCHANGED) for kind, _, status in attributes]
                    self.assertEqual(keys, sorted(keys))

    def test_class_cards_follow_base_stats_and_shared_changes(self):
        shared = {'Sniper rifles', 'Syringe guns', 'Sappers', 'Knives'}

        def sort_key(card):
            name = unicodedata.normalize('NFKD', card[0]).casefold()
            group = 0 if card[1] == 'Class' else 1 if card[0] in shared else 2
            return (group, ''.join(c for c in name if not unicodedata.combining(c)))

        for _, name, _, cards in stats.CLASSES:
            with self.subTest(class_name=name):
                self.assertEqual(cards, sorted(cards, key=sort_key))

    def test_build_preserves_class_card_and_attribute_order(self):
        classes = [
            ('spy', 'Spy', '01', [
                ('First', 'Melee', 'Knife', 'alias', [
                    (Kind.NEUTRAL, 'First line', Status.UNCHANGED),
                    (Kind.NEGATIVE, 'Removed line', Status.REMOVED),
                    (Kind.POSITIVE, 'Replacement line', Status.ADDED),
                    (Kind.NEUTRAL, 'Last line', Status.ADDED),
                ]),
                ('Second', 'Primary', 'Ambassador', '', []),
            ]),
            ('scout', 'Scout', '02', [('Third', 'Primary', 'Shortstop', '', [])]),
        ]
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(build, 'CLASSES', classes), \
                 patch.object(build, '__file__', str(Path(directory) / 'build.py')):
                build.build()
            page = (Path(directory) / 'index.html').read_text(encoding='utf-8')

        self.assertLess(page.index('id="spy"'), page.index('id="scout"'))
        self.assertLess(page.index('<h3>First</h3>'), page.index('<h3>Second</h3>'))
        self.assertLess(page.index('<h3>Second</h3>'), page.index('<h3>Third</h3>'))
        expected = ''.join(build.render_stat(*line) for line in classes[0][3][0][4])
        self.assertIn(f'<ul class="stats">{expected}</ul>', page)
        self.assertIn('first melee alias first line removed line replacement line last line', page)
        self.assertIn('<span class="sr-only">Removed: </span><strong><s>Removed line</s></strong>', page)

    def test_committed_page_matches_data(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(build, '__file__', str(Path(directory) / 'build.py')):
                build.build()
            generated = (Path(directory) / 'index.html').read_text(encoding='utf-8')
        self.assertEqual(generated, (ROOT / 'index.html').read_text(encoding='utf-8'))

    def test_short_circuit_cost_matches_plugin(self):
        source = (ROOT.parent / 'tf2-server/tf/addons/sourcemod/scripting/balance/short_circuit_balance.sp').read_text(encoding='utf-8')
        cost = int(re.search(r'^#define ORB_COST (\d+)', source, re.MULTILINE).group(1))
        card = next(card for _, _, _, cards in stats.CLASSES for card in cards if card[0] == 'Short Circuit')
        lines = card[4]
        old = (Kind.NEGATIVE, 'Costs 65 metal per energy ball', Status.REMOVED)
        self.assertEqual(lines[lines.index(old) + 1], (Kind.NEGATIVE, f'Costs {cost} metal per energy ball', Status.ADDED))


class WikiTests(unittest.TestCase):
    def test_nested_and_hidden_spans(self):
        parser = fetch_wiki.TooltipParser()
        parser.feed('<td class="loadout-tooltip-container">'
                    '<span class="att_positive">Outer <span class="att_negative">inner</span>'
                    '<span style="display: none">hidden</span> tail</span>'
                    '<span class="att_negative">Next</span></td>')
        self.assertEqual(parser.lines, [['positive', 'Outer inner tail'], ['negative', 'Next']])

    def test_fetch_prints_unique_slugs_in_guide_order(self):
        classes = [('test', 'Test', '01', [
            ('A', 'Primary', 'B', '', []), ('B', 'Primary', 'A', '', []),
            ('C', 'Primary', 'B', '', []),
        ])]
        output = io.StringIO()
        with patch.object(fetch_wiki, 'CLASSES', classes), \
             patch.object(fetch_wiki, 'fetch', side_effect=lambda slug: (slug, [['neutral', slug]])), \
             patch('sys.stdout', output):
            fetch_wiki.main()
        self.assertEqual(list(json.loads(output.getvalue())), ['B', 'A'])


if __name__ == '__main__':
    unittest.main()
