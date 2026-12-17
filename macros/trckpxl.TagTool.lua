-- trckpxl.TagTool — add, remove and toggle ASS override tags on selected dialogue lines.
-- Every configured action gets its own Aegisub macro, so each one can be bound
-- to its own hotkey. Actions live in ?user/trckpxl.TagTool.conf:
--
--   mode|tag|display name
--
-- One action per line; lines starting with # and blank lines are ignored.
-- If the file is missing the built-in defaults are used. If it is invalid the
-- built-in defaults are used and the error is written to the Aegisub log.
--
-- Part of trckpxl's Aegisub Scripts: https://github.com/trckpxl/Aegisub-Scripts

script_name = "TagTool"
script_description = "Add, remove and toggle ASS override tags on selected dialogue lines"
script_author = "trckpxl"
script_version = "1.1.0" -- @{trckpxl.TagTool:version}
script_namespace = "trckpxl.TagTool"

local haveDepCtrl, DependencyControl, depRec = pcall(require, "l0.DependencyControl")

local tags
if haveDepCtrl then
	depRec = DependencyControl({
		feed = "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json",
		{
			{ "trckpxl.tags", version = "1.1.0" },
		},
	})
	tags = depRec:requireModules()
else
	-- DependencyControl is not installed; fall back to a plain require, which
	-- works as long as the module file is present in ?user/automation/include.
	tags = require("trckpxl.tags")
end

local CONFIG_FILE = "trckpxl.TagTool.conf"
local DEFAULT_CONFIG_LINES = {
	"add|{\\i1}|Add italics",
	"remove|{\\an7}|Remove \\an7",
	"toggle|{\\i1}|Toggle italics",
	"remove|*|Remove all tags",
	"remove|#|Remove comments",
}
local DEFAULT_CONFIG_TEXT = table.concat(DEFAULT_CONFIG_LINES, "\n") .. "\n"
local RESERVED_NAMES = {
	["configure actions"] = true,
	["apply tag"] = true,
}

local function trim(str)
	return (str:match("^%s*(.-)%s*$"))
end

local function configPath()
	return aegisub.decode_path("?user") .. "/" .. CONFIG_FILE
end

