# The updater feed

`DependencyControl.json` at the repository root is the **updater feed**: the
single file DependencyControl clients read to discover, install, and update
the packages in this repository. Users subscribe to it once:

```
https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json
```

This repository uses **feed format 0.4.0** — the current version, which adds
per-file-type templates (`fileBaseUrls`, `localFileBasePaths`) and
author-defined variables used by the CLI tooling.

## Anatomy

```jsonc
{
  "dependencyControlFeedFormatVersion": "0.4.0",
  "name": "trckpxl's Aegisub Scripts",
  "description": "Aegisub automation scripts and modules by trckpxl.",
  "maintainer": "trckpxl",

  // Template variables, referenced as @{name} anywhere below.
  "baseUrl": "https://github.com/trckpxl/Aegisub-Scripts",
  "url": "@{baseUrl}",
  "fileBaseUrl": "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/",

  // Per-file-type URL templates, rolled down from the root to every package.
  "fileBaseUrls": {
    "script": "@{fileBaseUrl}@{scriptTypeSection}/@{namespacePath}@{fileName}",
    "test":   "@{fileBaseUrl}@{scriptTypeSection}/@{namespacePath}/test@{fileName}"
  },

  // The local-mode counterparts: where the CLI finds each file in this checkout.
  "localFileBasePaths": {
    "script": "@{localFileBasePath}@{scriptTypeSection}/@{namespacePath}@{fileName}",
    "test":   "@{localFileBasePath}@{scriptTypeSection}/@{namespacePath}/test@{fileName}"
  },

  "macros": { /* flat layout: overridden templates + packages */ },
  "modules": { /* nested layout: inherits the root templates */ }
}
```

### Template variables

Strings throughout the feed may contain `@{variable}` placeholders. Built-ins
include `@{namespace}`, `@{namespacePath}` (dots → path separators),
`@{scriptTypeSection}` (`macros` or `modules`), `@{fileName}`, `@{version}`,
and `@{channel}`; `@{fileBaseUrl}` and `@{localFileBasePath}` are *rolling* —
once set at a level, they propagate to everything beneath until overridden.

### Sections and the flat/nested split

The root templates use `@{namespacePath}`, which matches the **nested** module
layout (`modules/trckpxl/util.moon`). Macros live **flat**
(`macros/trckpxl.Example.lua`), so the `macros` section overrides the
templates with `@{namespace}`:

```jsonc
"macros": {
  "fileBaseUrls": {
    "script": "@{fileBaseUrl}@{scriptTypeSection}/@{namespace}@{fileName}",
    "test":   "@{fileBaseUrl}@{scriptTypeSection}/@{namespace}/test@{fileName}"
  },
  "localFileBasePaths": { /* same, with @{localFileBasePath} */ },
  "trckpxl.Example": { /* the package */ }
}
```

### A package entry

```jsonc
"trckpxl.Example": {
  "name": "Example",
  "description": "Trim spaces from selected dialogue lines.",
  "author": "trckpxl",
  "url": "@{baseUrl}#@{namespace}",
  "channels": {
    "main": {
      "version": "1.0.0",
      "released": "2026-12-16",   // ISO date; null means "unreleased build"
      "default": true,            // the channel installed by default
      "files": [
        { "name": ".lua", "url": "@{fileBaseUrl}", "sha1": "11F7…" },
        { "name": ".moon", "url": "@{fileBaseUrl}", "sha1": "8987…", "type": "test" }
      ],
      "requiredModules": [
        { "moduleName": "trckpxl.util", "version": "1.0.0" }
      ]
    }
  },
  "changelog": { "1.0.0": ["Initial release: …"] }
}
```

- **`files`** — one entry per shipped file. `name` is the path relative to the
  package's install directory (`.lua`/`.moon` for the main file, `/Sub.moon`
  for submodules); `url` is `@{fileBaseUrl}` whenever a `fileBaseUrls` map is
  in effect, and the matching template (chosen by the file's `type`, `script`
  when absent) expands it to the real download URL. Entries with
  `"type": "test"` are installed into the tests tree instead of the automation
  tree.
- **`sha1`** — uppercase hex digest used to verify downloads. Never edit these
  by hand; the **Update feed** workflow recomputes them on every push.
- **`requiredModules`** — dependencies installed together with the package.
  The version is a *minimum*; entries from this repository's own feed resolve
  automatically.
- **`changelog`** — version-keyed release notes shown to users. This is the
  one field CI cannot derive: add an entry when you bump a version.

## How CI keeps it honest

On every push to `main`, the **Update feed** workflow runs
`depctrl update-feed --mark-released`: it requires each package headlessly,
reads versions from the sources, hashes every listed file (including test
suites), stamps `released` on channels whose content changed, validates the
result against the official schema, and commits the updated feed. The
**Validate feed** workflow independently re-checks the file against
[`schemas/feed/v0.4.0.json`](https://raw.githubusercontent.com/TypesettingTools/DependencyControl/main/schemas/feed/v0.4.0.json).

## Reserved keys

Section containers (`macros`, `modules`) may also carry the bare template keys
`fileBaseUrl`, `fileBaseUrls`, `localFileBasePath`, and `localFileBasePaths`
to override the root values for that section. Package keys must be valid
namespaced identifiers (`[A-Za-z0-9_-]+` separated by dots), so they can never
collide with those reserved names.
