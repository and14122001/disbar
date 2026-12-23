"""Tests for scripts/translation.py. Run with: python3 Tests/translation_test.py"""
import copy
import csv
import io
import json
import pathlib
import sys
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "scripts"))
from translation import CATALOG, Problem, dump, export, import_language, read_catalog, read_sheet

COUNT = "%@ and %lld more aren't trusted."


def unit(value, state="translated"):
    return {"stringUnit": {"state": state, "value": value}}


def example():
    more = {"argNum": 2, "formatSpecifier": "lld", "variations": {"plural": {
        "one": unit("%arg приложение"), "other": unit("%arg приложения")}}}
    return {"sourceLanguage": "en", "strings": {
        "Off": {"comment": "A switch", "localizations": {"ru": unit("Выкл."), "zh-Hans": unit("关闭", "needs_review")}},
        "Drag it.\n\n“Now”, %@": {},
        COUNT: {"comment": "Add plural forms if needed.", "localizations": {
            "ru": {**unit("«%@» и ещё %#@more@."), "substitutions": {"more": more}}}},
        "Old": {"extractionState": "stale"},
        "Disbar": {"shouldTranslate": False},
    }, "version": "1.0"}


def sheet(*rows, columns=("English", "Form", "Translation"), delimiter=","):
    output = io.StringIO()
    csv.writer(output, delimiter=delimiter, lineterminator="\n").writerows([columns, *rows])
    return output.getvalue()


