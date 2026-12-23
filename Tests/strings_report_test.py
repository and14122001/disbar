"""Tests for scripts/strings_report.py. Run with: python3 Tests/strings_report_test.py"""
import contextlib
import io
import json
import pathlib
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "scripts"))
from strings_report import problems, report, states

KEY = "%@ and %lld more aren't trusted."


def unit(value, state="translated"):
    return {"stringUnit": {"state": state, "value": value}}


def plural(**forms):
    return {"variations": {"plural": {name: unit(value) for name, value in forms.items()}}}


def substituted(text="%1$@ + %#@more@", spec="lld", **forms):
    return {**unit(text), "substitutions": {"more": {"argNum": 2, "formatSpecifier": spec, **plural(**forms)}}}


class Problems(unittest.TestCase):
    def ok(self, key, localization):
        self.assertEqual(list(problems(key, localization)), [])

    def broken(self, key, localization, expected):
        self.assertTrue(any(expected in p for p in problems(key, localization)), list(problems(key, localization)))

    def test_plain_text(self):
        self.ok("Off", unit("Выкл."))
        self.ok("%@ of %lld", unit("%2$lld: %1$@"))
        self.broken("Off", unit(" "), "is empty")
        self.ok(KEY, unit("%2$lld + %@"))
        self.broken(KEY, unit("%1$@ + %lld"), "placeholders")
        self.broken("Step %lld", unit("Шаг"), "placeholders")
        self.broken("Used %@", unit("Был %lld"), "placeholders")
        self.broken("Click **OK**", unit("Нажмите OK"), "bold")

    def test_plural_forms(self):
        self.ok(KEY, plural(one="%1$@ и ещё %2$lld", other="%1$@ и ещё %2$lld"))
        self.broken(KEY, plural(one="%1$@ и ещё одно", other="%1$@ и ещё %2$lld"), "placeholders")
        self.broken(KEY, plural(one="ещё %2$lld", other="%1$@ и ещё %2$lld"), "placeholders")
        self.broken(KEY, plural(one="%1$@ и ещё %2$lld"), "without “other”")

    def test_substitutions(self):
        self.ok(KEY, substituted(one="%arg приложение", few="%arg приложения", other="%arg приложений"))
        self.ok(KEY, substituted(text="%#@more@ + %@", other="%arg"))
        self.broken(KEY, substituted(one="одно приложение", other="%arg приложений"), "needs %arg")
        self.broken(KEY, substituted(few="", other="%arg"), "empty form")
        self.broken(KEY, substituted(other="%arg of %@"), "no other placeholder")
        self.broken(KEY, substituted(few="%arg"), "without “other”")
        self.broken(KEY, substituted(spec="@", other="%arg"), "placeholders")
        self.broken(KEY, substituted(text="ещё %#@more@", other="%arg"), "placeholders")
        self.broken(KEY, unit("%1$@ + %#@more@"), "placeholders")

    def test_states_include_substitutions(self):
        localization = substituted(other="%arg")
        localization["substitutions"]["more"]["variations"]["plural"]["few"] = unit("%arg", "needs_review")
        self.assertIn("needs_review", states(localization))

    def test_broken_new_text_fails_the_report(self):
        localization = substituted(few="", other="%arg")
        localization["substitutions"]["more"]["variations"]["plural"]["few"] = unit("", "new")
        catalog = {"sourceLanguage": "en", "strings": {KEY: {"localizations": {"ru": localization}}}}
        with tempfile.NamedTemporaryFile("w", suffix=".xcstrings") as file:
            json.dump(catalog, file)
            file.flush()
            with contextlib.redirect_stdout(io.StringIO()) as output:
                self.assertEqual(report(file.name), 1)
        self.assertIn("missing", output.getvalue())


if __name__ == "__main__":
    unittest.main()
