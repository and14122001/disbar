#!/usr/bin/env python3
"""Moves one language between Localizable.xcstrings and a spreadsheet (CSV) that anyone can fill in.

    translation.py export             # an empty spreadsheet, for a new language
    translation.py export ru          # one language, with its current translations
    translation.py import ru FILE     # adds a filled-in .csv, or one language from an .xcstrings file
    translation.py import ru FILE --confirmed   # its contributor has confirmed every string in it

Exports go to standard output. An import changes nothing if any of its translations is broken. Changed
strings are marked “needs review”, or “translated” with --confirmed. Blank ones are left as they are.

Tests: python3 Tests/translation_test.py
"""
import csv
import io
import json
import pathlib
import re
import sys

from strings_report import SPECIFIER, problems

CATALOG = pathlib.Path(__file__).resolve().parent.parent / "Localizable.xcstrings"
COLUMNS = ["English", "Form", "Translation", "Notes"]
SHEET_FORMS = ["one", "few", "many", "other"]
FORMS = ["zero", "one", "two", "few", "many", "other"]


class Problem(Exception):
    """Something the person running the script has to fix."""


def translatable(catalog):
    return {key: entry for key, entry in catalog["strings"].items()
            if entry.get("shouldTranslate", True) and entry.get("extractionState") != "stale"}


def numbered(text):
    """The text with a number in every placeholder: “%@ of %lld” becomes “%1$@ of %2$lld”."""
    count = 0

    def number(match):
        nonlocal count
        if match[1]:
            return match[0]
        count += 1
        return f"%{count}${match[2]}"
    return SPECIFIER.sub(number, text)


def forms(localization):
    """The text of a localization as {plural form: text}. Text without plural forms is under “other”."""
    if "stringUnit" in localization and "substitutions" not in localization:
        return {"other": localization["stringUnit"]["value"]}
    if set(localization) == {"variations"} and set(localization["variations"]) == {"plural"}:
        plural = localization["variations"]["plural"]
        if all("stringUnit" in form for form in plural.values()):
            return {name: form["stringUnit"]["value"] for name, form in plural.items()}
    # “%@ and %#@more@”, where “more” has the plural forms. Write each one out as a whole sentence.
    substitutions = localization.get("substitutions", {})
    if "stringUnit" in localization and "variations" not in localization and len(substitutions) == 1:
        (name, details), = substitutions.items()
        plural = details.get("variations", {}).get("plural", {})
        number = f"%{details.get('argNum')}${details.get('formatSpecifier')}"
        if "argNum" in details and plural and all("stringUnit" in form for form in plural.values()):
            sentence = localization["stringUnit"]["value"]
            return {form: numbered(sentence.replace(f"%#@{name}@", unit["stringUnit"]["value"].replace("%arg", number)))
                    for form, unit in plural.items()}
    raise Problem("uses variations that don't fit in a spreadsheet; edit it in Xcode")


def has_plurals(entry):
    """Whether translators should be offered plural forms: its comment says so, or a language has them."""
    return "plural" in entry.get("comment", "").lower() or any(
        "substitutions" in l or "variations" in l for l in entry.get("localizations", {}).values())


def export(catalog, language=None):
    output = io.StringIO()
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(COLUMNS)
    for key, entry in translatable(catalog).items():
        localization = entry.get("localizations", {}).get(language)
        try:
            current = forms(localization) if localization else {}
        except Problem as problem:
            raise Problem(f"{key!r} {problem}")
        names = [n for n in FORMS if n in SHEET_FORMS or n in current] if has_plurals(entry) else [""]
        for name in names:
            writer.writerow([key, name, current.get(name or "other", ""), entry.get("comment", "")])
    return output.getvalue()


def read_sheet(text):
    """{key: {form: text}} and {key: its first row number} from a filled-in spreadsheet."""
    header = text.split("\n", 1)[0]
    # Some spreadsheet apps save with semicolons or tabs, depending on the region.
    delimiter = max(",;\t", key=header.count)
    try:
        rows = list(csv.reader(io.StringIO(text), delimiter=delimiter, strict=True))
    except csv.Error as error:
        raise Problem(f"The file isn't a valid CSV: {error}")
    columns = [name.strip() for name in rows[0]] if rows else []
    if not {"English", "Translation"} <= set(columns):
        raise Problem("The first row has to name the columns “English” and “Translation”.")

    found, first_rows, wrong = {}, {}, []
    for number, row in enumerate(rows[1:], start=2):
        if not any(cell.strip() for cell in row):
            continue
        if len(row) < len(columns):
            row += [""] * (len(columns) - len(row))
        cells = dict(zip(columns, row))
        key, form, value = cells["English"], cells.get("Form", "").strip().lower(), cells["Translation"].strip()
        if form and form not in FORMS:
            wrong.append(f"row {number}: {form!r} isn't a plural form ({', '.join(FORMS)})")
            continue
        texts = found.setdefault(key, {})
        first_rows.setdefault(key, number)
        if (form or "other") in texts:
            wrong.append(f"row {number}: {key!r} is in the file twice")
        texts[form or "other"] = value
    if wrong:
        raise Problem("\n".join(wrong))
    return found, first_rows


