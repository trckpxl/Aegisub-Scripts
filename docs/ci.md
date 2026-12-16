# Continuous integration

Four GitHub Actions workflows keep this repository working. All of them run
on GitHub's infrastructure — locally you only need Git, an editor, and
Aegisub with DependencyControl.

| Workflow | File | Triggers | What it does |
| -------- | ---- | -------- | ------------ |
| Update feed | `.github/workflows/depctrl.yml` | push to `main` touching scripts, modules, or the feed | Recalculates hashes/versions/dates in `DependencyControl.json` and commits the result |
| Validate feed | `.github/workflows/validate-feed.yml` | push/PR touching the feed | Checks `DependencyControl.json` against the official feed schema |
| Tests | `.github/workflows/test.yml` | every push and PR to `main` | Runs all DepUnit suites headlessly with `depctrl test` |
| Docs | `.github/workflows/docs.yml` | push to `main` touching `docs/` or `mkdocs.yml` | Rebuilds MkDocs and deploys to GitHub Pages |

## Update feed

Runs the official `depctrl update-feed --mark-released` from a checkout of the
[DependencyControl](https://github.com/TypesettingTools/DependencyControl)
repository (its latest release, falling back to `main`):

- **Hashes** — every file listed in the feed gets the SHA-1 of the working
  copy, including `type: "test"` suites.
- **Versions** — the CLI requires each package headlessly and reads the
  version back from `script_version` / the module's `DependencyControl` record,
  so the feed always matches the source.
- **Release dates** — a channel whose content changed is marked unreleased and
  then stamped with the current date, so `released` records when each build
  actually shipped.
- **Schema** — the feed is validated against the bundled schema before it is
  written back.

If anything changed, the workflow commits
`ci(feed): refresh file hashes and versions [skip ci]` directly to `main`; the
`[skip ci]` suffix stops the commit from re-triggering itself.

## Validate feed

A second, independent schema check with
[`check-jsonschema`](https://github.com/python-jsonschema/check-jsonschema)
against
[`schemas/feed/v0.4.0.json`](https://raw.githubusercontent.com/TypesettingTools/DependencyControl/main/schemas/feed/v0.4.0.json).
It runs on pull requests too, so a broken feed is caught before merge.

## Tests

Checks out the DependencyControl CLI, sets up LuaJIT (with Lua 5.2
compatibility) and LuaRocks with the rocks the CLI needs, then runs:

```sh
lua _depctrl/depctrl.lua test
```

The CLI loads every package in the feed from this checkout (via the feed's
`localFileBasePaths`), discovers its suite, runs the tests, and writes one
CTRF JSON report per package to `ctrf/`. Results are published as a commit
status and uploaded as a build artifact.

The workflow currently runs on `ubuntu-latest` only. To extend it to Windows
or macOS, add the OS to the matrix and copy the MSVC LuaJIT build and zlib
steps from
[DependencyControl's own test workflow](https://github.com/TypesettingTools/DependencyControl/blob/main/.github/workflows/test.yml).

## Docs

Installs `mkdocs-material` and runs `mkdocs gh-deploy --force`, pushing the
built site to the `gh-pages` branch, which GitHub Pages serves at
<https://trckpxl.github.io/Aegisub-Scripts/>. Enable **Settings → Pages →
Source: Deploy from a branch → gh-pages** once after creating the repository.
