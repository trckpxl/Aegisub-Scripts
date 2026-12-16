---Small string helpers shared by trckpxl's automation scripts.
---Part of trckpxl's Aegisub Scripts: https://github.com/trckpxl/Aegisub-Scripts
DependencyControl = require "l0.DependencyControl"

depRec = DependencyControl {
  name: "Util"
  version: "1.0.0" -- @{trckpxl.util:version}
  description: "Small string helpers shared by trckpxl's automation scripts."
  author: "trckpxl"
  moduleName: "trckpxl.util"
  url: "https://github.com/trckpxl/Aegisub-Scripts"
  feed: "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json"
}

util = {}

---Removes leading and trailing whitespace from a string.
---@param str string The string to trim.
---@return string trimmed The string without leading or trailing whitespace.
util.trim = (str) ->
  str\match "^%s*(.-)%s*$"

---Removes ASS override blocks (`{\...}`) from a string, leaving the plain text.
---@param str string The string to strip override blocks from.
---@return string stripped The string without override blocks.
util.stripOverrides = (str) ->
  stripped = str\gsub "{\\[^}]*}", ""
  stripped

-- Expose the version record on the module table so dependents that declare a
-- version floor for this module can check it; without it DependencyControl
-- reports the module as "missing a version record".
util.version = depRec

return depRec\register util
