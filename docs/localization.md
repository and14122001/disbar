# Localization

**Want to translate Disbar? See [Translating Disbar](translating.md).** This page is about how translations work in the code, and how to add one that someone has sent.

## How it works

Disbar uses Apple's String Catalogs. Every piece of text a user can see, in every language, is in `Localizable.xcstrings`, and `build.sh` compiles it into the app. macOS picks the language, and people can change it for Disbar alone in **System Settings › General › Language & Region › Applications**. Text that isn't translated yet shows in English.

All languages share that one file, so two branches that each add a language can conflict on every string. Contributors send a spreadsheet for one language instead, and `scripts/translation.py` adds it. If a pull request conflicts, import its language again on top of `main` rather than merging by hand.

When a translation counts as verified, and what to ask its contributor, is under **Translations** in [`AGENTS.md`](../AGENTS.md).

## Writing text in the code

The English text in the code is the key, so write it where it's used and run `scripts/sync-strings.sh` afterwards.

- **SwiftUI:** string literals in `Text`, `Button`, `Section` and so on are localized already. A view or property that passes text along uses `LocalizedStringResource`, not `String`.
- **AppKit** (alerts, file panels): `String(localized: "…")`.
- **Not for translation** (app names, version numbers): `Text(verbatim:)`. The questions in **Report an Issue…** also stay in English, since issues are answered in English.
- **Whole sentences only.** Don't build one from pieces: other languages order words differently. Write each variant out, as `MainStatusHeader.untrustedMessage` does.
- **Counts:** put the number in the string (`"\(count) more"`). Each language adds its plural forms in the catalog.
- **Comments:** if a string is short or has a placeholder, explain it in the catalog's `comment` for translators.

Changing English text makes a new key. Its translations stay behind under the old key, marked stale, until someone moves or removes them.

## Keeping the catalog in step

This needs full Xcode. Run `./build.sh` once first, since it downloads Sparkle.

```bash
./scripts/sync-strings.sh          # adds new strings, marks removed ones stale, and updates the spreadsheet
./scripts/sync-strings.sh --check  # changes nothing; fails if either is out of date or a translation is broken
```

Both end with a report for each language: how many strings are confirmed, to review, unfinished or missing, and any broken ones (wrong placeholders or **bold** marks, or empty). For the report alone, which doesn't need Xcode, run `python3 scripts/strings_report.py Localizable.xcstrings`.

`scripts/release.sh` runs the check before it notarizes. Missing and unreviewed strings are reported but don't stop a release. The scripts have their own tests: `python3 Tests/strings_report_test.py` and `python3 Tests/translation_test.py`.

## Adding a contributor's translation

1. Import it, using Apple's language code: `fr`, `pt-BR`, `zh-Hans`, `zh-Hant`. It takes the spreadsheet, or an `.xcstrings` file that has the language.

   ```bash
   python3 scripts/translation.py import fr ~/Downloads/french.csv
   ```

   Nothing is saved if a translation is broken; the script lists the rows to fix. It also lists text it replaced, strings that are no longer in the app, and notes the contributor left in other columns.
2. New and changed strings are marked `needs_review`. Once the contributor has confirmed everything in their file, import it again with `--confirmed`, which marks those strings `translated`. That import replaces what's in the catalog, so make any corrections in the file, and have the contributor confirm that version. The app includes every translation in the catalog, whatever its state, even `new`.
3. Compare names that come from macOS, such as **Bypass System Protections**, with the words macOS shows in that language.
4. Run `./scripts/sync-strings.sh` and `./build.sh`. Then quit Disbar, so macOS doesn't bring the running copy forward instead, and look at every screen of the new build in the language:

   ```bash
   open "$PWD/build/Disbar.app" --args -AppleLanguages "(fr)"
   ```
5. Credit the contributor on the commit with `scripts/coauthor.sh`.

To send someone a file with a language's current translations, run `python3 scripts/translation.py export ru > ru.csv`.
