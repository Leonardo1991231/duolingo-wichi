import base64
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("editorial", Path(__file__).with_name("servidor.py"))
editorial = importlib.util.module_from_spec(spec)
spec.loader.exec_module(editorial)


class EditorialTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        root = Path(self.temp.name)
        self.media = root / "media"
        self.catalog = root / "catalogo.json"
        self.patches = [
            patch.object(editorial, "MEDIA", self.media),
            patch.object(editorial, "CATALOG", self.catalog),
        ]
        for p in self.patches:
            p.start()
            self.addCleanup(p.stop)
        self.entry = {"id": "uno", "wichi": "palabra", "castellano": "traducción"}

    def test_file_is_named_by_content(self):
        self.entry["imagen"] = {"name": "foto.png", "data": base64.b64encode(b"image").decode()}
        result = editorial.prepare_entry(self.entry)
        self.assertTrue(result["imagen"]["asset"].endswith(".png"))
        self.assertEqual(list(result["_files"].values()), [b"image"])

    def test_invalid_media_is_rejected(self):
        self.entry["audio"] = {"url": "http://example.com/a.mp3"}
        with self.assertRaises(ValueError):
            editorial.prepare_entry(self.entry)
        self.entry["audio"] = {"name": "a.exe", "data": "YQ=="}
        with self.assertRaises(ValueError):
            editorial.prepare_entry(self.entry)

    def test_publication_updates_existing_entry(self):
        with patch.object(editorial, "git", return_value=""):
            with patch.object(editorial, "git", side_effect=lambda *a: "main" if a[0] == "branch" else ""):
                self.assertTrue(editorial.publish(self.entry)["published"])
                self.entry["castellano"] = "otra traducción"
                editorial.publish(self.entry)
        catalog = editorial.read_json(self.catalog)
        self.assertEqual(len(catalog), 1)
        self.assertEqual(catalog[0]["castellano"], "otra traducción")

    def test_remove_entry(self):
        editorial.write_json(self.catalog, [self.entry, {"id": "dos"}])
        with patch.object(editorial, "git", side_effect=lambda *a: "main" if a[0] == "branch" else ""):
            self.assertTrue(editorial.remove_entry("uno")["published"])
        self.assertEqual(editorial.read_json(self.catalog), [{"id": "dos"}])

    def test_failed_push_is_reported(self):
        def git(*args):
            if args[0] == "branch":
                return "main"
            if args[0] == "push":
                raise ValueError("sin conexión")
            return ""
        with patch.object(editorial, "git", side_effect=git):
            self.assertFalse(editorial.publish(self.entry)["published"])
        self.assertEqual(len(editorial.read_json(self.catalog)), 1)


if __name__ == "__main__":
    unittest.main()