def read_catalog(text, language):
    """The same from another catalog, using its one translated language if it doesn't have `language`."""
    try:
        submitted = json.loads(text)
        source, strings = submitted["sourceLanguage"], submitted["strings"]
    except (ValueError, KeyError, TypeError) as error:
        raise Problem(f"The file isn't a valid String Catalog: {error!r}")
    languages = {l for entry in strings.values() for l in entry.get("localizations", {})} - {source}
    if language not in languages:
        if len(languages) != 1:
            raise Problem(f"The file doesn't have {language}. It has: {', '.join(sorted(languages)) or 'no translations'}.")
        language, = languages
        print(f"Using the file's {language} translations.")
    found, wrong = {}, []
    for key, entry in strings.items():
        if language in entry.get("localizations", {}):
            try:
                found[key] = forms(entry["localizations"][language])
            except Problem as problem:
                wrong.append(f"{key!r} {problem}")
    if wrong:
        raise Problem("\n".join(wrong))
    return found, {}


def unit(text, state):
    return {"stringUnit": {"state": state, "value": text}}


def merged(entry, language, new, confirmed):
    """The entry's localization with the new text, or None if nothing in it changes."""
    old = entry.get("localizations", {}).get(language)
    current = forms(old) if old else {}
    texts = {**current, **new}
    if texts == current:
        return None
    # Only confirm what the contributor saw: every form of the text has to be in the file.
    state = "translated" if confirmed and set(new) == set(texts) else "needs_review"
    if set(texts) == {"other"}:
        return unit(texts["other"], state)
    return {"variations": {"plural": {name: unit(texts[name], state) for name in FORMS if name in texts}}}


def confirm(node):
    """Marks every piece of text in a localization as translated, and says whether that changed anything."""
    changed = False
    for name, value in node.items():
        if name == "stringUnit":
            changed = changed or value["state"] != "translated"
            value["state"] = "translated"
        elif isinstance(value, dict):
            changed = confirm(value) or changed
    return changed


def import_language(catalog, language, found, rows, confirmed=False):
    """Adds {key: {form: text}} to the catalog. Returns the changed, confirmed and unknown keys."""
    entries = translatable(catalog)
    changed, newly_confirmed, unknown, wrong = [], [], [], []
    for key, texts in found.items():
        texts = {form: text for form, text in texts.items() if text.strip()}
        if not texts:
            continue
        if key not in entries:
            unknown.append(key)
            continue
        entry = entries[key]
        where = f"row {rows[key]}: " if key in rows else ""
        try:
            localization = merged(entry, language, texts, confirmed)
        except Problem as problem:
            wrong.append(f"{where}{key!r} {problem}")
            continue
        if localization is None:
            old = entry["localizations"][language]
            if confirmed and texts == forms(old) and confirm(old):
                newly_confirmed.append(key)
            continue
        wrong += [f"{where}{key!r} {problem}" for problem in problems(key, localization)]
        localizations = {**entry.get("localizations", {}), language: localization}
        entry["localizations"] = dict(sorted(localizations.items()))
        changed.append(key)
    if wrong:
        raise Problem("\n".join(wrong))
    return changed, newly_confirmed, unknown


def dump(catalog):
    """The catalog as Apple's tools write it, so that a change shows only what changed."""
    return json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))


def main(arguments):
    confirmed = "--confirmed" in arguments
    arguments = [a for a in arguments if a != "--confirmed"]
    catalog = json.loads(CATALOG.read_text(encoding="utf-8"))
    language = arguments[1] if len(arguments) > 1 else None
    known = {l for entry in catalog["strings"].values() for l in entry.get("localizations", {})}
    if language == catalog["sourceLanguage"]:
        raise Problem("English is written in the code, not translated.")

    if arguments[:1] == ["export"] and len(arguments) <= 2 and not confirmed:
        if language and language not in known:
            raise Problem(f"There's no {language} yet. For a new language, leave it out.")
        # The mark at the start tells Excel that the file is UTF-8.
        sys.stdout.buffer.write(("\ufeff" + export(catalog, language)).encode())
        return
    if arguments[:1] != ["import"] or len(arguments) != 3:
        sys.exit(__doc__)

    if not re.fullmatch(r"[a-z]{2,3}(-[A-Z][a-z]{3})?(-([A-Z]{2}|[0-9]{3}))?", language):
        raise Problem(f"{language!r} isn't a language code. Use Apple's, such as fr, pt-BR or zh-Hant.")
    file = pathlib.Path(arguments[2])
    try:
        # Spreadsheet apps can change the line breaks, including those inside a cell.
        text = file.read_bytes().decode("utf-8-sig").replace("\r\n", "\n").replace("\r", "\n")
    except UnicodeDecodeError:
        raise Problem("The file isn't UTF-8. Save it again as “CSV UTF-8”.")
    except OSError as error:
        raise Problem(f"Can't read the file: {error}")
    found, rows = read_catalog(text, language) if file.suffix == ".xcstrings" else read_sheet(text)
    changed, newly_confirmed, unknown = import_language(catalog, language, found, rows, confirmed)

    if language not in known and changed:
        print(f"{language} is new.")
    for key in unknown:
        print(f"  skipped, not in the app: {key!r}")
    print(f"{len(changed)} strings changed, {len(newly_confirmed)} others confirmed, {len(unknown)} skipped.")
    if changed or newly_confirmed:
        CATALOG.write_text(dump(catalog), encoding="utf-8")
        print("Now run: python3 scripts/strings_report.py Localizable.xcstrings")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Problem as problem:
        sys.exit(f"error: nothing was changed.\n{problem}" if "import" in sys.argv[1:2] else f"error: {problem}")
