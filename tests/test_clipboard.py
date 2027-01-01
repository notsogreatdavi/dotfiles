"""Uso: python3 -m unittest discover -s tests"""
import importlib.util
import struct
import sys
import tempfile
import unittest
from importlib.machinery import SourceFileLoader
from pathlib import Path

sys.dont_write_bytecode = True  # o install.sh liga tudo o que está em bin/
SCRIPT = Path(__file__).resolve().parent.parent / "bin/clipboard"
loader = SourceFileLoader("clipboard", str(SCRIPT))
clipboard = importlib.util.module_from_spec(importlib.util.spec_from_loader("clipboard", loader))
loader.exec_module(clipboard)

HINT = "x-kde-passwordManagerHint"


def png(width, height):
    return b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR" + struct.pack(">II", width, height)


class Selection:
    """faz o papel do xclip -o"""

    def __init__(self):
        self.offer(b"")

    def offer(self, data, targets=("TARGETS", "UTF8_STRING")):
        self.data = data
        self.targets = " ".join(targets).encode()

    def __call__(self, target):
        return self.targets if target == "TARGETS" else self.data


class ClipboardTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.history = clipboard.History(Path(temp.name))
        self.selection = Selection()
        self.now = 1000.0
        self.watcher = clipboard.Watcher(self.history, self.selection, lambda: self.now)

    def copy(self, data, *targets):
        self.selection.offer(data, *([targets] if targets else []))
        self.watcher.changed()

    def texts(self):
        return [item["text"] for item in self.history.items()]

    def test_newest_first_and_repeat_moves_to_top(self):
        for data in (b"um", b"dois", b"um"):
            self.copy(data)
        self.assertEqual(self.texts(), ["um", "dois"])

    def test_password_hint_is_never_stored(self):
        self.copy(b"segredo", "TARGETS", "UTF8_STRING", HINT)
        self.assertEqual(self.texts(), [])

    def test_password_arriving_between_type_check_and_read(self):
        answers = iter([b"TARGETS UTF8_STRING", b"segredo", f"TARGETS UTF8_STRING {HINT}".encode()])
        self.watcher.read = lambda target: next(answers)
        self.watcher.changed()
        self.assertEqual(self.texts(), [])

    def test_content_is_dropped_when_the_types_cannot_be_checked_again(self):
        answers = iter([b"TARGETS UTF8_STRING", b"talvez senha", None])
        self.watcher.read = lambda target: next(answers)
        self.watcher.changed()
        self.assertEqual(self.texts(), [])

    def test_clearing_removes_what_was_on_the_clipboard(self):
        for empty in (b"", b"\0"):
            self.copy(b"fica")
            self.copy(b"senha da extensao")
            self.copy(empty)
            self.assertEqual(self.texts(), ["fica"])

    def test_owner_offering_nothing_counts_as_cleared(self):
        self.copy(b"senha")
        self.copy(b"", "TARGETS", "TIMESTAMP")
        self.assertEqual(self.texts(), [])

    def test_blank_line_is_not_a_clear(self):
        self.copy(b"importante")
        for blank in (b"\n", b" "):
            self.copy(blank)
        self.assertEqual(self.texts(), ["importante"])

    def test_late_clear_keeps_the_item(self):
        self.copy(b"antigo")
        self.now += clipboard.CLEAR_WINDOW + 1
        self.copy(b"")
        self.assertEqual(self.texts(), ["antigo"])

    def test_clear_after_a_marked_password_keeps_the_previous_item(self):
        self.copy(b"fica")
        self.copy(b"segredo", "TARGETS", "UTF8_STRING", HINT)
        self.copy(b"")
        self.assertEqual(self.texts(), ["fica"])

    def test_unreadable_selection_is_ignored(self):
        self.copy(b"fica")
        self.selection.offer(None)
        self.watcher.changed()
        self.assertEqual(self.texts(), ["fica"])

    def test_image_keeps_size_and_file(self):
        self.copy(png(1920, 1080), "TARGETS", "image/png")
        item = self.history.items()[0]
        self.assertEqual((item["width"], item["height"]), (1920, 1080))
        self.assertEqual(self.history.image(item).read_bytes(), png(1920, 1080))
        self.history.remove(item["id"])
        self.assertFalse(self.history.image(item).exists())

    def test_limits(self):
        self.copy(b"x" * (clipboard.MAX_TEXT + 1))
        self.assertEqual(self.texts(), [])
        for number in range(clipboard.MAX_ITEMS + 5):
            self.copy(str(number).encode())
        self.assertEqual(len(self.texts()), clipboard.MAX_ITEMS)
        self.assertEqual(self.texts()[0], str(clipboard.MAX_ITEMS + 4))

    def test_total_size_drops_the_oldest(self):
        for number in range(70):
            self.history.add({"id": str(number), "kind": "text", "text": "", "size": 1 << 20, "time": 0})
        self.assertEqual(len(self.history.items()), clipboard.MAX_ITEMS)
        for number in range(10):
            self.history.add({"id": f"g{number}", "kind": "text", "text": "", "size": 10 << 20, "time": 0})
        self.assertLessEqual(sum(i["size"] for i in self.history.items()), clipboard.MAX_TOTAL)
        self.assertEqual(self.history.items()[0]["id"], "g9")

    def test_row_cannot_be_broken_by_the_content(self):
        item = {"kind": "text", "text": "a\tb\nc\0icon\x1f<b>&" + "z" * 200, "time": 0}
        row = clipboard.row(item, 0, None)
        self.assertEqual((row.count("\t"), row.count("\n"), row.count("\0"), row.count("\x1f")), (1, 1, 1, 1))
        label = row.split("\t")[0]
        self.assertTrue(label.startswith("a b cicon &lt;b&gt;&amp;z"), label)
        self.assertTrue(label.endswith("…"))

    def test_row_icon_follows_the_content(self):
        def icon(text):
            return clipboard.row({"kind": "text", "text": text, "time": 0}, 0, None).split("\x1f")[1]

        self.assertIn('color="#6BA3E8"', icon("#6BA3E8\n"))
        self.assertIn(clipboard.GLYPHS["link"], icon("https://notsogreatdavi.dev"))
        self.assertIn(clipboard.GLYPHS["text"], icon("git log --oneline"))

    def test_age(self):
        self.assertEqual([clipboard.age(s) for s in (5, 180, 7200, 200_000)],
                         ["agora", "3 min", "2 h", "2 d"])


if __name__ == "__main__":
    unittest.main()
