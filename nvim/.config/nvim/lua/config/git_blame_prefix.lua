local M = {}

-- Per buffer: a table of hashes by line once blamed, PENDING while the first
-- blame runs, nil when there is nothing to blame (not a file, not in a git
-- repo, untracked): then no label is shown at all.
local blame_hashes = {}
local update_ids = {}
local PENDING = "pending"

-- Whether the label is shown: off at startup, toggled with <leader>gb.
local enabled = false

local LABEL_WIDTH = #"[xxxxxxxx]"

-- Redraw the label in the buffer's windows. Neovim measures the status
-- column's width once and keeps it, so a dropped label would leave its blank
-- space behind: setting the option again makes it measure anew.
local function refresh(bufnr)
	for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
		local value = vim.api.nvim_get_option_value("statuscolumn", { win = win })
		vim.api.nvim_set_option_value("statuscolumn", value, { win = win, scope = "local" })
	end
end

-- Redraw the label in every window, as refresh() does for one buffer.
local function refresh_all()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		local value = vim.api.nvim_get_option_value("statuscolumn", { win = win })
		vim.api.nvim_set_option_value("statuscolumn", value, { win = win, scope = "local" })
	end
end

-- No blame for this buffer: drop the label.
local function no_blame(bufnr)
	blame_hashes[bufnr] = nil
	refresh(bufnr)
end

function M.update(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()

	-- Hidden label: no need to ask git, the next toggle blames anew.
	if not enabled or not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	local filename = vim.api.nvim_buf_get_name(bufnr)

	if filename == "" or vim.bo[bufnr].buftype ~= "" then
		return
	end

	-- Outside any git repo, or inside a .git directory (commit messages,
	-- rebase todos): no label, and no need to ask git.
	if filename:find("/%.git/") or not vim.fs.root(filename, ".git") then
		blame_hashes[bufnr] = nil
		return
	end

	-- First blame of this buffer: keep the label's space blank meanwhile.
	if type(blame_hashes[bufnr]) ~= "table" then
		blame_hashes[bufnr] = PENDING
	end

	-- Prevent older asynchronous requests from overwriting newer results.
	update_ids[bufnr] = (update_ids[bufnr] or 0) + 1
	local request_id = update_ids[bufnr]

	local function is_current()
		return vim.api.nvim_buf_is_valid(bufnr) and update_ids[bufnr] == request_id
	end

	-- Find the Git repository.
	vim.system({
		"git",
		"-C",
		vim.fn.fnamemodify(filename, ":h"),
		"rev-parse",
		"--show-toplevel",
	}, { text = true }, function(root_result)
		vim.schedule(function()
			if not is_current() then
				return
			end

			if root_result.code ~= 0 then
				no_blame(bufnr)
				return
			end

			local git_root = vim.trim(root_result.stdout)
			local relative_path = vim.fs.relpath(git_root, filename)

			if not relative_path then
				no_blame(bufnr)
				return
			end

			-- Retrieve blame asynchronously.
			vim.system({
				"git",
				"-C",
				git_root,
				"blame",
				"--line-porcelain",
				"--",
				relative_path,
			}, { text = true }, function(result)
				vim.schedule(function()
					if not is_current() then
						return
					end

					if result.code ~= 0 then
						no_blame(bufnr)
						return
					end

					local hashes = {}

					for entry in result.stdout:gmatch("[^\r\n]+") do
						local hash = entry:match("^(%x+) %d+ %d+")

						if hash then
							if hash:match("^0+$") then
								hashes[#hashes + 1] = "xxxxxxxx"
							else
								hashes[#hashes + 1] = hash:sub(1, 8)
							end
						end
					end

					blame_hashes[bufnr] = hashes
					refresh(bufnr)
				end)
			end)
		end)
	end)
end

-- Gitsigns' sign namespaces, unstaged first: its sign wins when both exist.
local sign_namespaces = { "gitsigns_signs_", "gitsigns_signs_staged" }

-- Highlight group of the Gitsigns sign on a line, if any.
local function sign_hl(bufnr, lnum)
	local namespaces = vim.api.nvim_get_namespaces()

	for _, name in ipairs(sign_namespaces) do
		local ns = namespaces[name]

		if ns then
			local marks = vim.api.nvim_buf_get_extmarks(
				bufnr,
				ns,
				{ lnum - 1, 0 },
				{ lnum - 1, -1 },
				{ details = true, limit = 1 }
			)
			local hl = marks[1] and marks[1][4].sign_hl_group

			if hl then
				return hl
			end
		end
	end
end

-- Custom status column.
function M.statuscolumn()
	local winid = tonumber(vim.g.statusline_winid) or vim.api.nvim_get_current_win()

	local bufnr = vim.api.nvim_win_get_buf(winid)
	local lnum = vim.v.lnum

	local hashes = enabled and blame_hashes[bufnr] or nil

	local winopt = vim.wo[winid]

	-- Respect absolute and relative line numbering.
	local number = ""

	if winopt.number or winopt.relativenumber then
		local cursor_line = vim.api.nvim_win_get_cursor(winid)[1]

		local displayed_line = lnum

		if winopt.relativenumber and lnum ~= cursor_line then
			displayed_line = math.abs(lnum - cursor_line)
		end

		number = string.format("%" .. winopt.numberwidth .. "d", displayed_line)
	end

	local label = ""

	if hashes == PENDING then
		label = string.rep(" ", LABEL_WIDTH + 1)
	elseif hashes then
		-- Lines past the last blame (new, unsaved) are not committed yet.
		local hash = hashes[lnum] or "xxxxxxxx"
		-- Colour the label like the line's Gitsigns sign (added, changed, ...).
		local hl = sign_hl(bufnr, lnum) or "Comment"
		label = string.format("%%#%s#[%s]%%* ", hl, hash)
	end

	-- Wrapped (virtnum > 0) and virtual (virtnum < 0) rows are not lines of
	-- their own: blank, like the native number column, keeping the width.
	if vim.v.virtnum ~= 0 then
		number = string.rep(" ", #number)
		if label ~= "" then
			label = string.rep(" ", LABEL_WIDTH + 1)
		end
	end

	-- %s preserves the native sign column (including Gitsigns).
	return string.format("%s%s %%s ", label, number)
end

-- Show or hide the label. Shown again, it blames the visible buffers anew:
-- they may have changed while it was hidden.
function M.toggle()
	enabled = not enabled

	if enabled then
		local seen = {}

		for _, win in ipairs(vim.api.nvim_list_wins()) do
			local bufnr = vim.api.nvim_win_get_buf(win)

			if not seen[bufnr] then
				seen[bufnr] = true
				M.update(bufnr)
			end
		end
	end

	refresh_all()
end

vim.keymap.set("n", "<leader>gb", M.toggle, { desc = "Toggle git blame label" })

-- Refresh blame when entering or saving a buffer.
vim.api.nvim_create_autocmd({
	"BufEnter",
	"BufWritePost",
}, {
	callback = function(args)
		M.update(args.buf)
	end,
})

-- Clean up cached data when buffers are deleted.
vim.api.nvim_create_autocmd("BufDelete", {
	callback = function(args)
		blame_hashes[args.buf] = nil
		update_ids[args.buf] = nil
	end,
})

-- Activate custom status column.
vim.o.statuscolumn = "%!v:lua.require'config.git_blame_prefix'.statuscolumn()"

return M
