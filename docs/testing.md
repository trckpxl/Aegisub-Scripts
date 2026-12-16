# Testing

Every package in this repository ships a [DepUnit](https://github.com/TypesettingTools/DependencyControl#dependencycontrol-for-users)
suite next to its source. CI runs them headlessly on every push; you can also
run them locally or from inside Aegisub.

## Suite locations

| Package type | Suite file | Require identifier (CLI) |
| ------------ | ---------- | ------------------------ |
| Macro `trckpxl.Example` | `macros/trckpxl.Example/test.moon` | `trckpxl.Example.test` |
| Macro `trckpxl.TagTool` | `macros/trckpxl.TagTool/test.moon` | `trckpxl.TagTool.test` |
| Module `trckpxl.util` | `modules/trckpxl/util/test.moon` | `trckpxl.util.test` |
| Module `trckpxl.tags` | `modules/trckpxl/tags/test.moon` | `trckpxl.tags.test` |

The feed's `localFileBasePaths` templates tell the `depctrl` CLI where each
suite lives in this checkout, so `depctrl test` picks them up automatically.
A suite is a single MoonScript file that constructs and **returns** a
`UnitTestSuite`:

```moon
UnitTestSuite = require "l0.DependencyControl.UnitTestSuite"

return UnitTestSuite "trckpxl.util", (util) ->
  {
    Trim: {
      _description: "util.trim: strips leading and trailing whitespace."

      stripsBothEnds: (ut) ->
        ut\assertEquals util.trim("  hello  "), "hello"
    }
  }
```

## The import function

The second argument to `UnitTestSuite` is a function that returns the test
classes. DependencyControl calls it with:

1. **the subject under test** — for a module its own table; for a macro a map
   of its registered macros keyed by name (each entry carries `process`,
   `validate`, and `isActive`). The macro map fills in *after* the import runs,
   so read it inside test bodies, not while building classes.
2. **dependencies** — a numerically indexed table of the package's loaded
   `requiredModules`, in declaration order.
3. **extras** — a module's own table again, or a macro's `testExports`
   (internals you pass as the third argument to `registerMacros`).
4. **a controls object** — helpers such as `requireTest`.

Keys starting with `_` are not tests: `_description` documents a class,
`_order` fixes the execution order of its tests, and `_setup`/`_teardown` run
around every test in the class.

Assertions available on the `ut` argument include `assertEquals`,
`assertNil`, `assertNotNil`, `assertTrue`, `assertFalse`, `assertFunction`,
`assertContains`, `assertMatches`, `assertErrorMsgMatches`, and `ut\stub(...)`
for replacing collaborators.

## Running the tests in CI

Nothing to do — the [Tests workflow](ci.md#tests) runs `depctrl test` on every
push and pull request, publishes a status check, and uploads the CTRF reports
as build artifacts.

## Running the tests locally

You need Git, LuaJIT (built with `LUAJIT_ENABLE_LUA52COMPAT`), LuaRocks, and a
checkout of DependencyControl — the same tooling CI uses, nothing from this
repository:

```sh
git clone https://github.com/TypesettingTools/DependencyControl.git
luarocks install moonscript
luarocks install luafilesystem
luarocks install argparse
luarocks install lua-schema
luarocks install lpeg

cd Aegisub-Scripts
lua ../DependencyControl/depctrl.lua test
```

Per-package CTRF reports are written to `ctrf/`. Use
`--target-module <namespace>` / `--target-macro <namespace>` to run a single
package.

## Running the tests inside Aegisub

Copy a suite to the DepUnit folder — the namespace's dots become directories:

| Suite | Destination |
| ----- | ----------- |
| `macros/trckpxl.Example/test.moon` | `?user/automation/tests/DepUnit/macros/trckpxl/Example.moon` |
| `macros/trckpxl.TagTool/test.moon` | `?user/automation/tests/DepUnit/macros/trckpxl/TagTool.moon` |
| `modules/trckpxl/util/test.moon` | `?user/automation/tests/DepUnit/modules/trckpxl/util.moon` |
| `modules/trckpxl/tags/test.moon` | `?user/automation/tests/DepUnit/modules/trckpxl/tags.moon` |

Reload automation scripts; the suite registers itself under
**Automation → DependencyControl → Run Tests**, with one entry per test class
plus **[All]**. Macro suites are registered automatically when the macro
loads; module suites appear once the module has been required.
