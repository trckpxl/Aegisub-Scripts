# Tag Tool

**TagTool** (`trckpxl.TagTool`) adds, removes and toggles ASS override tags on
the selected dialogue lines. Each configured action is registered as its own
Aegisub macro, so you can give one action its own shortcut — for example one
hotkey adds `{\i1}` to the selected lines and another removes `{\an7}`.

The macro is a thin front end for the [`trckpxl.tags`](#the-trckpxltags-module)
module, which DependencyControl installs automatically.

## Installation

Install **TagTool** from the DependencyControl feed; its dependency **Tags**
is pulled in automatically. No configuration is required to get started: when
the configuration file does not exist, TagTool registers five built-in actions:

| Menu item | Mode | Tag | Effect |
| --------- | ---- | --- | ------ |
| **Add italics** | `add` | `{\i1}` | Adds `{\i1}` to each selected dialogue line. |
| **Remove \an7** | `remove` | `{\an7}` | Removes the exact tag `{\an7}` from each selected line. |
| **Toggle italics** | `toggle` | `{\i1}` | Removes `{\i1}` when the exact tag is present, otherwise adds it. |
| **Remove all tags** | `remove` | `*` | Removes every `{\...}` override block while keeping comment blocks. |
| **Remove comments** | `remove` | `#` | Removes every comment block (including empty `{}`) while keeping override tags. |

They appear under **Automation → TagTool**, together with the always-present
**Configure actions** and **Apply tag** macros.

## Hotkeys

Every configured action is a separate registered macro, so each one can be
bound to a different shortcut. In Aegisub's hotkey configuration, bind a key to
the command named

```
automation/lua/trckpxl.TagTool/TagTool/<display name>
```

With the default configuration the commands are:

| Action | Hotkey command |
| ------ | -------------- |
| Add italics | `automation/lua/trckpxl.TagTool/TagTool/Add italics` |
| Remove \an7 | `automation/lua/trckpxl.TagTool/TagTool/Remove \an7` |
| Toggle italics | `automation/lua/trckpxl.TagTool/TagTool/Toggle italics` |
| Remove all tags | `automation/lua/trckpxl.TagTool/TagTool/Remove all tags` |
| Remove comments | `automation/lua/trckpxl.TagTool/TagTool/Remove comments` |
| Configure actions | `automation/lua/trckpxl.TagTool/TagTool/Configure actions` |
| Apply tag | `automation/lua/trckpxl.TagTool/TagTool/Apply tag` |

The command name contains the action's **display name**. If you rename an
action in the configuration file, bind its hotkey to the new command name —
and reload automation scripts so Aegisub picks up the renamed macro.

## Configuration file

Actions are stored in a plain-text file next to Aegisub's user configuration:

| Platform | Path |
| -------- | ---- |
| Windows | `%APPDATA%\Aegisub\trckpxl.TagTool.conf` |
| Linux | `~/.aegisub/trckpxl.TagTool.conf` |
| macOS | `~/Library/Application Support/Aegisub/trckpxl.TagTool.conf` |

In Aegisub path notation this is `?user/trckpxl.TagTool.conf`. Each non-empty
line is one action:

```
mode|tag|display name
```

- `mode` is `add`, `remove` or `toggle`.
- `tag` is a braced override block such as `{\i1}`, `{\an7}` or
  `{\pos(120,300)}`. For `remove`, a tag without a value (for example `{\an}` or
  `{\pos}`) matches that tag with **any** value.
- In `remove` mode the `tag` field may instead be one of two wildcards: `*`
  removes every override tag block `{\...}` and keeps comment blocks; `#`
  removes every comment block — any braced block that does not start with `\`,
  including empty `{}` — and keeps override tags. Wildcards are only valid with
  `remove`; `add` and `toggle` reject them.
- `display name` is shown in the menu and used in the hotkey command. It must
  be unique and cannot be `Configure actions` or `Apply tag`. If the name is
  left empty, TagTool derives one from the mode and tag (`add {\i1}`).
- Lines whose first non-space character is `#` are comments; blank lines are
  ignored. The `|` character cannot appear inside a field.

Example configuration:

```
# My TagTool actions
add|{\i1}|Add italics
remove|{\an7}|Remove \an7
toggle|{\i1}|Toggle italics

# Remove any alignment tag, whatever its value
remove|{\an}|Remove alignment

# Add a position tag
add|{\pos(120,300)}|Position top-left

# Kill every tag, or only the comments
remove|*|Remove all tags
remove|#|Remove comments
```

A tag field may contain several tags in one block, such as `{\i1\b1}`.

### Loading and validation

- If the file does not exist, the built-in defaults are used silently.
- If the file exists but is invalid — a malformed line, an unknown mode, a bad
  tag block, a duplicate display name, a reserved display name, or no actions
  at all — TagTool falls back to the built-in defaults and writes the reason
  to the Aegisub log.
- The configuration is read when the script loads. After editing the file, use
  **Automation → Reload Automation scripts** so the new action list is
  registered (and new hotkey commands become available).

### Configure actions dialog

**Automation → TagTool → Configure actions** edits the same file from inside
Aegisub:

- The large text box is the source of truth. It shows the current configuration
  (or the defaults when the existing file was invalid) and you may edit it
  directly.
- The helper row builds one line for you: choose the mode, enter the tag and
  display name, then click **Append action**. The helper validates the fields
  with the same rules as the file parser and appends the formatted line to the
  text box.
- **Save** validates the whole text box, writes
  `?user/trckpxl.TagTool.conf`, and reminds you to reload automation scripts.
  If validation or writing fails, the error is shown and the dialog reopens
  with your text intact.
- **Cancel** leaves the file unchanged.

Saving changes the configuration on disk; the currently loaded action macros
stay in place until you reload automation scripts.

## Apply tag dialog

**Automation → TagTool → Apply tag** applies one tag once, without adding it to
the configuration file. It asks for:

- **Tag** — a braced tag block such as `{\i1}` or `{\an7}`. In `remove` mode you
  may also enter `*` to clear all override tags or `#` to clear all comment
  blocks.
- **Mode** — `add`, `remove` or `toggle`.
- **Match tag name only (any value)** — when checked, TagTool strips the value
  from the tag name for this operation: `remove` with `{\an7}` removes any
  `\an` value, `{\pos(120,300)}` removes any `\pos`, and `toggle` removes any
  value of the tag name if present, otherwise adds the tag. This option affects
  `remove` and `toggle`, not `add`.
- **Replace same-name tag when adding** — when checked (the default), adding
  `{\i1}` replaces an existing `{\i0}`; when unchecked, the new tag is appended
  without removing the existing same-name tag (an identical tag is still not
  duplicated).

The dialog remembers your last settings in memory for the rest of the Aegisub
session. Invalid tag input is reported and the dialog reopens so you can fix
it.

## What the actions do

All actions operate only on the selected **dialogue** lines; comment lines and
unselected lines are left untouched.

- **add** inserts the tag block at the end of the line's first override block.
  If the line has no override block, a new block is created at the start of the
  line. By default an existing tag with the same name is replaced (`{\i0}` plus
  `{\i1}` becomes `{\i1}`); an identical tag is not duplicated. Configured
  action macros always replace same-name tags.
- **remove** checks every override block in the line. A target with a value
  matches only that exact value: `{\an7}` removes `{\an7}` but leaves `{\an5}`.
  A target without a value matches the tag name with any value: `{\an}` removes
  `\an1`, `\an7`, ... and `{\pos}` removes `\pos(...)` including its arguments.
  Parameters in parentheses (`\pos(120,300)`, `\t(...)`) are treated as the
  tag's value. An override block left empty by the removal is removed from the
  line; a block that was already empty is left alone.
- **remove with `*`** strips every `{\...}` override block from the line, so all
  tags are gone while comment blocks and pre-existing empty `{}` stay. Use it to
  "kill all tags" without touching comments.
- **remove with `#`** strips every comment block — any `{...}` that does not
  start with `\`, including empty `{}` — while override tags stay. Use it to
  remove only comments; `*` followed by `#` leaves plain text.
- Using `*` or `#` with `add` or `toggle` is rejected with an error. Line breaks
  such as `\N` are never changed.
- **toggle** removes the exact tag when it is already present anywhere in the
  line; otherwise it adds it, replacing another value of the same tag name
  (`{\i0}` toggled with `{\i1}` becomes `{\i1}`).
- An undo point is created only when at least one selected line actually
  changes.

## The `trckpxl.tags` module

The module is available to other scripts through DependencyControl as
`trckpxl.tags`. Its functions return the new text and a `changed` boolean:

| Function | Purpose |
| -------- | ------- |
| `tags.add(text, block, opts)` | Add tags from a braced block. `opts.replaceSameName = false` appends without replacing same-name tags. |
| `tags.remove(text, target, opts)` | Remove an exact tag, a value-less tag family, or with `*`/`#` every override tag block or every comment block. |
| `tags.toggle(text, block, opts)` | Toggle a tag block. |
| `tags.has(text, target)` | Return `true` when a matching tag is present; `*` and `#` check for any tag block or any comment block. |
| `tags.parseAction(line)` | Parse a `mode|tag|name` configuration line; returns `nil` plus a reason for comments, blanks and invalid lines. |
| `tags.formatAction(action)` | Format an action table back into a configuration line. |

On invalid input `add`, `remove` and `toggle` return `nil` plus an error
message instead of the new text.
