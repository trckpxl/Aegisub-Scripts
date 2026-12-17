-- DepUnit suite for the trckpxl.tags module.
-- Run it from the repository root with `depctrl test` (CI does this for every push),
-- or from Aegisub's Automation menu after installing this file to
-- ?user/automation/tests/DepUnit/modules/trckpxl/tags.moon.
--
-- The import function receives the module under test first, then its loaded
-- requiredModules, the module table again as extras, and a controls object.
UnitTestSuite = require "l0.DependencyControl.UnitTestSuite"

return UnitTestSuite "trckpxl.tags", (tags) ->
  {
    Add: {
      _description: "tags.add: inserts tags into the first override block."

      addsBlockToPlainLine: (ut) ->
        out, changed = tags.add "hello", "{\\i1}"
        ut\assertEquals out, "{\\i1}hello"
        ut\assertTrue changed

      insertsIntoFirstExistingBlock: (ut) ->
        out, changed = tags.add "{\\b1}hello", "{\\i1}"
        ut\assertEquals out, "{\\b1\\i1}hello"
        ut\assertTrue changed

      insertsIntoFirstOfSeveralBlocks: (ut) ->
        out = tags.add "plain{\\b1}mid{\\u1}end", "{\\i1}"
        ut\assertEquals out, "plain{\\b1\\i1}mid{\\u1}end"

      ignoresCommentBlocks: (ut) ->
        out = tags.add "{comment}hello", "{\\i1}"
        ut\assertEquals out, "{\\i1}{comment}hello"

      replacesExistingSameNameTag: (ut) ->
        out, changed = tags.add "{\\i0}hello", "{\\i1}"
        ut\assertEquals out, "{\\i1}hello"
        ut\assertTrue changed

      replacesEverySameNameTag: (ut) ->
        out = tags.add "{\\i0\\i1}hello", "{\\i1}"
        ut\assertEquals out, "{\\i1}hello"

      leavesExistingExactTagUntouched: (ut) ->
        out, changed = tags.add "{\\b1\\i1}hello", "{\\i1}"
        ut\assertEquals out, "{\\b1\\i1}hello"
        ut\assertFalse changed

      keepsOrderWhenTagAlreadyCorrect: (ut) ->
        out, changed = tags.add "{\\i1\\b1}hello", "{\\i1}"
        ut\assertEquals out, "{\\i1\\b1}hello"
        ut\assertFalse changed

      appendsWithoutReplacingWhenOptionOff: (ut) ->
        out, changed = tags.add "{\\i0}hello", "{\\i1}", {replaceSameName: false}
        ut\assertEquals out, "{\\i0\\i1}hello"
        ut\assertTrue changed

      doesNotDuplicateWhenOptionOff: (ut) ->
        out, changed = tags.add "{\\i1}hello", "{\\i1}", {replaceSameName: false}
        ut\assertEquals out, "{\\i1}hello"
        ut\assertFalse changed

      addsTagWithArguments: (ut) ->
        out = tags.add "hello", "{\\pos(120,300)}"
        ut\assertEquals out, "{\\pos(120,300)}hello"

      addsSeveralTagsInOneBlock: (ut) ->
        out = tags.add "hello", "{\\i1\\b1}"
        ut\assertEquals out, "{\\i1\\b1}hello"

      rejectsMalformedBlock: (ut) ->
        out, err = tags.add "hello", "i1"
        ut\assertNil out
        ut\assertNotNil err

      _order: {"addsBlockToPlainLine", "insertsIntoFirstExistingBlock",
        "insertsIntoFirstOfSeveralBlocks", "ignoresCommentBlocks",
        "replacesExistingSameNameTag", "replacesEverySameNameTag",
        "leavesExistingExactTagUntouched", "keepsOrderWhenTagAlreadyCorrect",
        "appendsWithoutReplacingWhenOptionOff", "doesNotDuplicateWhenOptionOff",
        "addsTagWithArguments", "addsSeveralTagsInOneBlock", "rejectsMalformedBlock"}
    }

    Remove: {
      _description: "tags.remove: removes exact tags or whole tag families."

      removesExactTagAndEmptiesBlock: (ut) ->
        out, changed = tags.remove "{\\an7}hello", "{\\an7}"
        ut\assertEquals out, "hello"
        ut\assertTrue changed

      removesOnlyExactValue: (ut) ->
        out = tags.remove "{\\an7\\an5}hello", "{\\an7}"
        ut\assertEquals out, "{\\an5}hello"

      leavesOtherValuesOfTag: (ut) ->
        out, changed = tags.remove "{\\an5}hello", "{\\an7}"
        ut\assertEquals out, "{\\an5}hello"
        ut\assertFalse changed

      keepsRestOfBlock: (ut) ->
        out = tags.remove "{\\an7\\b1}hello", "{\\an7}"
        ut\assertEquals out, "{\\b1}hello"

      removesFamilyWithEmptyValue: (ut) ->
        out = tags.remove "{\\an7}hello", "{\\an}"
        ut\assertEquals out, "hello"

      removesFamilyAnyValue: (ut) ->
        out = tags.remove "{\\an1\\an9}hello", "{\\an}"
        ut\assertEquals out, "hello"

      removesTagWithParenArgsByFamily: (ut) ->
        out = tags.remove "{\\pos(120,300)}hello", "{\\pos}"
        ut\assertEquals out, "hello"

      removesExactTagWithParenArgs: (ut) ->
        out = tags.remove "{\\pos(120,300)\\b1}hello", "{\\pos(120,300)}"
        ut\assertEquals out, "{\\b1}hello"

      removesFromEveryBlock: (ut) ->
        out = tags.remove "{\\an7}a{\\an7\\b1}b", "{\\an7}"
        ut\assertEquals out, "a{\\b1}b"

      removesColorTagByFamily: (ut) ->
        out = tags.remove "{\\1c&HFF0000&}hello", "{\\1c}"
        ut\assertEquals out, "hello"

      removesFontTagWithSpaces: (ut) ->
        out = tags.remove "{\\fnArial Unicode MS\\fs30}hello", "{\\fn}"
        ut\assertEquals out, "{\\fs30}hello"

      removesTransformationTag: (ut) ->
        out = tags.remove "{\\t(\\fs50)\\b1}hello", "{\\t}"
        ut\assertEquals out, "{\\b1}hello"

      removesSeveralTargetsAtOnce: (ut) ->
        out = tags.remove "{\\i1\\b1}hello", "{\\i1\\b1}"
        ut\assertEquals out, "hello"

      keepsPreexistingEmptyBlocks: (ut) ->
        out, changed = tags.remove "{}hello{\\an7}world", "{\\an7}"
        ut\assertEquals out, "{}helloworld"
        ut\assertTrue changed

      reportsNoChangeWhenNothingMatches: (ut) ->
        out, changed = tags.remove "hello", "{\\an7}"
        ut\assertEquals out, "hello"
        ut\assertFalse changed

      rejectsMalformedTarget: (ut) ->
        out, err = tags.remove "hello", "an7"
        ut\assertNil out
        ut\assertNotNil err

      _order: {"removesExactTagAndEmptiesBlock", "removesOnlyExactValue",
        "leavesOtherValuesOfTag", "keepsRestOfBlock", "removesFamilyWithEmptyValue",
        "removesFamilyAnyValue", "removesTagWithParenArgsByFamily",
        "removesExactTagWithParenArgs", "removesFromEveryBlock",
        "removesColorTagByFamily", "removesFontTagWithSpaces",
        "removesTransformationTag", "removesSeveralTargetsAtOnce",
        "keepsPreexistingEmptyBlocks", "reportsNoChangeWhenNothingMatches",
        "rejectsMalformedTarget"}
    }

    Toggle: {
      _description: "tags.toggle: removes the exact tag when present, else adds it."

      addsWhenAbsent: (ut) ->
        out, changed = tags.toggle "hello", "{\\i1}"
        ut\assertEquals out, "{\\i1}hello"
        ut\assertTrue changed

      removesWhenExactPresent: (ut) ->
        out, changed = tags.toggle "{\\i1}hello", "{\\i1}"
        ut\assertEquals out, "hello"
        ut\assertTrue changed

      replacesDifferentValue: (ut) ->
        out, changed = tags.toggle "{\\i0}hello", "{\\i1}"
        ut\assertEquals out, "{\\i1}hello"
        ut\assertTrue changed

      removesOnlyExactWhenMixed: (ut) ->
        out, changed = tags.toggle "{\\i1\\b1}hello", "{\\i1}"
        ut\assertEquals out, "{\\b1}hello"
        ut\assertTrue changed

      rejectsMalformedBlock: (ut) ->
        out, err = tags.toggle "hello", "i1"
        ut\assertNil out
        ut\assertNotNil err

      _order: {"addsWhenAbsent", "removesWhenExactPresent", "replacesDifferentValue",
        "removesOnlyExactWhenMixed", "rejectsMalformedBlock"}
    }

    Has: {
      _description: "tags.has: checks for a matching tag in any override block."

      hasExact: (ut) ->
        ut\assertTrue tags.has "{\\an7}hello", "{\\an7}"

      hasExactFalseForOtherValue: (ut) ->
        ut\assertFalse tags.has "{\\an5}hello", "{\\an7}"

      hasFamilyAnyValue: (ut) ->
        ut\assertTrue tags.has "{\\an5}hello", "{\\an}"

      hasFalseWhenAbsent: (ut) ->
        ut\assertFalse tags.has "hello", "{\\an7}"

      scansEveryBlock: (ut) ->
        ut\assertTrue tags.has "a{\\b1}b{\\i1}c", "{\\i1}"

      rejectsMalformedTarget: (ut) ->
        ut\assertFalse tags.has "hello", "nope"

      _order: {"hasExact", "hasExactFalseForOtherValue", "hasFamilyAnyValue",
        "hasFalseWhenAbsent", "scansEveryBlock", "rejectsMalformedTarget"}
    }

    Wildcards: {
      _description: "tags.remove / has: * clears tags, # clears comments."

      starRemovesAllTags: (ut) ->
        out, changed = tags.remove "{\\i1\\b1}hello{\\an7}world", "*"
        ut\assertEquals out, "helloworld"
        ut\assertTrue changed

      starKeepsCommentBlocks: (ut) ->
        out = tags.remove "{\\i1}hello{note}world", "*"
        ut\assertEquals out, "hello{note}world"

      starKeepsPreexistingEmptyBlocks: (ut) ->
        out = tags.remove "{}hello{\\an7}world", "*"
        ut\assertEquals out, "{}helloworld"

      starKeepsLineBreaks: (ut) ->
        out = tags.remove "{\\i1}a\\Nb", "*"
        ut\assertEquals out, "a\\Nb"

      starReportsNoChangeWithoutTags: (ut) ->
        out, changed = tags.remove "hello{note}", "*"
        ut\assertEquals out, "hello{note}"
        ut\assertFalse changed

      hashRemovesComments: (ut) ->
        out, changed = tags.remove "{\\i1}hello{note}world", "#"
        ut\assertEquals out, "{\\i1}helloworld"
        ut\assertTrue changed

      hashKeepsTags: (ut) ->
        out = tags.remove "{\\i1\\b1}hello", "#"
        ut\assertEquals out, "{\\i1\\b1}hello"

      hashRemovesEmptyBlocks: (ut) ->
        out, changed = tags.remove "{}hello{}world", "#"
        ut\assertEquals out, "helloworld"
        ut\assertTrue changed

      hashRemovesEveryCommentBlock: (ut) ->
        out = tags.remove "{first}a{second}b", "#"
        ut\assertEquals out, "ab"

      hashReportsNoChangeWithoutComments: (ut) ->
        out, changed = tags.remove "{\\i1}hello", "#"
        ut\assertEquals out, "{\\i1}hello"
        ut\assertFalse changed

      starThenHashLeavesPlainText: (ut) ->
        out = tags.remove "{note}{\\i1}hello{}", "*"
        out = tags.remove out, "#"
        ut\assertEquals out, "hello"

      hasStarDetectsTags: (ut) ->
        ut\assertTrue tags.has "{\\i1}hello", "*"

      hasStarIgnoresComments: (ut) ->
        ut\assertFalse tags.has "hello{note}", "*"

      hasHashDetectsComments: (ut) ->
        ut\assertTrue tags.has "hello{note}", "#"

      hasHashDetectsEmptyBlocks: (ut) ->
        ut\assertTrue tags.has "{}hello", "#"

      hasHashIgnoresTags: (ut) ->
        ut\assertFalse tags.has "{\\i1}hello", "#"

      addRejectsWildcards: (ut) ->
        for target in *{"*", "#"}
          out, err = tags.add "hello", target
          ut\assertNil out
          ut\assertNotNil err

      toggleRejectsWildcards: (ut) ->
        for target in *{"*", "#"}
          out, err = tags.toggle "hello", target
          ut\assertNil out
          ut\assertNotNil err

      _order: {"starRemovesAllTags", "starKeepsCommentBlocks",
        "starKeepsPreexistingEmptyBlocks", "starKeepsLineBreaks",
        "starReportsNoChangeWithoutTags", "hashRemovesComments", "hashKeepsTags",
        "hashRemovesEmptyBlocks", "hashRemovesEveryCommentBlock",
        "hashReportsNoChangeWithoutComments", "starThenHashLeavesPlainText",
        "hasStarDetectsTags", "hasStarIgnoresComments", "hasHashDetectsComments",
        "hasHashDetectsEmptyBlocks", "hasHashIgnoresTags", "addRejectsWildcards",
        "toggleRejectsWildcards"}
    }

    ParseAction: {
      _description: "tags.parseAction / formatAction: config line handling."

      parsesFullLine: (ut) ->
        action = tags.parseAction "add|{\\i1}|Add italics"
        ut\assertEquals action.mode, "add"
        ut\assertEquals action.tag, "{\\i1}"
        ut\assertEquals action.name, "Add italics"

      derivesNameWhenMissing: (ut) ->
        action = tags.parseAction "add|{\\i1}"
        ut\assertEquals action.name, "add {\\i1}"

      trimsWhitespace: (ut) ->
        action = tags.parseAction "  remove | {\\an7} | Remove \\an7  "
        ut\assertEquals action.mode, "remove"
        ut\assertEquals action.tag, "{\\an7}"
        ut\assertEquals action.name, "Remove \\an7"

      acceptsFamilyTag: (ut) ->
        action = tags.parseAction "remove|{\\an}|Remove any an"
        ut\assertEquals action.tag, "{\\an}"

      skipsBlankLines: (ut) ->
        out, err = tags.parseAction "   "
        ut\assertNil out
        ut\assertEquals err, "blank"

      skipsComments: (ut) ->
        out, err = tags.parseAction "# a header comment"
        ut\assertNil out
        ut\assertEquals err, "comment"

      rejectsUnknownMode: (ut) ->
        out, err = tags.parseAction "frobnicate|{\\i1}|Nope"
        ut\assertNil out
        ut\assertNotNil err

      rejectsMalformedTag: (ut) ->
        out, err = tags.parseAction "add|i1|Bad"
        ut\assertNil out
        ut\assertNotNil err

      rejectsMissingFields: (ut) ->
        out, err = tags.parseAction "add"
        ut\assertNil out
        ut\assertNotNil err

      rejectsExtraFields: (ut) ->
        out, err = tags.parseAction "add|{\\i1}|Name|extra"
        ut\assertNil out
        ut\assertNotNil err

      acceptsRemoveWildcards: (ut) ->
        star = tags.parseAction "remove|*|Remove all tags"
        ut\assertEquals star.mode, "remove"
        ut\assertEquals star.tag, "*"
        ut\assertEquals star.name, "Remove all tags"
        hash = tags.parseAction "remove|#|Remove comments"
        ut\assertEquals hash.tag, "#"

      rejectsWildcardsOutsideRemove: (ut) ->
        for line in *{"add|*|Bad", "toggle|#|Bad", "add|#|Bad"}
          out, err = tags.parseAction line
          ut\assertNil out
          ut\assertNotNil err

      roundTripsWildcardAction: (ut) ->
        line = tags.formatAction {mode: "remove", tag: "*", name: "Remove all tags"}
        ut\assertEquals line, "remove|*|Remove all tags"

      roundTripsThroughFormat: (ut) ->
        line = tags.formatAction {mode: "toggle", tag: "{\\i1}", name: "Toggle italics"}
        ut\assertEquals line, "toggle|{\\i1}|Toggle italics"

      _order: {"parsesFullLine", "derivesNameWhenMissing", "trimsWhitespace",
        "acceptsFamilyTag", "skipsBlankLines", "skipsComments", "rejectsUnknownMode",
        "rejectsMalformedTag", "rejectsMissingFields", "rejectsExtraFields",
        "acceptsRemoveWildcards", "rejectsWildcardsOutsideRemove",
        "roundTripsWildcardAction", "roundTripsThroughFormat"}
    }

    Version: {
      _description: "The module exposes its DependencyControl record for version checks."

      exposesRecord: (ut) ->
        ut\assertNotNil tags.version
        ut\assertEquals tags.version.moduleName, "trckpxl.tags"

      supportsVersionChecks: (ut) ->
        ut\assertFunction tags.version.checkVersion
        ut\assertTrue tags.version\checkVersion "1.0.0"

      _order: {"exposesRecord", "supportsVersionChecks"}
    }
  }