class Translation(unittest.TestCase):
    def setUp(self):
        self.catalog = example()

    def add(self, language, text, confirmed=False):
        found, rows, _ = read_sheet(text)
        return import_language(self.catalog, language, found, rows, confirmed)

    def value(self, key, language):
        return self.catalog["strings"][key]["localizations"][language]

    def unchanged(self, result):
        self.assertEqual((result.changed, result.confirmed, result.unconfirmed, result.unknown), ({}, [], {}, []))

    def fails(self, expected, call, *arguments):
        with self.assertRaises(Problem) as caught:
            call(*arguments)
        self.assertIn(expected, str(caught.exception))

    def test_the_empty_sheet_has_every_string_once(self):
        rows = list(csv.reader(io.StringIO(export(self.catalog))))[1:]
        self.assertEqual([(row[0], row[1]) for row in rows], [
            ("Off", ""), ("Drag it.\n\n“Now”, %@", ""),
            (COUNT, "one"), (COUNT, "few"), (COUNT, "many"), (COUNT, "other")])
        self.assertEqual({row[2] for row in rows}, {""})
        self.unchanged(self.add("fr", export(self.catalog)))
        self.assertEqual(self.catalog, example())

    def test_plural_forms_are_written_out(self):
        rows = {row[1]: row[2] for row in csv.reader(io.StringIO(export(self.catalog, "ru"))) if row[0] == COUNT}
        self.assertEqual(rows, {"one": "«%1$@» и ещё %2$lld приложение.", "few": "", "many": "",
                                "other": "«%1$@» и ещё %2$lld приложения."})

    def test_an_unchanged_language_changes_nothing(self):
        real = json.loads(CATALOG.read_text(encoding="utf-8"))
        for catalog, languages in ((self.catalog, ["ru", "zh-Hans"]), (real, ["ru", "zh-Hans"])):
            before = copy.deepcopy(catalog)
            for language in languages:
                self.unchanged(import_language(catalog, language, read_sheet(export(catalog, language))[0]))
            self.assertEqual(catalog, before)

    def test_the_catalog_is_written_as_apple_writes_it(self):
        text = CATALOG.read_text(encoding="utf-8")
        self.assertEqual(dump(json.loads(text)), text)

    def test_a_new_language(self):
        self.assertEqual(self.add("fr", sheet(("Off", "", " Non "), ("Drag it.\n\n“Now”, %@", "", ""))).changed,
                         {"Off": ({}, {"other": "Non"})})
        self.assertEqual(self.value("Off", "fr"), unit("Non", "needs_review"))
        self.assertEqual(list(self.catalog["strings"]["Off"]["localizations"]), ["fr", "ru", "zh-Hans"])
        self.assertNotIn("localizations", self.catalog["strings"]["Drag it.\n\n“Now”, %@"])
        self.assertEqual(self.value("Off", "ru"), unit("Выкл."))

    def test_confirmed(self):
        self.assertEqual(self.add("zh-Hans", sheet(("Off", "", "关闭")), confirmed=True).confirmed, ["Off"])
        self.assertEqual(self.value("Off", "zh-Hans"), unit("关闭"))
        self.add("fr", sheet(("Off", "", "Non")), confirmed=True)
        self.assertEqual(self.value("Off", "fr"), unit("Non"))

    def test_plural_forms(self):
        self.add("fr", sheet((COUNT, "one", "%@ + %lld app"), (COUNT, "few", ""), (COUNT, "other", "%@ + %lld apps")))
        self.assertEqual(self.value(COUNT, "fr"), {"variations": {"plural": {
            "one": unit("%@ + %lld app", "needs_review"), "other": unit("%@ + %lld apps", "needs_review")}}})
        self.add("ja", sheet((COUNT, "one", ""), (COUNT, "other", "%@、他%lld")))
        self.assertEqual(self.value(COUNT, "ja"), unit("%@、他%lld", "needs_review"))
        self.fails("without “other”", self.add, "de", sheet((COUNT, "one", "%@ + %lld")))

    def test_changing_one_plural_form_keeps_the_others_unconfirmed(self):
        result = self.add("ru", sheet((COUNT, "few", "%1$@ + %2$lld")), confirmed=True)
        self.assertEqual(result.unconfirmed, {COUNT: ["one", "other"]})
        forms = self.value(COUNT, "ru")["variations"]["plural"]
        self.assertEqual({name: form["stringUnit"]["value"] for name, form in forms.items()}, {
            "one": "«%1$@» и ещё %2$lld приложение.", "few": "%1$@ + %2$lld",
            "other": "«%1$@» и ещё %2$lld приложения."})
        self.assertEqual({form["stringUnit"]["state"] for form in forms.values()}, {"needs_review"})

    def test_broken_text_names_its_row(self):
        self.fails("row 3: ", self.add, "fr", sheet(("Off", "", "Non"), (COUNT, "other", "%@ + plus")))

    def test_unknown_strings_are_skipped(self):
        rows = sheet(("Old", "", "Vieux"), ("Disbar", "", "Disbar"), ("Offf", "", "Non"), ("Gone", "", ""))
        self.assertEqual(self.add("fr", rows).unknown, ["Old", "Disbar", "Offf"])

    def test_other_delimiters_and_columns(self):
        for delimiter in ",;\t":
            found, _, _ = read_sheet(sheet(("a, b; c", "x"), columns=("Translation", "English"), delimiter=delimiter))
            self.assertEqual(found, {"x": {"other": "a, b; c"}})

    def test_text_outside_the_imported_columns_is_returned(self):
        _, _, others = read_sheet("English,Translation,Notes,\nOff,Non, merci,\nBack,Retour,,Hm?\n")
        self.assertEqual(others, [(2, "Off", "Notes", "merci"), (3, "Back", "", "Hm?")])

    def test_bad_sheets(self):
        self.fails("row 2: has more cells", read_sheet, "English,Translation\nOff,Non, merci\n")
        self.fails("twice", read_sheet, sheet(("Off", "", "a"), ("Off", "", "b")))
        self.fails("plural form", read_sheet, sheet(("Off", "several", "a")))
        self.fails("first row", read_sheet, "Off,Non\n")
        self.fails("first row", read_sheet, "")
        self.fails("valid CSV", read_sheet, 'English,Translation\nOff,"Non\n')

    def test_another_catalog(self):
        text = json.dumps({"sourceLanguage": "en", "strings": {
            "Off": {"localizations": {"en": unit("Off"), "zh-Hant-TW": unit("關閉")}}, "Gone": {}}})
        self.assertEqual(list(import_language(self.catalog, "zh-Hant", read_catalog(text, "zh-Hant")).changed), ["Off"])
        self.assertEqual(self.value("Off", "zh-Hant"), unit("關閉", "needs_review"))
        self.fails("It has: zh-Hant-TW", read_catalog, text, "ru")
        self.fails("It has: zh-Hant-TW", read_catalog, text, "zh-Hans")
        self.fails("It has: ru, zh-Hans", read_catalog, json.dumps(example()), "fr")
        self.fails("valid String Catalog", read_catalog, "[]", "fr")


if __name__ == "__main__":
    unittest.main(buffer=True)
