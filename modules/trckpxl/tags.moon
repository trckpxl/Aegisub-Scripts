---Tag editing helpers for ASS override blocks: add, remove and toggle tags.
---Part of trckpxl's Aegisub Scripts: https://github.com/trckpxl/Aegisub-Scripts
DependencyControl = require "l0.DependencyControl"

depRec = DependencyControl {
  name: "Tags"
  version: "1.1.0" -- @{trckpxl.tags:version}
  description: "Add, remove and toggle ASS override tags inside override blocks."
  author: "trckpxl"
  moduleName: "trckpxl.tags"
  url: "https://github.com/trckpxl/Aegisub-Scripts"
  feed: "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json"
}

tags = {}

-- The three action modes understood by parseAction and the TagTool macro.
MODES = {
  add: true
  remove: true
  toggle: true
}

-- Known ASS override tag names. Longest match wins, so \fscx is matched before
-- \fs and \fnArial is read as tag \fn with value "Arial", while \an7 is read as
-- tag \an with value "7" (making the family tag {\an} work as expected).
TAG_NAMES = {
  "alpha", "xbord", "ybord", "xshad", "yshad", "iclip", "fade", "faze",
  "bord", "shad", "clip", "move", "blur", "fscx", "fscy",
  "1c", "2c", "3c", "4c", "1a", "2a", "3a", "4a",
  "an", "be", "fn", "fs", "fe", "fr", "fad", "fax", "fay", "fsp",
  "fry", "frx", "frz", "pbo", "pos", "org", "ko", "kf",
  "a", "b", "c", "i", "k", "K", "p", "q", "r", "s", "t", "u"
}
table.sort TAG_NAMES, (a, b) -> #a > #b

