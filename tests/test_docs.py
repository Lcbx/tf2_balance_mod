"""Checks for Wiki tooltip refreshes and the generated balance guide."""

import importlib.util
import io
import json
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'docs'))
import stats
import build

spec = importlib.util.spec_from_file_location('fetch_wiki_stats', ROOT / 'docs' / 'fetch-wiki-stats.py')
fetch_wiki = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fetch_wiki)


class TooltipParserTests(unittest.TestCase):
    def test_nested_colored_spans_remain_in_outer_line(self):
        parser = fetch_wiki.TooltipParser()
        parser.feed('<td class="loadout-tooltip-container">'
                    '<span class="att_positive">Outer <span class="att_negative">inner</span> tail</span>'
                    '<span class="att_negative">Next</span></td>')
        self.assertEqual(parser.lines, [['positive', 'Outer inner tail'], ['negative', 'Next']])

    def test_hidden_nested_span_does_not_remove_following_text(self):
        parser = fetch_wiki.TooltipParser()
        parser.feed('<td class="loadout-tooltip-container">'
                    '<span class="att_positive">Before <span class="att_negative" '
                    'style="display: none">hidden</span> after</span></td>')
        self.assertEqual(parser.lines, [['positive', 'Before after']])


class SnapshotRefreshTests(unittest.TestCase):
    def run_refresh(self, previous, results):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'wiki-stats.json'
            original = json.dumps(previous)
            path.write_text(original, encoding='utf-8')
            classes = [('test', 'Test', '01', [(slug, 'Primary', slug) for slug in results])]
            with patch.object(fetch_wiki, '__file__', str(Path(directory) / 'fetch-wiki-stats.py')), \
                 patch.object(fetch_wiki, 'CLASSES', classes), \
                 patch.object(fetch_wiki, 'fetch', side_effect=lambda slug: (slug, results[slug])):
                try:
                    fetch_wiki.main()
                except ValueError:
                    self.assertEqual(path.read_text(encoding='utf-8'), original)
                    raise
            return json.loads(path.read_text(encoding='utf-8'))

    def test_empty_regression_does_not_overwrite_snapshot(self):
        with self.assertRaisesRegex(ValueError, 'Weapon'):
            self.run_refresh({'Weapon': [['positive', 'Original']]}, {'Weapon': []})

    def test_new_empty_tooltip_requires_review(self):
        with self.assertRaisesRegex(ValueError, 'New'):
            self.run_refresh({}, {'New': []})

    def test_known_empty_tooltip_and_populated_refresh_are_allowed(self):
        result = self.run_refresh({'Class': [], 'Weapon': [['positive', 'Old']]},
                                  {'Class': [], 'Weapon': [['positive', 'Updated']]})
        self.assertEqual(result['Class'], [])
        self.assertEqual(result['Weapon'], [['positive', 'Updated']])

    def test_changed_overridden_tooltip_is_reported(self):
        output = io.StringIO()
        with patch.object(fetch_wiki, 'VANILLA_OVERRIDES', {'Weapon': []}), \
             patch('sys.stdout', output):
            self.run_refresh({'Weapon': [['positive', 'Old']]},
                             {'Weapon': [['positive', 'Updated']]})
        self.assertIn('Review vanilla overrides for changed Wiki tooltips: Weapon', output.getvalue())


class BalanceGuideTests(unittest.TestCase):
    def test_short_circuit_cost_matches_plugin(self):
        source = (ROOT / 'tf2-server/tf/addons/sourcemod/scripting/balance/short_circuit_balance.sp').read_text(encoding='utf-8')
        cost = int(re.search(r'^#define ORB_COST (\d+)', source, re.MULTILINE).group(1))
        expected = f'Costs {cost} metal per energy ball.'
        self.assertIn(('negative', expected), stats.ADDED['Short Circuit'])
        lines = build.item_stats('Short Circuit', 'Short_Circuit', {})
        old = ('negative', 'Costs 65 metal per energy ball.', True, True)
        self.assertEqual(lines[lines.index(old) + 1], ('negative', expected, False, True))


if __name__ == '__main__':
    unittest.main()
