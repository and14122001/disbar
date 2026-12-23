# Localization

Disbar uses Apple's String Catalogs. Every piece of text a user can see, in every language, is in `Localizable.xcstrings`, and `build.sh` compiles it into the app. macOS picks the language, and people can change it for Disbar alone in **System Settings › General › Language & Region › Applications**. Text that isn't translated yet shows in English.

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

## The script

Both forms need full Xcode, and end with a report for each language: missing strings, strings that need review, and broken translations (wrong placeholders or **bold** marks, or empty).

```bash
./scripts/sync-strings.sh          # adds new strings to the catalog and marks removed ones stale
./scripts/sync-strings.sh --check  # changes nothing; fails if the catalog is out of date or a translation is broken
```

The report has its own tests: `python3 Tests/strings_report_test.py`. `scripts/release.sh` runs the check before it notarizes. Missing and unreviewed strings are reported but don't stop a release.

## Adding or updating a language

1. Open `Localizable.xcstrings` in Xcode and add the language, or add its entries to the JSON. Use Apple's language codes: `zh-Hans`, `zh-Hant`, `ru`.
2. Mark each string `needs_review` until its contributor has confirmed it, then `translated`. The app includes every translation in the catalog, whatever its state, even `new`, so check the report before a release.
   Every plural form needs its number, even “one”: Russian uses that form for 21 as well.
3. For names that come from macOS, such as **Bypass System Protections**, use the exact words macOS shows in that language.
4. Run `./scripts/sync-strings.sh` and `./build.sh`. Then quit Disbar, so macOS doesn't bring the running copy forward instead, and look at every screen of the new build in the language:

   ```bash
   open "$PWD/build/Disbar.app" --args -AppleLanguages "(ru)"
   ```