-- Splits an override block's content into ordered tokens. A token is either a
-- tag ("\name" plus a balanced "(args)" list or the plain value up to the next
-- backslash) or literal text between tags.
scanTokens = (content) ->
  tokens = {}
  len = #content
  i = 1
  while i <= len
    slash = content\find "\\", i, true
    unless slash
      tokens[#tokens + 1] = {kind: "text", raw: content\sub(i)}
      break
    if slash > i
      tokens[#tokens + 1] = {kind: "text", raw: content\sub(i, slash - 1)}
    j = slash + 1
    name = nil
    for candidate in *TAG_NAMES
      clen = #candidate
      if content\sub(j, j + clen - 1) == candidate
        name = candidate
        break
    unless name
      k = j
      while k <= len and content\sub(k, k)\match "%w"
        k += 1
      name = content\sub(j, k - 1)
    if name == ""
      tokens[#tokens + 1] = {kind: "text", raw: "\\"}
      i = slash + 1
    else
      j += #name
      if content\sub(j, j) == "("
        depth = 0
        k = j
        while k <= len
          ch = content\sub(k, k)
          if ch == "("
            depth += 1
          elseif ch == ")"
            depth -= 1
          k += 1
          break if depth == 0
        tokens[#tokens + 1] = {
          kind: "tag"
          name: name
          args: content\sub(j, k - 1)
          raw: content\sub(slash, k - 1)
        }
        i = k
      else
        k = j
        while k <= len and content\sub(k, k) != "\\"
          k += 1
        rawArgs = content\sub(j, k - 1)
        tokens[#tokens + 1] = {
          kind: "tag"
          name: name
          args: rawArgs\match "^%s*(.-)%s*$"
          raw: content\sub(slash, k - 1)
        }
        i = k
  return tokens

-- Rebuilds the canonical spelling of a parsed tag token ("\name" + args).
tagRaw = (t) ->
  "\\" .. t.name .. t.args

-- Parses a braced tag block such as "{\i1}" or "{\an7\b1}" into its tag tokens.
-- A tag written without a value ("{\an}") is kept with empty args, which marks
-- it as a family in remove/has.
parseBlock = (block) ->
  if type(block) != "string"
    return nil, "tag must look like {\\i1}"
  trimmed = block\match "^%s*(.-)%s*$"
  inner = trimmed\match "^{([^}]*)}$"
  unless inner
    return nil, "tag must look like {\\i1}"
  tokens = scanTokens inner
  specs = {}
  for t in *tokens
    if t.kind == "tag"
      specs[#specs + 1] = t
    elseif t.raw\match "%S"
      return nil, "tag block must contain only override tags"
  if #specs == 0
    return nil, "tag must look like {\\i1}"
  return specs

-- True when the token matches any spec. A spec without a value matches the tag
-- name with any value; a spec with a value matches only that exact value.
matchesSpec = (t, specs) ->
  for s in *specs
    if s.args == ""
      return true if t.name == s.name
    elseif t.name == s.name and t.args == s.args
      return true
  return false

-- Classifies a remove target that is one of the wildcards: "*" matches every
-- override block (all tags), "#" matches every comment block (every braced
-- block that does not start with a tag, including "{}").
wildcardOf = (target) ->
  return nil unless type(target) == "string"
  trimmed = target\match "^%s*(.-)%s*$"
  if trimmed == "*"
    return "tags"
  elseif trimmed == "#"
    return "comments"
  return nil

---Adds one or more tags from a braced block (e.g. "{\i1}") to a line's text.
---The tags are inserted at the end of the first override block, which is created
---at the start of the line when there is none. By default an existing tag with
---the same name is replaced, so adding \i1 to {\i0}x gives {\i1}x.
---@param text string Line text to change.
---@param block string Braced tag block to add, e.g. "{\i1}".
---@param opts? {replaceSameName: boolean} Set replaceSameName to false to keep existing same-name tags.
---@return string? newText The changed text, or nil plus an error message.
---@return boolean|string changed True when the text changed, or the error message.
tags.add = (text, block, opts = {}) ->
  if wildcardOf block
    return nil, "the * and # wildcards can only be used to remove tags"
  payload, err = parseBlock block
  unless payload
    return nil, err
  replaceSameName = opts.replaceSameName != false
  s, e, content = text\find "{(\\[^}]*)}"
  unless s
    payloadText = ""
    for p in *payload
      payloadText = payloadText .. tagRaw p
    return "{" .. payloadText .. "}" .. text, true
  tokens = scanTokens content
  newTokens = {}
  for t in *tokens
    newTokens[#newTokens + 1] = t
  changed = false
  for p in *payload
    sameName = 0
    exact = false
    for t in *newTokens
      if t.kind == "tag" and t.name == p.name
        sameName += 1
        if t.args == p.args
          exact = true
    if replaceSameName and sameName > 0
      unless sameName == 1 and exact
        kept = {}
        for t in *newTokens
          if not (t.kind == "tag" and t.name == p.name)
            kept[#kept + 1] = t
        kept[#kept + 1] = {kind: "tag", name: p.name, args: p.args, raw: tagRaw(p)}
        newTokens = kept
        changed = true
    elseif not exact
      newTokens[#newTokens + 1] = {kind: "tag", name: p.name, args: p.args, raw: tagRaw(p)}
      changed = true
  unless changed
    return text, false
  newContent = ""
  for t in *newTokens
    if t.kind == "tag"
      newContent = newContent .. tagRaw(t)
    else
      newContent = newContent .. t.raw
  newText = text\sub(1, s - 1) .. "{" .. newContent .. "}" .. text\sub(e + 1)
  return newText, newText != text

---Removes a tag from every override block in a line's text.
---A value in the target matches only that exact value ("{\an7}" removes \an7 and
---leaves \an5 alone); a target without a value removes the tag with any value
---("{\an}" removes \an7, \an5, ...). Blocks left empty by the removal are
---removed from the line; blocks that were already empty are left alone.
---The wildcard "*" removes every override block (all tags) and "#" removes
---every comment block (every braced block without a leading tag, including
---"{}"); "*" and "#" are only valid in remove mode.
---@param text string Line text to change.
---@param target string Braced tag block to remove, e.g. "{\an7}" or "{\an}".
---@param opts? table Reserved for future options.
---@return string? newText The changed text, or nil plus an error message.
---@return boolean|string changed True when the text changed, or the error message.
tags.remove = (text, target, opts = {}) ->
  wildcard = wildcardOf target
  if wildcard == "tags"
    newText, count = text\gsub "{(\\[^}]*)}", ""
    return newText, count > 0
  elseif wildcard == "comments"
    removedAny = false
    newText = text\gsub "({[^}]*})", (block) ->
      if block\sub(2, 2) == "\\"
        return block
      removedAny = true
      return ""
    return newText, removedAny
  specs, err = parseBlock target
  unless specs
    return nil, err
  anyChanged = false
  replace = (content) ->
    tokens = scanTokens content
    kept = {}
    removed = false
    for t in *tokens
      if t.kind == "tag" and matchesSpec(t, specs)
        removed = true
      else
        kept[#kept + 1] = t
    unless removed
      return "{" .. content .. "}"
    anyChanged = true
    leftover = ""
    hasTags = false
    for t in *kept
      if t.kind == "tag"
        leftover = leftover .. tagRaw(t)
        hasTags = true
      else
        leftover = leftover .. t.raw
    if not hasTags and leftover\match "^%s*$"
      return ""
    return "{" .. leftover .. "}"
  newText = text\gsub "{(\\[^}]*)}", replace
  return newText, anyChanged

---Returns true when the line contains a matching tag in any override block.
---Same exact/family matching rule as remove; "*" checks for any override block
---and "#" checks for any comment block.
tags.has = (text, target) ->
  wildcard = wildcardOf target
  if wildcard == "tags"
    return text\find("{(\\[^}]*)}") != nil
  elseif wildcard == "comments"
    for block in text\gmatch "{[^}]*}"
      return true if block\sub(2, 2) != "\\"
    return false
  specs = parseBlock target
  unless specs
    return false
  for content in text\gmatch "{(\\[^}]*)}"
    tokens = scanTokens content
    for t in *tokens
      if t.kind == "tag" and matchesSpec(t, specs)
        return true
  return false

---Toggles a tag: removes it when the exact tag is already present, otherwise
---adds it (replacing another value of the same tag name, so toggling {\i1} on
---{\i0}x gives {\i1}x).
---@param text string Line text to change.
---@param block string Braced tag block to toggle, e.g. "{\i1}".
---@param opts? table Options passed through to add/remove.
---@return string? newText The changed text, or nil plus an error message.
---@return boolean|string changed True when the text changed, or the error message.
tags.toggle = (text, block, opts = {}) ->
  if wildcardOf block
    return nil, "the * and # wildcards can only be used to remove tags"
  payload, err = parseBlock block
  unless payload
    return nil, err
  allPresent = true
  for p in *payload
    present = false
    for content in text\gmatch "{(\\[^}]*)}"
      tokens = scanTokens content
      for t in *tokens
        if t.kind == "tag" and t.name == p.name and t.args == p.args
          present = true
    unless present
      allPresent = false
  if allPresent
    return tags.remove(text, block, opts)
  return tags.add(text, block, opts)

---Parses one configuration line ("mode|tag|name", or "mode|tag" to derive a
---name) into an action table. Blank lines and lines starting with "#" return
---nil plus "blank"/"comment" so callers can skip them silently.
---@param line string Configuration line.
---@return table? action {mode: "add"|"remove"|"toggle", tag: string, name: string}
---@return string? err Why the line was rejected or skipped.
tags.parseAction = (line) ->
  if type(line) != "string"
    return nil, "not a string"
  trimmed = line\match "^%s*(.-)%s*$"
  if trimmed == ""
    return nil, "blank"
  if trimmed\sub(1, 1) == "#"
    return nil, "comment"
  parts = {}
  pos = 1
  while true
    bar = trimmed\find "|", pos, true
    if bar
      parts[#parts + 1] = trimmed\sub(pos, bar - 1)
      pos = bar + 1
    else
      parts[#parts + 1] = trimmed\sub(pos)
      break
  if #parts < 2 or #parts > 3
    return nil, "expected mode|tag|name"
  p1 = parts[1]
  p2 = parts[2]
  mode = p1\match "^%s*(.-)%s*$"
  tag = p2\match "^%s*(.-)%s*$"
  name = ""
  if #parts == 3
    p3 = parts[3]
    name = p3\match "^%s*(.-)%s*$"
  if not MODES[mode]
    return nil, "unknown mode '#{mode}' (use add, remove or toggle)"
  if wildcardOf tag
    if mode != "remove"
      return nil, "the * and # wildcards can only be used with remove"
  else
    specs, err = parseBlock tag
    unless specs
      return nil, err
  if name == ""
    name = "#{mode} #{tag}"
  return {mode: mode, tag: tag, name: name}

---Formats an action table back into its configuration line.
tags.formatAction = (action) ->
  "#{action.mode}|#{action.tag}|#{action.name}"

-- Expose the version record on the module table so dependents that declare a
-- version floor for this module can check it; without it DependencyControl
-- reports the module as "missing a version record".
tags.version = depRec

return depRec\register tags
