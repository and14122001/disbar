# Localization

## Help translate Disbar

You only need a spreadsheet app and a GitHub account.

1. **Get the file.** Open [`translation-template.csv`](translation-template.csv) and click **Download raw file**. To fix or finish a language Disbar already has, fill in only the rows you want to change.
2. **Fill in the Translation column** and leave the others as they are. A partly finished file is fine: blank rows change nothing, and text without a translation shows in English.
3. **Save it as CSV.** In Excel, choose **CSV UTF-8**. In Numbers, choose **File › Export To › CSV**.
4. **[Open a translation issue](https://github.com/stuible/disbar/issues/new?title=Translation%3A%20&body=%2A%2ALanguage%3A%2A%2A%0A%0A%2A%2AFile%3A%2A%2A%20drag%20your%20CSV%20file%20here.%20If%20GitHub%20won%27t%20take%20it%2C%20zip%20it%20first.%0A%0A%2A%2AChecked%3F%2A%2A%20Leave%20one%20of%20these%3A%0A-%20I%27ve%20read%20every%20translation%20in%20the%20file%2C%20and%20each%20one%20is%20correct%20and%20reads%20naturally.%0A-%20Some%20still%20need%20checking%3A%0A%0APartly%20finished%20translations%20are%20welcome.%0A)**, attach the file, and say whether you've read every translation and it's correct and reads naturally.

A few things to keep:

- **Placeholders** such as `%@` (a name) and `%lld` (a number). The Notes column says what each one is. If your language needs them in a different order, number them by their place in the English text: `%2$lld … %1$@`.
- **Bold marks**, as in `**OK**`, and line breaks.
- **Names from macOS**, such as **Privacy & Security**: use the exact words macOS shows in your language. Keep **Disbar** as it is.

Sentences with a count have a row for each plural form: `one`, `few`, `many` and `other`. Fill in the ones [your language uses](https://www.unicode.org/cldr/charts/latest/supplemental/language_plural_rules.html), always including `other`, and add a row for `zero` or `two` if it needs them. Keep the number in every form.

If you'd rather open a pull request, run `python3 scripts/translation.py import fr your-file.csv` with your language's code and commit `Localizable.xcstrings`, or edit that file in Xcode. Please also say in the pull request whether you've checked every translation.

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

   Nothing is saved if a translation is broken; the script lists the rows to fix. Strings that are no longer in the app are skipped and listed.
2. New and changed strings are marked `needs_review`. Once the contributor has confirmed everything in their file, import it again with `--confirmed`, which marks those strings `translated`. The app includes every translation in the catalog, whatever its state, even `new`.
3. Compare names that come from macOS, such as **Bypass System Protections**, with the words macOS shows in that language.
4. Run `./scripts/sync-strings.sh` and `./build.sh`. Then quit Disbar, so macOS doesn't bring the running copy forward instead, and look at every screen of the new build in the language:

   ```bash
   open "$PWD/build/Disbar.app" --args -AppleLanguages "(fr)"
   ```
5. Credit the contributor on the commit with `scripts/coauthor.sh`.

To send someone a file with a language's current translations, run `python3 scripts/translation.py export ru > ru.csv`.
