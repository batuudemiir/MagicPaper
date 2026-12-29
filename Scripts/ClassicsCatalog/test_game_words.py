"""Her masalın hece oyunu kelimesi katalogdaki kimlikle eşleşir ve metinde geçer (Mac derlemesi beklemeden)."""
import json
from pathlib import Path
import re
import unittest

MODEL = Path(__file__).resolve().parents[2] / "MagicPaper/Screens/Gunluk/Model"


def words_in(pages):
    text = " ".join(pages).replace("I", "ı").replace("İ", "i").lower()
    return set(re.findall(r"[^\W\d_]+", text))


class GameWordsTests(unittest.TestCase):
    def test_every_tale_has_its_word(self):
        tales = json.loads((MODEL / "classics_catalog.json").read_text())["tales"]
        words = json.loads((MODEL / "game_words.json").read_text())
        by_id = {word["id"]: word for word in words}
        self.assertEqual(len({word["term"] for word in words}), len(words))
        for tale in tales:
            with self.subTest(tale["slug"]):
                self.assertIn(tale["id"], by_id)
                word = by_id[tale["id"]]
                self.assertEqual(word["tale"], tale["slug"])
                for narration in ("soft", "classic"):
                    if tale.get(narration):
                        self.assertIn(word["surface"], words_in(tale[narration]["pages"]))


if __name__ == "__main__":
    unittest.main()