-- Parses the whole configuration text. Returns the action list, or nil plus an
-- error message when a line is malformed, a display name is duplicated or
-- reserved, or no actions are defined.
local function parseConfig(text)
	if type(text) ~= "string" then
		return nil, "configuration is not text"
	end
	local actions = {}
	local seen = {}
	local lineNo = 0
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		lineNo = lineNo + 1
		local action, err = tags.parseAction(line)
		if action then
			local key = action.name:lower()
			if RESERVED_NAMES[key] then
				return nil, string.format("line %d: '%s' is reserved for a built-in action", lineNo, action.name)
			end
			if seen[key] then
				return nil, string.format("line %d: duplicate action name '%s'", lineNo, action.name)
			end
			seen[key] = true
			actions[#actions + 1] = action
		elseif err ~= "blank" and err ~= "comment" then
			return nil, string.format("line %d: %s", lineNo, tostring(err))
		end
	end
	if #actions == 0 then
		return nil, "configuration has no actions"
	end
	return actions
end

local defaultActions = assert(parseConfig(DEFAULT_CONFIG_TEXT))

local function readConfig()
	local path = configPath()
	local file = io.open(path, "r")
	if not file then
		return defaultActions, DEFAULT_CONFIG_TEXT
	end
	local content = file:read("*a")
	file:close()
	local actions, err
	if type(content) == "string" then
		actions, err = parseConfig(content)
	else
		err = "could not read the file"
	end
	if not actions then
		aegisub.log("TagTool: invalid config file " .. path .. ": " .. tostring(err) .. "; using built-in defaults.\n")
		return defaultActions, DEFAULT_CONFIG_TEXT
	end
	return actions, content
end

local currentActions, currentConfigText = readConfig()

-- Known ASS override tag names, longest first, used when stripping tag values
-- for the "Match tag name only" option. Keep in sync with trckpxl.tags.
local TAG_NAMES = {
	"alpha", "xbord", "ybord", "xshad", "yshad", "iclip", "fade", "faze",
	"bord", "shad", "clip", "move", "blur", "fscx", "fscy",
	"1c", "2c", "3c", "4c", "1a", "2a", "3a", "4a",
	"an", "be", "fn", "fs", "fe", "fr", "fad", "fax", "fay", "fsp",
	"fry", "frx", "frz", "pbo", "pos", "org", "ko", "kf",
	"a", "b", "c", "i", "k", "K", "p", "q", "r", "s", "t", "u",
}
table.sort(TAG_NAMES, function(a, b) return #a > #b end)

-- Turns a braced tag block such as "{\an7}" or "{\pos(120,300)\i1}" into a
-- family block containing only the tag names: "{\an}" or "{\pos\i}".
local function familyTag(block)
	if type(block) ~= "string" then
		return block
	end
	local trimmed = block:match("^%s*(.-)%s*$")
	local inner = trimmed and trimmed:match("^{([^}]*)}$")
	if not inner then
		return block
	end
	local out = {}
	local len = #inner
	local i = 1
	while i <= len do
		local slash = inner:find("\\", i, true)
		if not slash then
			break
		end
		local j = slash + 1
		local name
		for _, candidate in ipairs(TAG_NAMES) do
			if inner:sub(j, j + #candidate - 1) == candidate then
				name = candidate
				break
			end
		end
		if not name then
			local k = j
			while k <= len and inner:sub(k, k):match("%w") do
				k = k + 1
			end
			name = inner:sub(j, k - 1)
		end
		if name ~= "" then
			out[#out + 1] = "\\" .. name
			j = j + #name
		else
			j = slash + 1
		end
		if inner:sub(j, j) == "(" then
			local depth = 0
			while j <= len do
				local ch = inner:sub(j, j)
				if ch == "(" then
					depth = depth + 1
				elseif ch == ")" then
					depth = depth - 1
				end
				j = j + 1
				if depth == 0 then
					break
				end
			end
			i = j
		else
			local nextSlash = inner:find("\\", j, true)
			if nextSlash then
				i = nextSlash
			else
				i = len + 1
			end
		end
	end
	if #out == 0 then
		return block
	end
	return "{" .. table.concat(out) .. "}"
end

local ACTION_VERBS = { add = "Add", remove = "Remove", toggle = "Toggle" }
local ACTION_PREPOSITIONS = { add = "to", remove = "from", toggle = "on" }
local WILDCARD_DESCRIPTIONS = {
	["*"] = "Remove all override tags from selected dialogue lines.",
	["#"] = "Remove all comment blocks from selected dialogue lines.",
}

local function describeAction(action)
	if action.mode == "remove" then
		local description = WILDCARD_DESCRIPTIONS[trim(action.tag)]
		if description then
			return description
		end
	end
	local verb = ACTION_VERBS[action.mode] or action.mode
	local prep = ACTION_PREPOSITIONS[action.mode] or "on"
	return string.format("%s %s %s selected dialogue lines.", verb, action.tag, prep)
end

local function showMessage(message)
	aegisub.dialog.display({
		{ class = "label", label = message },
	}, { "OK" }, { ok = "OK", cancel = "OK", close = "OK" })
end

-- Applies one action to the selected dialogue lines. Only dialogue lines are
-- touched, and an undo point is set only when at least one line changed.
local function applyTag(subs, sel, mode, tag, matchNameOnly, replaceSameName)
	local changedAny = false
	for _, i in ipairs(sel) do
		local line = subs[i]
		if line and line.class == "dialogue" then
			local newText, changed
			if mode == "add" then
				newText, changed = tags.add(line.text, tag, { replaceSameName = replaceSameName })
			elseif mode == "remove" then
				local target = matchNameOnly and familyTag(tag) or tag
				newText, changed = tags.remove(line.text, target)
			elseif mode == "toggle" then
				if matchNameOnly then
					local family = familyTag(tag)
					if tags.has(line.text, family) then
						newText, changed = tags.remove(line.text, family)
					else
						newText, changed = tags.add(line.text, tag, { replaceSameName = replaceSameName })
					end
				else
					newText, changed = tags.toggle(line.text, tag, { replaceSameName = replaceSameName })
				end
			end
			if newText == nil then
				aegisub.log("TagTool: " .. tostring(changed) .. "\n")
			elseif changed then
				line.text = newText
				subs[i] = line
				changedAny = true
			end
		end
	end
	if changedAny then
		aegisub.set_undo_point(script_name)
	end
	return changedAny
end

local function makeActionProcess(action)
	return function(subs, sel)
		applyTag(subs, sel, action.mode, action.tag, false, true)
		return sel
	end
end

local function configureActions(subs, sel)
	local text = currentConfigText
	local helper = { mode = "add", tag = "{\\i1}", name = "" }
	while true do
		local dialog = {
			{ x = 0, y = 0, width = 60, class = "label", label = "One action per line: mode|tag|display name (modes: add, remove, toggle)." },
			{ x = 0, y = 1, width = 60, height = 16, class = "textbox", name = "config", value = text },
			{ x = 0, y = 17, width = 60, class = "label", label = "Helper: build one action line and click Append action." },
			{ x = 0, y = 18, width = 8, class = "dropdown", name = "helperMode", items = { "add", "remove", "toggle" }, value = helper.mode },
			{ x = 8, y = 18, width = 16, class = "edit", name = "helperTag", value = helper.tag },
			{ x = 24, y = 18, width = 24, class = "edit", name = "helperName", value = helper.name },
			{ x = 0, y = 20, width = 60, height = 4, class = "label", label = "In remove mode, tag * clears all tags and tag # clears comments. Config lines starting with # are ignored.\nDisplay names must be unique and become menu items and hotkey commands.\nChanges take effect after Automation -> Reload Automation scripts." },
		}
		local button, res = aegisub.dialog.display(dialog, { "Append action", "Save", "Cancel" }, { ok = "Save", cancel = "Cancel", close = "Cancel" })
		if not button or button == false or button == "Cancel" then
			return sel
		end
		local mode = res.helperMode or helper.mode
		local tagText = res.helperTag or helper.tag
		local nameText = res.helperName or helper.name
		text = res.config or text
		if button == "Append action" then
			local action, err = tags.parseAction(mode .. "|" .. trim(tagText) .. "|" .. trim(nameText))
			if not action then
				showMessage("Cannot append action: " .. tostring(err))
				helper = { mode = mode, tag = tagText, name = nameText }
			else
				if text ~= "" and text:sub(-1) ~= "\n" then
					text = text .. "\n"
				end
				text = text .. tags.formatAction(action) .. "\n"
				helper = { mode = action.mode, tag = action.tag, name = action.name }
			end
		elseif button == "Save" then
			local actions, err = parseConfig(text)
			if not actions then
				showMessage("Cannot save actions: " .. tostring(err))
				helper = { mode = mode, tag = tagText, name = nameText }
			else
				local path = configPath()
				local file, openErr = io.open(path, "w")
				if not file then
					showMessage("Cannot write " .. path .. ": " .. tostring(openErr))
					helper = { mode = mode, tag = tagText, name = nameText }
				else
					local ok, writeErr = file:write(text)
					file:close()
					if not ok then
						showMessage("Cannot write " .. path .. ": " .. tostring(writeErr))
						helper = { mode = mode, tag = tagText, name = nameText }
					else
						currentActions = actions
						currentConfigText = text
						showMessage("Saved actions to:\n" .. path .. "\n\nReload Automation scripts (Automation -> Reload Automation scripts) to apply the change.")
						return sel
					end
				end
			end
		end
	end
end

local lastApply = {
	tag = "{\\i1}",
	mode = "add",
	matchNameOnly = false,
	replaceSameName = true,
}

local function applyTagDialog(subs, sel)
	local values = {
		tag = lastApply.tag,
		mode = lastApply.mode,
		matchNameOnly = lastApply.matchNameOnly,
		replaceSameName = lastApply.replaceSameName,
	}
	while true do
		local dialog = {
			{ x = 0, y = 0, width = 40, class = "label", label = "Tag block to apply (for example {\\i1} or {\\an7}):" },
			{ x = 0, y = 1, width = 40, class = "edit", name = "tag", value = values.tag },
			{ x = 0, y = 2, width = 10, class = "dropdown", name = "mode", items = { "add", "remove", "toggle" }, value = values.mode },
			{ x = 10, y = 2, width = 30, class = "checkbox", name = "matchNameOnly", label = "Match tag name only (any value)", value = values.matchNameOnly },
			{ x = 0, y = 3, width = 30, class = "checkbox", name = "replaceSameName", label = "Replace same-name tag when adding", value = values.replaceSameName },
			{ x = 0, y = 5, width = 40, height = 3, class = "label", label = "Applies to the selected dialogue lines. Match tag name only affects remove and toggle.\nIn remove mode, use * to clear all tags or # to clear all comments." },
		}
		local button, res = aegisub.dialog.display(dialog, { "Apply", "Cancel" }, { ok = "Apply", cancel = "Cancel", close = "Cancel" })
		if not button or button == false or button == "Cancel" then
			return sel
		end
		local tagText = trim(res.tag or "")
		local mode = res.mode or values.mode
		local action, err = tags.parseAction(mode .. "|" .. tagText .. "|Apply")
		if not action then
			showMessage("Invalid tag: " .. tostring(err))
			values = {
				tag = res.tag or values.tag,
				mode = mode,
				matchNameOnly = res.matchNameOnly and true or false,
				replaceSameName = res.replaceSameName and true or false,
			}
		else
			local matchNameOnly = res.matchNameOnly and true or false
			local replaceSameName = res.replaceSameName and true or false
			lastApply = {
				tag = tagText,
				mode = mode,
				matchNameOnly = matchNameOnly,
				replaceSameName = replaceSameName,
			}
			applyTag(subs, sel, mode, tagText, matchNameOnly, replaceSameName)
			return sel
		end
	end
end

local macroList = {}
for _, action in ipairs(currentActions) do
	macroList[#macroList + 1] = {
		"TagTool/" .. action.name,
		describeAction(action),
		makeActionProcess(action),
	}
end
macroList[#macroList + 1] = {
	"TagTool/Configure actions",
	"Edit the TagTool action list stored in ?user/trckpxl.TagTool.conf.",
	configureActions,
}
macroList[#macroList + 1] = {
	"TagTool/Apply tag",
	"Apply one tag with custom options to selected dialogue lines.",
	applyTagDialog,
}

local testExports = {
	parseConfig = parseConfig,
	familyTag = familyTag,
	applyTag = applyTag,
	defaultConfigText = DEFAULT_CONFIG_TEXT,
	defaultActions = defaultActions,
}

if haveDepCtrl then
	depRec:registerMacros(macroList, false, testExports)
else
	for _, macro in ipairs(macroList) do
		aegisub.register_macro(macro[1], macro[2], macro[3])
	end
end
