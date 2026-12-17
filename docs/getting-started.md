# Getting started

How to install the scripts from this repository into Aegisub, and how updates
arrive afterwards.

## Prerequisites

- **Aegisub 3.4 or newer** (the automation Lua API used by these scripts).
- **DependencyControl** installed — it provides the installer, the updater,
  and the module loader the scripts rely on. Follow the installation
  instructions in the
  [DependencyControl README](https://github.com/TypesettingTools/DependencyControl#dependencycontrol-for-users).

## Installing a script

1. In Aegisub, open **Automation → DependencyControl → Install Script**.
2. Choose **Add feed** and paste this repository's feed URL:

   ```
   https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json
   ```

3. Select **Example** or **TagTool** from the list and confirm the install.

DependencyControl downloads the macro to `?user/automation/autoload` and, via
the feed's `requiredModules`, installs its module (**Util** for Example, **Tags**
for TagTool) into `?user/automation/include` in the same pass.

After installation, Example appears under **Automation → Example → Trim Spaces**,
and TagTool appears under **Automation → TagTool** with the default actions
**Add italics**, **Remove \an7**, **Toggle italics**, **Remove all tags** and
**Remove comments**. Each TagTool action is
its own macro, so each can be bound to a separate hotkey; see the
[Tag Tool guide](tag-tool.md) for the configuration file, hotkey command names
and the Configure actions / Apply tag dialogs.

## Updating

DependencyControl checks the feed for new versions on a schedule and whenever
a script runs. Because every push to `main` refreshes the feed automatically
(see [Continuous integration](ci.md)), the feed always advertises the current
files, hashes, and versions of this repository — accepting an update in
Aegisub always brings in exactly what is on `main`.

## Manual installation (without DependencyControl)

Not recommended: the auto-updater and module resolution stop working. If you
nevertheless want to copy files by hand:

| Content | Destination |
| ------- | ----------- |
| `macros/*.lua`, `macros/*.moon` | `?user/automation/autoload` |
| `modules/**/*.moon`, `modules/**/*.lua` | `?user/automation/include` (dots in namespaces become directories) |

On Windows the `?user` root is `%APPDATA%\Aegisub`; on Linux it is
`~/.aegisub`; on macOS it is
`~/Library/Application Support/Aegisub`.
