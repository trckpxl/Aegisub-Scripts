-- trckpxl.Example — an example automation script for trckpxl's Aegisub Scripts.
-- Removes leading and trailing spaces from the text of selected dialogue lines.
--
-- Copy this file to start a new macro: keep the header globals, adjust the
-- DependencyControl record and feed URL, then register your macros with
-- depRec:registerMacros().

script_name = "Example"
script_description = "Trim spaces from selected dialogue lines"
script_author = "trckpxl"
script_version = "1.0.0" -- @{trckpxl.Example:version}
script_namespace = "trckpxl.Example"

local haveDepCtrl, DependencyControl, depRec = pcall(require, "l0.DependencyControl")

local util
if haveDepCtrl then
	depRec = DependencyControl({
		feed = "https://raw.githubusercontent.com/trckpxl/Aegisub-Scripts/main/DependencyControl.json",
		{ moduleName = "trckpxl.util", version = "1.0.0" },
	})
	util = depRec:requireModules()
else
	-- DependencyControl is not installed; fall back to a plain require, which works
	-- as long as the module file is present in ?user/automation/include.
	util = require("trckpxl.util")
end

local function process(subs, sel)
	local changed = false
	for _, i in ipairs(sel) do
		local line = subs[i]
		if line.class == "dialogue" then
			local trimmed = util.trim(line.text)
			if trimmed ~= line.text then
				line.text = trimmed
				subs[i] = line
				changed = true
			end
		end
	end
	if changed then
		aegisub.set_undo_point(script_name)
	end
end

if haveDepCtrl then
	depRec:registerMacros({
		{ "Trim Spaces", "Remove leading and trailing spaces from selected dialogue lines.", process },
	})
else
	aegisub.register_macro(
		"Trim Spaces",
		"Remove leading and trailing spaces from selected dialogue lines.",
		process
	)
end
