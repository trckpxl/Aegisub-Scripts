-- DepUnit suite for the trckpxl.Example macro.
-- Run it from the repository root with `depctrl test` (CI does this for every push),
-- or from Aegisub's Automation menu after installing this file to
-- ?user/automation/tests/DepUnit/macros/trckpxl/Example.moon.
--
-- The import function receives the record's currently registered macros keyed by
-- name, its loaded requiredModules in order, any testExports, and a controls
-- object. Read `macros` inside the test bodies: the suite is imported while the
-- script is still registering, so the map fills in afterwards.
UnitTestSuite = require "l0.DependencyControl.UnitTestSuite"

return UnitTestSuite "trckpxl.Example", (macros, dependencies) ->
  -- A stand-in subtitle file: reads and writes through to a plain array of line
  -- tables, which is all the macro's process function touches.
  makeSubs = (lines) ->
    setmetatable {}, {
      __index: (t, i) -> lines[i]
      __newindex: (t, i, v) -> lines[i] = v
    }

  {
    Registration: {
      _description: "The macro registers with DependencyControl and loads its module."

      -- registerMacros exposes every macro by name, carrying its unhooked process
      registersMacro: (ut) ->
        ut\assertNotNil macros["Trim Spaces"]
        ut\assertFunction macros["Trim Spaces"].process

      -- the declared requiredModules reach the suite as dependencies, in order
      loadsRequiredModule: (ut) ->
        ut\assertNotNil dependencies[1]
        ut\assertFunction dependencies[1].trim
    }

    Trim: {
      _description: "Trim Spaces: trims dialogue text and leaves everything else alone."

      trimsLeadingAndTrailingSpaces: (ut) ->
        lines = {{class: "dialogue", text: "  hello  "}}
        macros["Trim Spaces"].process makeSubs(lines), {1}
        ut\assertEquals lines[1].text, "hello"

      leavesCleanLinesUntouched: (ut) ->
        lines = {{class: "dialogue", text: "clean"}}
        macros["Trim Spaces"].process makeSubs(lines), {1}
        ut\assertEquals lines[1].text, "clean"

      skipsNonDialogueLines: (ut) ->
        lines = {{class: "comment", text: "  commented  "}}
        macros["Trim Spaces"].process makeSubs(lines), {1}
        ut\assertEquals lines[1].text, "  commented  "

      onlyTouchesSelectedLines: (ut) ->
        lines = {
          {class: "dialogue", text: "  first  "}
          {class: "dialogue", text: "  second  "}
        }
        macros["Trim Spaces"].process makeSubs(lines), {2}
        ut\assertEquals lines[1].text, "  first  "
        ut\assertEquals lines[2].text, "second"

      _order: {"trimsLeadingAndTrailingSpaces", "leavesCleanLinesUntouched",
        "skipsNonDialogueLines", "onlyTouchesSelectedLines"}
    }
  }
