# Translating Disbar

Thanks for helping! You can add a new language, finish one, or fix a sentence that reads badly. You need a spreadsheet app and a GitHub account, but not Xcode or Git.

- [Send a translation](#send-a-translation)
- [Writing a good translation](#writing-a-good-translation)
- [Placeholders](#placeholders)
- [Sentences with a count](#sentences-with-a-count)
- [Improving a language Disbar already has](#improving-a-language-disbar-already-has)
- [What happens next](#what-happens-next)
- [If you'd rather open a pull request](#if-youd-rather-open-a-pull-request)

## Send a translation

1. **Check that nobody else is on it.** Look through the [open issues and pull requests](https://github.com/stuible/disbar/issues?q=is%3Aopen%20label%3Alocalization) for your language. If there's one already, offer to help there.
2. **Get the spreadsheet.** Open [`translation-template.csv`](translation-template.csv) and click **Download raw file** (the arrow above the table). If your spreadsheet app then shows everything in one column, import the file instead of opening it, and choose a comma as the separator.
3. **Fill in the Translation column.** Leave the other columns as they are: Disbar uses the English text to find where each translation goes. You don't have to finish. Blank rows show in English.
4. **Read it all through once more.** You can start from a machine translation, but then read and correct every sentence yourself.
5. **Save it as CSV.** In Excel, choose **CSV UTF-8**. In Numbers, choose **File › Export To › CSV**.
6. **[Open a translation issue](https://github.com/stuible/disbar/issues/new?title=Translation%3A%20&body=%2A%2ALanguage%3A%2A%2A%0A%0A%2A%2AFile%3A%2A%2A%20drag%20your%20CSV%20file%20here.%20If%20GitHub%20won%27t%20take%20it%2C%20zip%20it%20first.%0A%0A%2A%2AChecked%3F%2A%2A%20Leave%20one%20of%20these%3A%0A-%20I%27ve%20read%20every%20translation%20in%20the%20file%2C%20and%20each%20one%20is%20correct%20and%20reads%20naturally.%0A-%20Some%20still%20need%20checking%3A%0A%0APartly%20finished%20translations%20are%20welcome.%0A)** and attach the file. Say which language it is, including the region or script if that matters (such as Brazilian Portuguese or Traditional Chinese). Also say whether you've read every translation and each one is correct and reads naturally.

## Writing a good translation

- **Make it sound natural.** Translate what a sentence means, not word by word. Disbar's English is short and plain, so yours can be too.
- **Use macOS's own words.** For the names of settings and buttons in macOS, such as **Privacy & Security** or **Full Disk Access**, use exactly what macOS shows in your language, so people can find them. To check, switch your Mac's language in **System Settings › General › Language & Region**.
- **Keep Disbar as Disbar.** Don't translate other apps' names either.
- **Keep the bold marks.** Text between `**` and `**` is bold in the app: `Click **Open Settings…**` becomes `Cliquez sur **Ouvrir les réglages…**`.
- **Keep line breaks** where the English has them.
- **Read the Notes column.** It explains rows that are short or have a placeholder. If something's still unclear, ask in your issue.

## Placeholders

`%@` and `%lld` are filled in when Disbar runs. `%@` is text, such as an app's name, and `%lld` is a number. Every placeholder in the English has to be in your translation too, spelled exactly the same.

| English | Translation |
|---|---|
| `Step %lld of 3` | `Étape %lld sur 3` |
| `Last used %@` | `Utilisé %@` |

If there are two and your language needs them in another order, number them by their place in the English. In `%@ and %lld more…`, the name is `%1$@` and the number is `%2$lld`, wherever you put them.

## Sentences with a count

Many languages change a sentence with the number in it: “1 app”, “2 apps”. Those sentences have a row for each form, named in the **Form** column: `one`, `few`, `many` and `other`.

- Fill in the forms your language uses, and leave the rest blank. The [Unicode plural rules](https://www.unicode.org/cldr/charts/latest/supplemental/language_plural_rules.html) list them for every language.
- Always fill in `other`. If your language has no plural forms, as in Chinese or Japanese, it's the only one you need.
- Write the whole sentence in every form, and keep the number even in `one`. Russian uses that form for 21 as well.
- If your language uses `zero` or `two`, as Arabic does, copy a row and change its form.

For example, in French:

| Form | Translation |
|---|---|
| `one` | `%1$@ et %2$lld autre app ne sont pas fiables…` |
| `few` | |
| `many` | |
| `other` | `%1$@ et %2$lld autres apps ne sont pas fiables…` |

## Improving a language Disbar already has

For a sentence or two, [open an issue](https://github.com/stuible/disbar/issues/new) with the current text and what it should say.

For more than that, use the spreadsheet and fill in only the rows you want to change. If you'd like one with the current translations already in it, ask in an issue.

## What happens next

1. The file is checked for missing placeholders and added to Disbar. If something needs fixing or is missing, you'll be asked about it in your issue.
2. Once you've confirmed that every translation is correct, your issue gets the **translation verified** label.
3. You're credited as a co-author of the change that adds your translation.

When Disbar's text changes later, new sentences show in English until someone translates them. You're welcome to, but you don't have to keep a language up to date.

## If you'd rather open a pull request

Fill in the spreadsheet as above, then add it with your [language's code](https://developer.apple.com/documentation/xcode/choosing-localization-regions-and-scripts), such as `fr`, `pt-BR` or `zh-Hant`. This needs Python 3 but not Xcode:

```bash
python3 scripts/translation.py import fr your-file.csv
python3 scripts/strings_report.py Localizable.xcstrings
```

The first command adds your language, or lists the rows that need fixing. The second shows what's still missing. Commit only `Localizable.xcstrings`.

You can also edit `Localizable.xcstrings` in Xcode. Either way, say in the pull request whether you've read every translation and each one is correct and reads naturally.

To see your language in the app, build it with `./build.sh` ([requirements](../README.md#requirements)), quit Disbar, and open the new build in your language:

```bash
open "$PWD/build/Disbar.app" --args -AppleLanguages "(fr)"
```
