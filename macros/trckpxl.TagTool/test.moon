-- DepUnit suite for the trckpxl.TagTool macro.
-- Run it from the repository root with `depctrl test` (CI does this for every push),
-- or from Aegisub's Automation menu after installing this file to
-- ?user/automation/tests/DepUnit/macros/trckpxl/TagTool.moon.
--
-- The import function receives the record's currently registered macros keyed by
-- name, its loaded requiredModules in order, any testExports, and a controls
-- object. Read `macros` inside the test bodies: the suite is imported while the
-- script is still registering, so the map fills in afterwards.
UnitTestSuite = require "l0.DependencyControl.UnitTestSuite"

return UnitTestSuite "trckpxl.TagTool", (macros, dependencies, internal) ->
  -- A stand-in subtitle file: reads and writes through to a plain array of line
  -- tables, which is all the macro's process function touches.
  makeSubs = (lines) ->
    setmetatable {}, {
      __index: (t, i) -> lines[i]
      __newindex: (t, i, v) -> lines[i] = v
    }

  {
    Registration: {
      _description: "TagTool registers its configured action macros and dialogs."

      registersDefaultActionMacros: (ut) ->
        names = {
          "TagTool/Add italics"
          "TagTool/Remove \\an7"
          "TagTool/Toggle italics"
          "TagTool/Remove all tags"
          "TagTool/Remove comments"
        }
        for name in *names
          ut\assertNotNil macros[name]
          ut\assertFunction macros[name].process

      registersBuiltInDialogs: (ut) ->
        ut\assertNotNil macros["TagTool/Configure actions"]
        ut\assertFunction macros["TagTool/Configure actions"].process
        ut\assertNotNil macros["TagTool/Apply tag"]
        ut\assertFunction macros["TagTool/Apply tag"].process

      loadsRequiredModule: (ut) ->
        ut\assertNotNil dependencies[1]
        ut\assertFunction dependencies[1].add
        ut\assertFunction dependencies[1].remove
        ut\assertFunction dependencies[1].toggle
        ut\assertFunction dependencies[1].parseAction

      _order: {"registersDefaultActionMacros", "registersBuiltInDialogs",
        "loadsRequiredModule"}
    }

    Actions: {
      _description: "Configured action macros edit selected dialogue lines only."

      addItalics: (ut) ->
        lines = {
          {class: "dialogue", text: "hello"}
          {class: "dialogue", text: "{\\i0}world"}
          {class: "comment", text: "{\\i0}note"}
          {class: "dialogue", text: "untouched"}
        }
        macros["TagTool/Add italics"].process makeSubs(lines), {1, 2, 3}
        ut\assertEquals lines[1].text, "{\\i1}hello"
        ut\assertEquals lines[2].text, "{\\i1}world"
        ut\assertEquals lines[3].text, "{\\i0}note"
        ut\assertEquals lines[4].text, "untouched"

      addItalicsDoesNotDuplicate: (ut) ->
        lines = {{class: "dialogue", text: "{\\i1}hello"}}
        macros["TagTool/Add italics"].process makeSubs(lines), {1}
        ut\assertEquals lines[1].text, "{\\i1}hello"

      removeAn7LeavesOtherTagsAndValues: (ut) ->
        lines = {
          {class: "dialogue", text: "{\\an7\\b1}hello"}
          {class: "dialogue", text: "{\\an5}keep"}
          {class: "comment", text: "{\\an7}note"}
        }
        macros["TagTool/Remove \\an7"].process makeSubs(lines), {1, 2, 3}
        ut\assertEquals lines[1].text, "{\\b1}hello"
        ut\assertEquals lines[2].text, "{\\an5}keep"
        ut\assertEquals lines[3].text, "{\\an7}note"

      removeAn7DropsEmptiedBlock: (ut) ->
        lines = {{class: "dialogue", text: "{\\an7}hello"}}
        macros["TagTool/Remove \\an7"].process makeSubs(lines), {1}
        ut\assertEquals lines[1].text, "hello"

      toggleItalics: (ut) ->
        lines = {
          {class: "dialogue", text: "hello"}
          {class: "dialogue", text: "{\\i1}bye"}
        }
        macros["TagTool/Toggle italics"].process makeSubs(lines), {1, 2}
        ut\assertEquals lines[1].text, "{\\i1}hello"
        ut\assertEquals lines[2].text, "bye"

      removeAllTagsKeepsComments: (ut) ->
        lines = {
          {class: "dialogue", text: "{\\i1\\b1}hello{note}"}
          {class: "dialogue", text: "{}plain"}
          {class: "comment", text: "{\\i1}note"}
        }
        macros["TagTool/Remove all tags"].process makeSubs(lines), {1, 2, 3}
        ut\assertEquals lines[1].text, "hello{note}"
        ut\assertEquals lines[2].text, "{}plain"
        ut\assertEquals lines[3].text, "{\\i1}note"

      removeCommentsKeepsTags: (ut) ->
        lines = {
          {class: "dialogue", text: "{\\i1}hello{note}"}
          {class: "dialogue", text: "{}plain"}
          {class: "comment", text: "{\\i1}note"}
        }
        macros["TagTool/Remove comments"].process makeSubs(lines), {1, 2, 3}
        ut\assertEquals lines[1].text, "{\\i1}hello"
        ut\assertEquals lines[2].text, "plain"
        ut\assertEquals lines[3].text, "{\\i1}note"

      onlyProcessesSelected: (ut) ->
        lines = {
          {class: "dialogue", text: "first"}
          {class: "dialogue", text: "second"}
        }
        macros["TagTool/Add italics"].process makeSubs(lines), {2}
        ut\assertEquals lines[1].text, "first"
        ut\assertEquals lines[2].text, "{\\i1}second"

      returnsSelection: (ut) ->
        lines = {
          {class: "dialogue", text: "first"}
          {class: "dialogue", text: "second"}
        }
        result = macros["TagTool/Add italics"].process makeSubs(lines), {1, 2}
        ut\assertEquals result[1], 1
        ut\assertEquals result[2], 2

      _order: {"addItalics", "addItalicsDoesNotDuplicate",
        "removeAn7LeavesOtherTagsAndValues", "removeAn7DropsEmptiedBlock",
        "toggleItalics", "removeAllTagsKeepsComments", "removeCommentsKeepsTags",
        "onlyProcessesSelected", "returnsSelection"}
    }

    ApplyOptions: {
      _description: "applyTag: exact/family removal and same-name replacement options."

      removeExactLeavesOtherValue: (ut) ->
        lines = {{class: "dialogue", text: "{\\an7\\an5}hello"}}
        internal.applyTag makeSubs(lines), {1}, "remove", "{\\an7}", false, true
        ut\assertEquals lines[1].text, "{\\an5}hello"

      removeMatchNameOnlyRemovesFamily: (ut) ->
        lines = {{class: "dialogue", text: "{\\an7\\an5}hello"}}
        internal.applyTag makeSubs(lines), {1}, "remove", "{\\an7}", true, true
        ut\assertEquals lines[1].text, "hello"

      removeMatchNameOnlyHandlesParenArgs: (ut) ->
        lines = {{class: "dialogue", text: "{\\pos(120,300)\\b1}hello"}}
        internal.applyTag makeSubs(lines), {1}, "remove", "{\\pos(120,300)}", true, true
        ut\assertEquals lines[1].text, "{\\b1}hello"

      toggleMatchNameOnlyRemovesFamilyWhenPresent: (ut) ->
        lines = {{class: "dialogue", text: "{\\an5}hello"}}
        internal.applyTag makeSubs(lines), {1}, "toggle", "{\\an7}", true, true
        ut\assertEquals lines[1].text, "hello"

      toggleMatchNameOnlyAddsWhenAbsent: (ut) ->
        lines = {{class: "dialogue", text: "hello"}}
        internal.applyTag makeSubs(lines), {1}, "toggle", "{\\an7}", true, true
        ut\assertEquals lines[1].text, "{\\an7}hello"

      addWithReplaceSameNameOffAppends: (ut) ->
        lines = {{class: "dialogue", text: "{\\i0}hello"}}
        internal.applyTag makeSubs(lines), {1}, "add", "{\\i1}", false, false
        ut\assertEquals lines[1].text, "{\\i0\\i1}hello"

      addWithReplaceSameNameOnReplaces: (ut) ->
        lines = {{class: "dialogue", text: "{\\i0}hello"}}
        internal.applyTag makeSubs(lines), {1}, "add", "{\\i1}", false, true
        ut\assertEquals lines[1].text, "{\\i1}hello"

      removeAllTagsWildcard: (ut) ->
        lines = {{class: "dialogue", text: "{\\i1\\b1}hello{note}"}}
        internal.applyTag makeSubs(lines), {1}, "remove", "*", false, true
        ut\assertEquals lines[1].text, "hello{note}"

      removeCommentsWildcard: (ut) ->
        lines = {{class: "dialogue", text: "{\\i1}hello{note}"}}
        internal.applyTag makeSubs(lines), {1}, "remove", "#", false, true
        ut\assertEquals lines[1].text, "{\\i1}hello"

      removeAllTagsWildcardIgnoresMatchNameOnly: (ut) ->
        lines = {{class: "dialogue", text: "{\\i1}hello"}}
        internal.applyTag makeSubs(lines), {1}, "remove", "*", true, true
        ut\assertEquals lines[1].text, "hello"

      skipsCommentsAndUnselected: (ut) ->
        lines = {
          {class: "dialogue", text: "one"}
          {class: "dialogue", text: "two"}
          {class: "comment", text: "three"}
        }
        internal.applyTag makeSubs(lines), {2, 3}, "add", "{\\i1}", false, true
        ut\assertEquals lines[1].text, "one"
        ut\assertEquals lines[2].text, "{\\i1}two"
        ut\assertEquals lines[3].text, "three"

      _order: {"removeExactLeavesOtherValue",
        "removeMatchNameOnlyRemovesFamily",
        "removeMatchNameOnlyHandlesParenArgs",
        "toggleMatchNameOnlyRemovesFamilyWhenPresent",
        "toggleMatchNameOnlyAddsWhenAbsent", "addWithReplaceSameNameOffAppends",
        "addWithReplaceSameNameOnReplaces", "removeAllTagsWildcard",
        "removeCommentsWildcard", "removeAllTagsWildcardIgnoresMatchNameOnly",
        "skipsCommentsAndUnselected"}
    }

    FamilyTag: {
      _description: "familyTag: strips tag values to build family targets."

      stripsSimpleValue: (ut) ->
        ut\assertEquals internal.familyTag("{\\an7}"), "{\\an}"

      stripsParenArgs: (ut) ->
        ut\assertEquals internal.familyTag("{\\pos(120,300)}"), "{\\pos}"

      stripsTransformationArgs: (ut) ->
        ut\assertEquals internal.familyTag("{\\t(\\fs50)}"), "{\\t}"

      stripsColorValue: (ut) ->
        ut\assertEquals internal.familyTag("{\\1c&HFF0000&}"), "{\\1c}"

      stripsFontNameWithSpaces: (ut) ->
        ut\assertEquals internal.familyTag("{\\fnArial Unicode MS}"), "{\\fn}"

      handlesMultipleTags: (ut) ->
        ut\assertEquals internal.familyTag("{\\an7\\b1}"), "{\\an\\b}"

      returnsInvalidUnchanged: (ut) ->
        ut\assertEquals internal.familyTag("not a block"), "not a block"

      _order: {"stripsSimpleValue", "stripsParenArgs",
        "stripsTransformationArgs", "stripsColorValue",
        "stripsFontNameWithSpaces", "handlesMultipleTags",
        "returnsInvalidUnchanged"}
    }

    Config: {
      _description: "parseConfig: validates configuration text for TagTool actions."

      acceptsCommentsBlanksAndActions: (ut) ->
        text = "# comment\n\nadd|{\\i1}|Add italics\nremove|{\\an7}|Remove \\an7\n"
        actions, err = internal.parseConfig text
        ut\assertNil err
        ut\assertEquals #actions, 2
        ut\assertEquals actions[1].mode, "add"
        ut\assertEquals actions[1].tag, "{\\i1}"
        ut\assertEquals actions[1].name, "Add italics"
        ut\assertEquals actions[2].mode, "remove"

      derivesDefaultName: (ut) ->
        actions, err = internal.parseConfig "toggle|{\\i1}\n"
        ut\assertNil err
        ut\assertEquals actions[1].name, "toggle {\\i1}"

      handlesCRLF: (ut) ->
        actions, err = internal.parseConfig "add|{\\i1}|Add italics\r\nremove|{\\an7}|Remove\r\n"
        ut\assertNil err
        ut\assertEquals #actions, 2
        ut\assertEquals actions[1].name, "Add italics"

      rejectsMalformedTag: (ut) ->
        actions, err = internal.parseConfig "add|i1|Bad\n"
        ut\assertNil actions
        ut\assertNotNil err

      rejectsUnknownMode: (ut) ->
        actions, err = internal.parseConfig "frobnicate|{\\i1}|Bad\n"
        ut\assertNil actions
        ut\assertNotNil err

      rejectsDuplicateNames: (ut) ->
        text = "add|{\\i1}|Same\nremove|{\\an7}|Same\n"
        actions, err = internal.parseConfig text
        ut\assertNil actions
        ut\assertNotNil err

      rejectsReservedNames: (ut) ->
        actions, err = internal.parseConfig "add|{\\i1}|Configure actions\n"
        ut\assertNil actions
        ut\assertNotNil err

      rejectsEmptyConfig: (ut) ->
        actions, err = internal.parseConfig "# only a comment\n\n"
        ut\assertNil actions
        ut\assertNotNil err

      acceptsWildcardActions: (ut) ->
        actions, err = internal.parseConfig "remove|*|Remove all tags\nremove|#|Remove comments\n"
        ut\assertNil err
        ut\assertEquals #actions, 2
        ut\assertEquals actions[1].mode, "remove"
        ut\assertEquals actions[1].tag, "*"
        ut\assertEquals actions[2].tag, "#"

      rejectsWildcardsOutsideRemove: (ut) ->
        actions, err = internal.parseConfig "add|*|Bad\n"
        ut\assertNil actions
        ut\assertNotNil err

      defaultConfigIsValid: (ut) ->
        actions, err = internal.parseConfig internal.defaultConfigText
        ut\assertNil err
        ut\assertEquals #actions, 5
        ut\assertEquals actions[1].name, "Add italics"
        ut\assertEquals actions[2].name, "Remove \\an7"
        ut\assertEquals actions[3].name, "Toggle italics"
        ut\assertEquals actions[4].name, "Remove all tags"
        ut\assertEquals actions[5].name, "Remove comments"

      _order: {"acceptsCommentsBlanksAndActions", "derivesDefaultName",
        "handlesCRLF", "rejectsMalformedTag", "rejectsUnknownMode",
        "rejectsDuplicateNames", "rejectsReservedNames", "rejectsEmptyConfig",
        "acceptsWildcardActions", "rejectsWildcardsOutsideRemove",
        "defaultConfigIsValid"}
    }
  }
