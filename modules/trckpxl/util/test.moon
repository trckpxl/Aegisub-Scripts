-- DepUnit suite for the trckpxl.util module.
-- Run it from the repository root with `depctrl test` (CI does this for every push),
-- or from Aegisub's Automation menu after installing this file to
-- ?user/automation/tests/DepUnit/modules/trckpxl/util.moon.
--
-- The import function receives the module under test first, then its loaded
-- requiredModules, the module table again as extras, and a controls object.
UnitTestSuite = require "l0.DependencyControl.UnitTestSuite"

return UnitTestSuite "trckpxl.util", (util) ->
  {
    Trim: {
      _description: "util.trim: strips leading and trailing whitespace."

      stripsBothEnds: (ut) ->
        ut\assertEquals util.trim("  hello  "), "hello"

      stripsTabsAndNewlines: (ut) ->
        ut\assertEquals util.trim("\t\n hello \n\t"), "hello"

      leavesInnerSpaces: (ut) ->
        ut\assertEquals util.trim(" hello world "), "hello world"

      noOpWhenAlreadyTrimmed: (ut) ->
        ut\assertEquals util.trim("hello"), "hello"

      emptyStringStaysEmpty: (ut) ->
        ut\assertEquals util.trim(""), ""

      whitespaceOnlyBecomesEmpty: (ut) ->
        ut\assertEquals util.trim("   \t "), ""

      _order: {"stripsBothEnds", "stripsTabsAndNewlines", "leavesInnerSpaces",
        "noOpWhenAlreadyTrimmed", "emptyStringStaysEmpty", "whitespaceOnlyBecomesEmpty"}
    }

    StripOverrides: {
      _description: "util.stripOverrides: removes ASS override blocks."

      removesOverrideBlock: (ut) ->
        ut\assertEquals util.stripOverrides("{\\an8}hello"), "hello"

      removesMultipleBlocks: (ut) ->
        ut\assertEquals util.stripOverrides("{\\b1}hi{\\b0} there"), "hi there"

      plainTextUntouched: (ut) ->
        ut\assertEquals util.stripOverrides("hello"), "hello"

      keepsBracesWithoutBackslash: (ut) ->
        ut\assertEquals util.stripOverrides("{not an override}"), "{not an override}"

      _order: {"removesOverrideBlock", "removesMultipleBlocks", "plainTextUntouched",
        "keepsBracesWithoutBackslash"}
    }

    Version: {
      _description: "The module exposes its DependencyControl record for version checks."

      exposesRecord: (ut) ->
        ut\assertNotNil util.version
        ut\assertEquals util.version.moduleName, "trckpxl.util"

      supportsVersionChecks: (ut) ->
        ut\assertFunction util.version.checkVersion
        ut\assertTrue util.version\checkVersion "1.0.0"

      _order: {"exposesRecord", "supportsVersionChecks"}
    }
  }
