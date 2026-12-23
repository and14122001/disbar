#!/usr/bin/env python3
"""Reports what each language in a String Catalog is missing, and finds broken translations.

    strings_report.py Localizable.xcstrings     # exits 1 if a translation is broken
    strings_report.py --same old new            # exits 1 if the two catalogs differ

Tests: python3 Tests/strings_report_test.py
"""
import json
import re
import sys

SPECIFIER = re.compile(r"%(?:(\d+)\$)?(?:(lld|d|@)|#@(\w+)@)")


def arguments(text, substitutions=None):
    """The arguments a string uses, as {position: type}."""
    found, position = {}, 0
    for number, kind, name in SPECIFIER.findall(text.replace("%%", "")):
        position = int(number) if number else position + 1
        if name:
            # A substitution such as %#@apps@ stands for the argument it names.
            details = (substitutions or {}).get(name, {})
            found[details.get("argNum", position)] = details.get("formatSpecifier", "undefined")
        else:
            found[position] = "lld" if kind == "d" else kind
    return found


def units(node, plural=False):
    """Every (text, state, is_plural_form) under a localization, not counting substitutions."""
    if "stringUnit" in node:
        yield node["stringUnit"]["value"], node["stringUnit"]["state"], plural
    for kind, forms in node.get("variations", {}).items():
        for form in forms.values():
            yield from units(form, plural or kind == "plural")


def states(localization):
    """The state of every piece of text in a localization, including its substitutions."""
    for node in (localization, *localization.get("substitutions", {}).values()):
        for _, state, _ in units(node):
            yield state


def without_other(node):
    """Whether a set of plural forms has no “other”, which every language needs."""
    return any((kind == "plural" and "other" not in forms) or any(map(without_other, forms.values()))
               for kind, forms in node.get("variations", {}).items())


def problems(key, localization):
    expected = arguments(key)
    substitutions = localization.get("substitutions", {})
    main = list(units(localization))
    if not main:
        yield "has no text"
    if any(map(without_other, (localization, *substitutions.values()))):
        yield "has plural forms without “other”"

    for text, _, plural in main:
        if not text.strip():
            yield "is empty"
            continue
        used = arguments(text, substitutions)
        missing = [kind for position, kind in expected.items() if position not in used]
        wrong = any(expected.get(position) != kind for position, kind in used.items())
        # A plural form may leave its number out ("one app"), but nothing else.
        if wrong or (missing and not (plural and missing == ["lld"])):
            yield f"has different placeholders: {text!r}"
        if text.count("**") != key.count("**"):
            yield f"has different **bold** marks: {text!r}"

    for name, details in substitutions.items():
        forms = list(units(details))
        if not forms:
            yield f"has no text for %#@{name}@"
        for text, _, _ in forms:
            if not text.strip():
                yield f"has an empty form for %#@{name}@"
            # %arg is the substitution's own number.
            elif any(expected.get(position) != kind for position, kind in arguments(text.replace("%arg", "")).items()):
                yield f"has different placeholders in %#@{name}@: {text!r}"


def report(path):
    with open(path, encoding="utf-8") as file:
        catalog = json.load(file)
    source = catalog["sourceLanguage"]
    entries = {k: v for k, v in catalog["strings"].items() if v.get("shouldTranslate", True)}
    current = {k: v for k, v in entries.items() if v.get("extractionState") != "stale"}
    languages = sorted({l for v in entries.values() for l in v.get("localizations", {})} - {source})

    print(f"{len(current)} strings to translate. Languages: {', '.join([source, *languages])}")
    for key in sorted(entries.keys() - current.keys()):
        print(f"  no longer in the code: {key!r}")

    broken = False
    for language in languages:
        missing, unreviewed, bad = [], [], []
        for key, entry in current.items():
            localization = entry.get("localizations", {}).get(language)
            if localization is None or "new" in states(localization):
                missing.append(key)
                continue
            if "needs_review" in states(localization):
                unreviewed.append(key)
            bad += [f"{key!r} {problem}" for problem in problems(key, localization)]
        print(f"\n{language}: {len(current) - len(missing)} of {len(current)} translated")
        for title, items in (("missing", map(repr, missing)), ("needs review", map(repr, unreviewed)), ("BROKEN", bad)):
            for item in items:
                print(f"  {title}: {item}")
        broken = broken or bool(bad)
    return 1 if broken else 0


def same(first, second):
    with open(first, encoding="utf-8") as a, open(second, encoding="utf-8") as b:
        old, new = json.load(a)["strings"], json.load(b)["strings"]
    for key in sorted(old.keys() | new.keys()):
        if key not in old:
            print(f"  not in the catalog: {key!r}")
        elif key not in new or old[key] != new[key]:
            print(f"  changed or no longer in the code: {key!r}")
    return 0 if old == new else 1


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "--same":
        sys.exit(same(sys.argv[2], sys.argv[3]))
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(report(sys.argv[1]))
