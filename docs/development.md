# Development

This page describes the repository layout and how to add your own macros and
modules. The existing packages — `macros/trckpxl.Example.lua`,
`macros/trckpxl.TagTool.lua`, `modules/trckpxl/util.moon` and
`modules/trckpxl/tags.moon` — are deliberately small and complete; read them
alongside this guide.

## Repository layout

```
Aegisub-Scripts/
├── DependencyControl.json          # the updater feed (see The updater feed)
├── macros/
│   ├── trckpxl.Example.lua         # an automation script (flat, namespace-prefixed name)
│   ├── trckpxl.Example/
│   │   └── test.moon               # its DepUnit suite (nested, one folder per namespace)
│   ├── trckpxl.TagTool.lua         # multi-action macro with per-action registration
│   └── trckpxl.TagTool/
│       └── test.moon
├── modules/
│   └── trckpxl/
│       ├── util.moon               # a module (dots in the namespace become directories)
│       ├── util/
│       │   └── test.moon           # its DepUnit suite
│       ├── tags.moon
│       └── tags/
│           └── test.moon
├── docs/                           # this MkDocs documentation
├── mkdocs.yml
└── .github/workflows/              # feed sync, validation, tests, docs deploy
```

Two rules govern file placement, and DependencyControl derives everything else
from the namespace:

- **Automation scripts** are *flat*: `macros/<namespace>.lua` (or `.moon`),
  with no subdirectories.
- **Modules** are *nested*: `modules/<namespace with dots replaced by path
  separators>.moon`, e.g. `trckpxl.util` → `modules/trckpxl/util.moon`.

## Adding a macro

1. Copy `macros/trckpxl.Example.lua` to `macros/<your.namespace>.lua`. The file
   name must start with the namespace.
2. Adjust the header globals:

   ```lua
   script_name = "My Macro"
   script_description = "One-line summary shown in dialogs"
   script_author = "trckpxl"
   script_version = "1.0.0" -- @{your.namespace:version}
   script_namespace = "your.namespace"
   ```

   The `-- @{your.namespace:version}` comment is a marker the DependencyControl
   tooling uses to keep the file and the feed in step — keep it.

3. Keep the `DependencyControl` record block, update its feed URL if you are
   working in another repository, and declare the modules your macro needs:

   ```lua
   depRec = DependencyControl({
       feed = "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json",
       {
           -- one table per dependency: { namespace, version = minimum version }
           { "trckpxl.util", version = "1.0.0" },
       },
   })
   util = depRec:requireModules()
   ```

   The dependencies are passed as a single positional argument holding an
   array of specs — one inner table per dependency. Passing a bare spec (no
   outer array) makes DependencyControl treat the spec's fields as separate
   dependency entries, so the module silently loses its version floor.

4. Register your macros through DependencyControl (this hooks update checks and
   exposes them to the test suite):

   ```lua
   depRec:registerMacros({
       { "My Macro", "Description shown in the menu.", process },
   })
   ```

5. Add a matching entry to `DependencyControl.json` under `macros` — see
   [The updater feed](feed.md) for the fields. The `files` array must list the
   script (and its test suite, `type: "test"` if present); the SHA-1 hashes,
   the channel version, and the release date are refreshed by CI on the next
   push, but the `name`, `author`, `description`, and `changelog` entries are
   yours to write.

## Adding a module

1. Copy `modules/trckpxl/util.moon` to
   `modules/<namespace path>/<name>.moon` (dots → directories).
2. Fill in the `DependencyControl` record — for modules the namespace is
   declared explicitly as `moduleName`:

   ```moon
   depRec = DependencyControl {
     name: "My Module"
     version: "1.0.0" -- @{your.namespace:version}
     description: "What it does."
     author: "trckpxl"
     moduleName: "your.namespace"
     url: "https://github.com/trckpxl/Aegisub-Scripts"
     feed: "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json"
   }
   ```

3. Build your module table, expose the version record on it, and finalize with
   `register`, which returns the module and wires up test discovery:

   ```moon
   mymod = {}
   -- ... define functions ...
   mymod.version = depRec   -- lets dependents version-check this module
   return depRec\register mymod
   ```

   The `mymod.version = depRec` line is required: DependencyControl reads the
   record from the module table's `version` field when another package declares
   a minimum version for this module. Without it, dependents fail with
   "Module '<namespace>' is missing a version record".

4. Add the package entry under `modules` in `DependencyControl.json`.

Modules may be written in Lua or MoonScript; Aegisub ships both loaders, and
the CI toolchain installs MoonScript as well.

## Releasing

1. Bump `script_version` (macros) or `version` (modules) in the source file.
2. Add a `changelog` entry for the new version in `DependencyControl.json`.
3. Push to `main`.

CI does the rest: the **Update feed** workflow recalculates every file hash,
reads the new version back from your source, stamps `released` with the push
date, validates the feed against the official schema, and commits the result.
You never edit SHA-1 values by hand.

## Conventions

- Everything in this repository — code, comments, commit messages, workflow
  names, and documentation — is written in English.
- Macro and module files are commented for readers who will copy them as
  starting points; keep the comments when you fork one.
- Each package ships a DepUnit suite next to its source; see
  [Testing](testing.md).
