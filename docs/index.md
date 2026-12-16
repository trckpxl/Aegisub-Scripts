# trckpxl's Aegisub Scripts

Aegisub automation scripts and modules by **trckpxl**, versioned and
distributed with [DependencyControl](https://github.com/TypesettingTools/DependencyControl).
Everything in this repository — the scripts, the updater feed, the tests, and
these docs — lives on the `main` branch and is kept in sync by GitHub Actions.

## Packages

| Package | Type | Namespace | Description |
| ------- | ---- | --------- | ----------- |
| Example | Automation script (macro) | `trckpxl.Example` | Trims spaces from selected dialogue lines. |
| TagTool | Automation script (macro) | `trckpxl.TagTool` | Adds, removes and toggles ASS override tags, with one macro per action for hotkeys. |
| Util | Module | `trckpxl.util` | Small string helpers shared by the scripts in this repo. |
| Tags | Module | `trckpxl.tags` | ASS override tag helpers used by TagTool. |

The two example packages double as a **template**: copy `macros/trckpxl.Example.lua` to
start a new macro, or `modules/trckpxl/util.moon` to start a new module, and
follow the [development guide](development.md). See the [Tag Tool guide](tag-tool.md)
for the tag-editing macro and its configuration.

## Install

In Aegisub, open **Automation → DependencyControl → Install Script**, add this
feed:

```
https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json
```

then install **Example** or **TagTool** — its dependency (**Util** or
**Tags**) is pulled in automatically. See [Getting started](getting-started.md)
for details.

## Documentation

- [Getting started](getting-started.md) — installing the scripts in Aegisub
- [Tag Tool](tag-tool.md) — configuring tag actions and hotkeys
- [Development](development.md) — adding macros and modules to this repo
- [Testing](testing.md) — writing and running DepUnit suites
- [Continuous integration](ci.md) — what the GitHub Actions workflows do
- [The updater feed](feed.md) — how `DependencyControl.json` works

## License

[MIT](https://github.com/trckpxl/Aegisub-Scripts/blob/main/LICENSE) © 2026
trckpxl.
