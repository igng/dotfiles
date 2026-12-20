-- Cheat sheet of every shortcut, opened with <leader>?.
--
-- Read live from Neovim each time: any mapping with a `desc` shows up, so the
-- sheet never goes stale. Ours come first, sorted into the which-key groups;
-- Neovim's own default mappings come last.
local M = {}

-- Leader groups, by the key after <leader>. which-key names its popup groups
-- from this same list (lua/plugins/which-key.lua), so the two always agree.
M.groups = {
	{ "c", "Code" },
	{ "d", "Debug" },
	{ "f", "Find" },
	{ "g", "Git" },
	{ "h", "Hunk" },
}

local modes = { "n", "x", "o", "i", "t" }

-- Neovim sets its default mappings before it runs init.lua: snapshot them
-- there, before ours exist, to tell them apart later. Each is keyed by mode,
-- key and description, so a default we remap counts as ours.
local defaults = {}

local function default_id(mode, map)
	return mode .. "\0" .. map.lhs .. "\0" .. (map.desc or "")
end

function M.snapshot_defaults()
	for _, mode in ipairs(modes) do
		for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
			defaults[default_id(mode, map)] = true
		end
	end
end

-- Also the buffer-local ones Neovim sets later, e.g. when an LSP attaches.
local function is_builtin(map, mode)
	if defaults[default_id(mode, map)] then
		return true
	end
	local src = map.callback and debug.getinfo(map.callback, "S").source or ""
	return src:match("^@vim/") ~= nil
end

local function section_of(lhs, sections)
	local leader = vim.g.mapleader or "\\"
	if vim.startswith(lhs, leader) then
		local next_key = lhs:sub(#leader + 1, #leader + 1)
		for _, group in ipairs(M.groups) do
			if next_key == group[1] and #lhs > #leader + 1 then
				return sections[group[2]]
			end
		end
		return sections.Leader
	end
	return sections.Other
end

-- Every described mapping, global and local to `buf`, by section.
local function collect(buf)
	local sections = { Leader = {}, Other = {}, Neovim = {} }
	for _, group in ipairs(M.groups) do
		sections[group[2]] = {}
	end

	-- One row per key and description, listing every mode it works in.
	local rows = {}
	local function add(map, mode)
		if not map.desc or map.desc == "which_key_ignore" or map.lhs:match("^<Plug>") then
			return
		end
		local lhs = vim.fn.keytrans(map.lhsraw or map.lhs)
		local id = lhs .. "\0" .. map.desc
		local row = rows[id]
		if not row then
			row = { lhs = lhs, desc = map.desc, modes = {} }
			rows[id] = row
			local section = is_builtin(map, mode) and sections.Neovim or section_of(lhs, sections)
			table.insert(section, row)
		end
		if not vim.tbl_contains(row.modes, mode) then
			table.insert(row.modes, mode)
		end
	end

	for _, mode in ipairs(modes) do
		for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
			add(map, mode)
		end
		for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
			add(map, mode)
		end
	end

	for _, section in pairs(sections) do
		table.sort(section, function(a, b)
			local la, lb = a.lhs:lower(), b.lhs:lower()
			if la ~= lb then
				return la < lb
			end
			return a.lhs > b.lhs -- lowercase before uppercase
		end)
	end
	return sections
end

-- The sheet's lines, each a list of { text, highlight } chunks.
local function render(sections)
	local order = {}
	for _, group in ipairs(M.groups) do
		table.insert(order, group[2])
	end
	vim.list_extend(order, { "Leader", "Other", "Neovim" })
	local titles = {
		Leader = "Leader (general)",
		Other = "Other keys",
		Neovim = "Neovim defaults",
	}

	-- Keys line up across the whole sheet; the mode tags within each section.
	local key_width = 0
	for _, section in pairs(sections) do
		for _, row in ipairs(section) do
			key_width = math.max(key_width, vim.fn.strdisplaywidth(row.lhs))
		end
	end

	local lines = {}
	for _, name in ipairs(order) do
		local section = sections[name]
		if #section > 0 then
			if #lines > 0 then
				table.insert(lines, {})
			end
			table.insert(lines, { { titles[name] or name, "Title" } })
			local desc_width = 0
			for _, row in ipairs(section) do
				desc_width = math.max(desc_width, vim.fn.strdisplaywidth(row.desc))
			end
			for _, row in ipairs(section) do
				local line = {
					{ "  " .. row.lhs .. string.rep(" ", key_width - vim.fn.strdisplaywidth(row.lhs) + 3), "Special" },
					{ row.desc, "Normal" },
				}
				-- Normal mode goes without saying: only tag the others.
				if not (#row.modes == 1 and row.modes[1] == "n") then
					local pad = string.rep(" ", desc_width - vim.fn.strdisplaywidth(row.desc) + 3)
					table.insert(line, { pad .. table.concat(row.modes, " "), "Comment" })
				end
				table.insert(lines, line)
			end
		end
	end
	return lines
end

function M.open()
	local lines = render(collect(vim.api.nvim_get_current_buf()))

	local buf = vim.api.nvim_create_buf(false, true)
	local text, width = {}, 0
	for i, line in ipairs(lines) do
		local s = ""
		for _, chunk in ipairs(line) do
			s = s .. chunk[1]
		end
		text[i] = s
		width = math.max(width, vim.fn.strdisplaywidth(s))
	end
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, text)

	local ns = vim.api.nvim_create_namespace("cheatsheet")
	for i, line in ipairs(lines) do
		local col = 0
		for _, chunk in ipairs(line) do
			vim.api.nvim_buf_set_extmark(buf, ns, i - 1, col, { end_col = col + #chunk[1], hl_group = chunk[2] })
			col = col + #chunk[1]
		end
	end
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"

	width = math.min(width + 2, vim.o.columns - 4)
	local height = math.min(#text, vim.o.lines - 6)
	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2) - 1,
		col = math.floor((vim.o.columns - width) / 2),
		border = "rounded",
		title = " Shortcuts  (modes other than normal at the right) ",
		title_pos = "center",
		footer = " q / <Esc> close   / search ",
		footer_pos = "center",
	})
	vim.wo[win].cursorline = true
	vim.wo[win].number = false
	vim.wo[win].signcolumn = "no"

	for _, key in ipairs({ "q", "<Esc>" }) do
		vim.keymap.set("n", key, function()
			vim.api.nvim_win_close(win, true)
		end, { buffer = buf, nowait = true })
	end
end

return M
