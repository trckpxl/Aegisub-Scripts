# trckpxl's Aegisub Scripts

[![Tests](https://github.com/trckpxl/Aegisub-Scripts/actions/workflows/test.yml/badge.svg)](https://github.com/trckpxl/Aegisub-Scripts/actions/workflows/test.yml)
[![Validate feed](https://github.com/trckpxl/Aegisub-Scripts/actions/workflows/validate-feed.yml/badge.svg)](https://github.com/trckpxl/Aegisub-Scripts/actions/workflows/validate-feed.yml)
[![Docs](https://github.com/trckpxl/Aegisub-Scripts/actions/workflows/docs.yml/badge.svg)](https://github.com/trckpxl/Aegisub-Scripts/actions/workflows/docs.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Aegisub automation scripts and modules by **trckpxl**, versioned and
distributed with
[DependencyControl](https://github.com/TypesettingTools/DependencyControl).
The repository is self-syncing: pushes to `main` refresh the updater feed,
run the DepUnit test suites, validate the feed against the official schema,
and deploy the documentation — everything runs in GitHub Actions, so the only
local requirements are Git, an editor, and Aegisub 3.4+ with DependencyControl
installed.

**Documentation:** <https://trckpxl.github.io/Aegisub-Scripts/>

## Packages

| Package | Type | Namespace | Description |
| ------- | ---- | --------- | ----------- |
| Example | Macro | `trckpxl.Example` | Trims spaces from selected dialogue lines. |
| Util | Module | `trckpxl.util` | Small string helpers shared by this repo's scripts. |

## Install

In Aegisub: **Automation → DependencyControl → Install Script → Add feed**,
then paste:

```
https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json
```

Install **Example** and its dependency **Util** is pulled in automatically.
Full instructions: [Getting started](https://trckpxl.github.io/Aegisub-Scripts/getting-started/).

## Repository layout

```
DependencyControl.json   # the updater feed (format 0.4.0), kept in sync by CI
macros/                  # automation scripts (flat, namespace-prefixed names)
  trckpxl.Example.lua
  trckpxl.Example/test.moon   # its DepUnit suite
modules/                 # modules (nested: namespace dots become directories)
  trckpxl/util.moon
  trckpxl/util/test.moon      # its DepUnit suite
docs/                    # MkDocs documentation (deployed to GitHub Pages)
.github/workflows/       # Update feed · Validate feed · Tests · Docs
```

The two example packages double as a **template** for new scripts — see the
[development guide](https://trckpxl.github.io/Aegisub-Scripts/development/).

## Development

```sh
git clone https://github.com/trckpxl/Aegisub-Scripts.git
cd Aegisub-Scripts
```

- **Release flow:** bump `script_version`/`version` in the source, add a
  `changelog` entry to `DependencyControl.json`, push to `main`. CI
  recalculates the SHA-1 hashes, syncs the channel version, stamps the
  release date, and commits the refreshed feed.
- **Tests:** DepUnit suites live next to their packages and run in CI on every
  push (`depctrl test`); they can also be run locally or from Aegisub's
  Automation menu — see [Testing](https://trckpxl.github.io/Aegisub-Scripts/testing/).
- **Docs:** edit `docs/` and push; the Docs workflow rebuilds and deploys the
  MkDocs site to GitHub Pages.

## License

[MIT](LICENSE) © 2026 trckpxl.
