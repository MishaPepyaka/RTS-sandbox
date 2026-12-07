import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class DemoCatalogTests(unittest.TestCase):
    def test_locales_cover_the_same_nonempty_messages(self):
        english = json.loads((ROOT / 'game/locales/en.json').read_text())
        russian = json.loads((ROOT / 'game/locales/ru.json').read_text())
        self.assertEqual(english.keys(), russian.keys())
        for catalog in (english, russian):
            for key, message in catalog.items():
                with self.subTest(key=key):
                    self.assertIsInstance(message, str)
                    self.assertTrue(message.strip())

    def test_base_unit_names_are_translated(self):
        units = json.loads((ROOT / 'game/data/units.json').read_text())
        for language in ('en', 'ru'):
            catalog = json.loads((ROOT / f'game/locales/{language}.json').read_text())
            for kind in units:
                self.assertIn(kind, catalog)
