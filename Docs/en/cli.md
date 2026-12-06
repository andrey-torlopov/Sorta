# The command-line companion

[Русский](../ru/cli.md) · [Documentation](index.md) · [Quick start](quick-start.md) · [GUI features](features.md)

[PhotoSorterCLI](https://github.com/andrey-torlopov/PhotoSorterCLI) provides interactive photo tools in macOS Terminal. It shares [PhotoSorterCore](https://github.com/andrey-torlopov/PhotoSorterCore) with Sorta and is installed separately. Sorta works without the CLI.

Choose **CLI** on the main screen in Sorta and open the [PhotoSorterCLI repository](https://github.com/andrey-torlopov/PhotoSorterCLI). Under [Releases](https://github.com/andrey-torlopov/PhotoSorterCLI/releases), download the Apple Silicon installer. For version 1.0.0 the file is `photos-sorter-cli-1.0.0-arm64.pkg`. Open it and follow the installer. The CLI requires macOS 15.0 or later.

## Start in Terminal

```sh
photos-sorter-cli --version
photos-sorter-cli --help
photos-sorter-cli --language en
```

The last command opens the interactive menu. Choose a number, then enter the paths and options requested. This is an interactive interface: operation names and file paths are not command-line subcommands.

The packaged executable is intended for `/usr/local/bin/photos-sorter-cli`. A packaged installation does not require Xcode; source builds have their own prerequisites in the CLI repository.

## Six operations

| Number | Menu operation | Result |
|---|---|---|
| 1 | Convert DNG to HEIC | Converts DNG files; deletion of sources is optional and off by default. |
| 2 | Sort files into Photos(Videos)/Year/Month | Copies or moves supported media, with optional date-based renaming and date correction. |
| 3 | Fix dates in files | Updates supported media file date attributes from available date information. |
| 4 | Set a specific date in files | Applies the date you enter to supported media file date attributes. |
| 5 | Check filename dates against internal dates | Reports name/date mismatches without changing the checked files. |
| 6 | Convert PNG to HEIC | Converts PNG files, with the same optional source deletion as DNG conversion. |

Choose **7** to change the menu language. Choose **0** to exit the menu. Folder scans include subfolders. DNG/PNG conversion collects output in the selected root folder. Sorting uses the destination tree when folder structure is enabled; without it, each file's existing folder is used. [GUI file-behavior details](features.md) describe the shared date and format boundaries.

## Language and input in 1.0.0

Use `--language ru` or `--language en`; `--lang` is an alias. The choice applies to that invocation and is not saved. CLI language selection is independent of Sorta's Settings.

Without the flag, the first non-empty value in `LC_ALL`, `LC_MESSAGES`, then `LANG` selects the language. Supported choices are Russian and English; unsupported explicit locales use English. If those variables are absent, the CLI checks supported macOS preferred languages, then uses English.

Both interfaces accept `yes`/`no`, `y`/`n`, `да`/`нет` and `д`/`н`. Enter selects the displayed default; the deletion default is **No**. At an input prompt, **Ctrl-D** cancels incomplete input and exits. `--help` and `--version` only print information and do not process photographs.

## Use working copies

Start with a small sample and keep deletion off. Review the sorting configuration before confirming it. Date operations modify the selected files in place; conversion uses lossy HEIC. Cancellation or leaving the program does not restore changes already completed.

Inspect output, dates and diagnostics before expanding to a full archive. For questions, use [support](../../SUPPORT.md) or the CLI project's own documentation.

---

[Documentation](index.md) · [GUI features](features.md) · [Data and privacy](data-and-privacy.md) · [Release status](releases.md) · [README](../../README.md) · [Русский](../ru/cli.md)
