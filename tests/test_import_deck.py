import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from deck_import.import_deck import parse

ROOT = Path(__file__).resolve().parents[1] / "deck_import"
MOX = """1 Rona, Herald of Invasion // Rona, Tolarian Obliterator (MOM) 75
1 Sol Ring (CMM) 396 *F* #Ramp
98 Island (M21) 263
SIDEBOARD:
1 Island (M21) 264
"""


class ImportTest(unittest.TestCase):
    def test_archidekt_reference(self):
        deck = parse((ROOT / "rona.txt").read_text())
        counts = {k: sum(r["quantity"] for r in rows) for k, rows in deck.items()}
        self.assertEqual(counts, {"commanders": 1, "library": 99, "excluded": 8})
        self.assertEqual(deck["commanders"][0]["printing_key"], "mom:75")
        self.assertEqual(deck["library"][0]["collector"], "KLD-192")

    def test_moxfield(self):
        with self.assertRaisesRegex(ValueError, "No commander"):
            parse(MOX)
        deck = parse("\ufeff" + MOX.replace("\n", "\r\n"), ["Rona, Herald of Invasion"])
        self.assertEqual(deck["commanders"][0]["printing_key"], "mom:75")
        self.assertEqual(deck["library"][0]["categories"], ["Ramp"])
        self.assertTrue(deck["library"][0]["foil"])
        self.assertEqual(deck["library"][1]["quantity"], 98)
        self.assertEqual(deck["excluded"][0]["collector"], "264")

    def test_identity_and_sections(self):
        deck = parse("// Commanders\n1 A\n1 B\nDeck:\n1 Island (M21) 001 *E*\n1 Island (m21) 002\nConsidering:\n1 C")
        a, b = deck["library"]
        self.assertEqual(a["card_key"], b["card_key"])
        self.assertEqual(a["finish"], "etched")
        self.assertNotEqual(a["printing_key"], b["printing_key"])
        self.assertEqual(len(deck["commanders"]), 2)
        self.assertIsNone(deck["commanders"][0]["printing_key"])
        self.assertEqual(len(deck["excluded"]), 1)

    def test_csv(self):
        deck = parse('Quantity,Name,Edition Code,Collector Number,Category,Secondary Categories,Finish,Scryfall ID\n'
                     '1,"Rona, Herald of Invasion",MOM,75,Commander,Draw,Foil,example\n'
                     '1,Island,m21,263,Land,,,\n1,Island,m21,264,Land,Maybeboard{noDeck},,')
        self.assertEqual(deck["commanders"][0]["scryfall_id"], "example")
        self.assertEqual(len(deck["excluded"]), 1)
        self.assertEqual(len(deck["library"]), 1)
        second = parse('Count,Name,Edition,Collector Number,Board\n1,A,ABC,1,Commander\n1,B,ABC,2,Mainboard')
        self.assertEqual(second["library"][0]["printing_key"], "abc:2")

    def test_bad_rows(self):
        for text in ["", "1 A *CMDR*\n0 B", "1 A *CMDR*\n1 B [", "Quantity,Name\n1,A,extra"]:
            with self.assertRaises(ValueError):
                parse(text)
        with self.assertRaisesRegex(ValueError, "not found"):
            parse("1 A *CMDR*\n1 B\n1 C [Maybe{noDeck}]", ["C"])

    def test_cli_preserves_previous_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "deck.txt"
            out = Path(tmp) / "test.json"
            source.write_text(MOX)
            cmd = [sys.executable, str(ROOT / "import_deck.py"), str(source),
                   "--commander", "Rona, Herald of Invasion", "--output", str(out)]
            subprocess.run(cmd, check=True, capture_output=True)
            saved = out.read_bytes()
            self.assertEqual(len(json.loads(saved)["commanders"]), 1)
            source.write_text("broken")
            self.assertNotEqual(subprocess.run(cmd, capture_output=True).returncode, 0)
            self.assertEqual(out.read_bytes(), saved)
