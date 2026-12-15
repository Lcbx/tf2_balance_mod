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
    def test_shared_weapons_use_class_specific_slots(self):
        expected = {
            ('soldier', 'B.A.S.E. Jumper'): 'Secondary',
            ('demoman', 'B.A.S.E. Jumper'): 'Primary',
            ('soldier', 'Panic Attack'): 'Secondary',
            ('pyro', 'Panic Attack'): 'Secondary',
            ('heavy', 'Panic Attack'): 'Secondary',
            ('engineer', 'Panic Attack'): 'Primary',
        }
        for class_id, _, _, cards in stats.CLASSES:
            for name, slot, *_ in cards:
                if (class_id, name) in expected:
                    with self.subTest(class_id=class_id, weapon=name):
                        self.assertEqual(slot, expected.pop((class_id, name)))
        self.assertFalse(expected)

    def test_attributes_are_grouped_by_kind_and_change(self):
        kinds = {Kind.POSITIVE: 0, Kind.NEGATIVE: 1, Kind.NEUTRAL: 2}
        for _, class_name, _, cards in stats.CLASSES:
            for name, _, _, _, attributes in cards:
                with self.subTest(class_name=class_name, card=name):
                    self.assertIsInstance(attributes[-1], str)
                    self.assertTrue(attributes[-1])
                    keys = [(kinds[kind], status is Status.UNCHANGED) for kind, _, status in attributes[:-1]]
                    self.assertEqual(keys, sorted(keys))

    def test_class_cards_follow_base_stats_and_shared_changes(self):
        shared = {'Sniper rifles', 'Syringe guns', 'Sappers', 'Knives'}

        def sort_key(card):
            name = unicodedata.normalize('NFKD', card[0]).casefold()
            group = 0 if card[1] == 'Class' else 1 if card[0] in shared else 2
            return (group, ''.join(c for c in name if not unicodedata.combining(c)))

        for key, name, _, cards in stats.CLASSES:
            if key == 'general':
                continue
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
                    'Why <this> changed & what it does.',
                ]),
                ('Second', 'Primary', 'Ambassador', '', ['Explanation coming soon.']),
            ]),
            ('scout', 'Scout', '02', [('Third', 'Primary', 'Shortstop', '', ['Explanation coming soon.'])]),
        ]
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(build, 'CLASSES', classes), \
                 patch.object(build, '__file__', str(Path(directory) / 'build.py')):
                build.build()
            page = (Path(directory) / 'index.html').read_text(encoding='utf-8')

        self.assertLess(page.index('id="spy"'), page.index('id="scout"'))
        self.assertLess(page.index('<h3>First</h3>'), page.index('<h3>Second</h3>'))
        self.assertLess(page.index('<h3>Second</h3>'), page.index('<h3>Third</h3>'))
        expected = ''.join(build.render_stat(*line) for line in classes[0][3][0][4][:-1])
        self.assertIn(f'<ul class="stats">{expected}</ul>', page)
        self.assertIn('first melee alias first line removed line replacement line last line', page)
        self.assertIn('<span class="sr-only">Removed: </span><strong><s>Removed line</s></strong>', page)
        self.assertIn('<details class="change-details"><summary class="item-summary">', page)
        self.assertIn('<p>Why &lt;this&gt; changed &amp; what it does.</p></div></details>', page)

    def test_committed_page_matches_data(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(build, '__file__', str(Path(directory) / 'build.py')):
                build.build()
            generated = (Path(directory) / 'index.html').read_text(encoding='utf-8')
        self.assertEqual(generated, (ROOT / 'index.html').read_text(encoding='utf-8'))

    def test_general_cards_are_built_from_data(self):
        classes = [('general', 'All Classes', '', [
            ('Shared change', 'Server', '', 'alias', [
                (Kind.NEUTRAL, 'Changed behavior', Status.ADDED), 'Reason & context.',
            ]),
        ])]
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(build, 'CLASSES', classes), \
                 patch.object(build, '__file__', str(Path(directory) / 'build.py')):
                build.build()
            page = (Path(directory) / 'index.html').read_text(encoding='utf-8')
        self.assertIn('01 CHANGES', page)
        self.assertIn('shared change server alias changed behavior', page)
        self.assertIn('<p>Reason &amp; context.</p>', page)
        self.assertNotIn('Stock melee &amp; reskins', page)

    def test_short_circuit_cost_matches_plugin(self):
        source = (ROOT.parent / 'tf2-server/tf/addons/sourcemod/scripting/balance/short_circuit_balance.sp').read_text(encoding='utf-8')
        cost = int(re.search(r'^#define ORB_COST (\d+)', source, re.MULTILINE).group(1))
        card = next(card for _, _, _, cards in stats.CLASSES for card in cards if card[0] == 'Short Circuit')
        lines = card[4]
        old = (Kind.NEGATIVE, 'Costs 65 metal per energy ball', Status.REMOVED)
        self.assertEqual(lines[lines.index(old) + 1], (Kind.NEGATIVE, f'Costs {cost} metal per energy ball', Status.ADDED))

    def test_panic_attack_spread_matches_plugin(self):
        source = (ROOT.parent / 'tf2-server/tf/addons/sourcemod/scripting/balance/panic_attack_balance.sp').read_text(encoding='utf-8')
        scale = float(re.search(r'^#define SPREAD_PER_MISSING_SHELL ([\d.]+)', source, re.MULTILINE).group(1))
        lines = stats.panic_attack[4]
        self.assertIn((Kind.NEGATIVE, f'+{scale:.0%} spread per missing shell', Status.ADDED), lines)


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
            ('C', 'Primary', 'B', '', []), ('General', 'Server', '', '', []),
        ])]
        output = io.StringIO()
        with patch.object(fetch_wiki, 'CLASSES', classes), \
             patch.object(fetch_wiki, 'fetch', side_effect=lambda slug: (slug, [['neutral', slug]])), \
             patch('sys.stdout', output):
            fetch_wiki.main()
        self.assertEqual(list(json.loads(output.getvalue())), ['B', 'A'])


if __name__ == '__main__':
    unittest.main()
