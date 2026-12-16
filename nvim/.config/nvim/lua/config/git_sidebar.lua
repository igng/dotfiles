-- Left sidebar: Snacks explorer on top, Neogit status below it.
--
--   EXPLORER | editor
--   ---------|
--   NEOGIT   |
--
-- The column width comes from the explorer layout (lua/plugins/snacks.lua).
local M = {}

-- Fraction of the left column's height given to Neogit.
M.git_height = 0.4

-- The explorer picker and its root window: a real split, which the picker's
-- input and list floats are laid out over.
local function explorer()
	local picker = Snacks.picker.get({ source = "explorer" })[1]
	local root = picker and picker.layout and picker.layout.root
	if root and root:valid() then
		return picker, root.win
	end
end

---@param explorer_opts? table passed to Snacks.explorer()
local function open_explorer(explorer_opts)
	local picker, root = explorer()
	if root then
		return picker, root
	end
	Snacks.explorer(explorer_opts)
	-- The layout is shown on the next tick: wait for its root window.
	vim.wait(1000, function()
		picker, root = explorer()
		return root ~= nil
	end, 10)
	if not root then
		vim.notify("Explorer did not open", vim.log.levels.ERROR)
	end
	return picker, root
end

local function neogit_win()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NeogitStatus" then
			return win
		end
	end
end

--- Open the explorer, and Neogit below it.
---@param opts? { cwd?: string, explorer?: table }
function M.open(opts)
	opts = opts or {}

	-- Neogit already in the column, but no explorer: Snacks would open the
	-- explorer as a column of its own. Close Neogit, rebuild both below.
	local neo = neogit_win()
	if neo and not explorer() then
		-- Neogit sets its window's local cwd to the repo it shows.
		opts.cwd = opts.cwd or vim.fn.getcwd(neo)
		vim.api.nvim_win_close(neo, true)
	end

	local picker, root = open_explorer(opts.explorer)
	if not root then
		return
	end

	local existing = neogit_win()
	if existing then
		vim.api.nvim_set_current_win(existing)
		return
	end

	local column_height = vim.api.nvim_win_get_height(root)
	-- split_below splits the current window: make it the explorer's root.
	vim.api.nvim_win_call(root, function()
		require("neogit").open({ kind = "split_below", cwd = opts.cwd })
	end)

	local win = neogit_win()
	if not win then
		return
	end
	vim.api.nvim_win_set_height(win, math.floor(column_height * M.git_height))
	vim.wo[win].winfixheight = true
	vim.wo[win].winfixwidth = true
	-- Fit the explorer's floats to its shrunken root window now, rather than
	-- waiting for WinResized.
	picker.layout:update()
	vim.api.nvim_set_current_win(win)
end

-- Not a project session: git commit messages, pagers, diffs, help, stdin.
local function skip_startup()
	if vim.o.diff or vim.g.git_sidebar_stdin then
		return true
	end
	local buf = vim.api.nvim_get_current_buf()
	if vim.bo[buf].buftype ~= "" and vim.bo[buf].filetype ~= "snacks_picker_list" then
		return true
	end
	local ft = vim.bo[buf].filetype
	return ft == "gitcommit" or ft == "gitrebase" or ft == "gitconfig"
end

--- At startup: explorer, plus Neogit when the project is in a git repo.
function M.startup()
	if skip_startup() then
		return
	end

	-- `nvim <dir>`: Snacks already opened the explorer there and focuses it.
	-- Its window may not be shown yet, so look for the picker itself.
	local picker = Snacks.picker.get({ source = "explorer" })[1]
	local cwd = picker and picker:cwd() or vim.uv.cwd()
	local editor = not picker and vim.api.nvim_get_current_win() or nil

	if vim.fs.root(cwd, ".git") then
		M.open({ cwd = cwd })
	else
		open_explorer()
	end

	if editor and vim.api.nvim_win_is_valid(editor) then
		vim.api.nvim_set_current_win(editor)
	elseif picker then
		picker:focus()
	end
end

-- Close Neogit's window through its status buffer, which keeps the folds and
-- cursor for the next open.
local function close_neogit(win)
	local instance = require("neogit.buffers.status").instance(vim.fn.getcwd(win))
	if instance and instance.buffer and instance.buffer.handle == vim.api.nvim_win_get_buf(win) then
		instance:close()
	else
		pcall(vim.api.nvim_win_close, win, true)
	end
end

--- Toggle the whole left column: explorer and Neogit together. Either one
--- open closes both. Snacks alone opens the explorer as a full-height column
--- at the left edge, so open the column like at startup: explorer on top,
--- Neogit below when inside a git repo.
---@param explorer_opts? table passed to Snacks.explorer()
function M.toggle_explorer(explorer_opts)
	local picker = Snacks.picker.get({ source = "explorer" })[1]
	local neo = neogit_win()

	if picker or neo then
		if picker then
			picker:close()
		end
		if neo then
			close_neogit(neo)
		end
		return
	end

	local cwd = explorer_opts and explorer_opts.cwd or vim.fn.getcwd()
	if vim.fs.root(cwd, ".git") then
		M.open({ cwd = cwd, explorer = explorer_opts })
	else
		open_explorer(explorer_opts)
	end

	-- Like Snacks.explorer(): focus the explorer.
	picker = explorer()
	if picker then
		picker:focus("list")
	end
end

-- Neogit fullscreen, in a tab of its own: see M.toggle_zoom().
---@type { tab: integer, origin: integer, cwd: string, focus?: boolean }?
local zoom

-- A window of the current tab to edit files in: the previous window if it is
-- one, else the first. Not the explorer, Neogit or another special window.
local function editor_win()
	local _, root = explorer()
	local wins = { vim.fn.win_getid(vim.fn.winnr("#")) }
	vim.list_extend(wins, vim.api.nvim_tabpage_list_wins(0))
	for _, win in ipairs(wins) do
		if
			vim.api.nvim_win_is_valid(win)
			and win ~= root
			and vim.api.nvim_win_get_config(win).relative == ""
			and vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ""
		then
			return win
		end
	end
end

--- Toggle Neogit between fullscreen, in a tab of its own, and the column
--- below the explorer. Leaving the fullscreen tab in any way (this toggle,
--- q, opening a file with <CR>) puts Neogit back below the explorer, if the
--- explorer is still open.
function M.toggle_zoom()
	if zoom and vim.api.nvim_tabpage_is_valid(zoom.tab) then
		if vim.api.nvim_get_current_tabpage() ~= zoom.tab then
			-- Zoomed, but from another tab: go there.
			vim.api.nvim_set_current_tabpage(zoom.tab)
			return
		end
		zoom.focus = true
		local win = neogit_win()
		if win then
			close_neogit(win)
		else
			vim.cmd("tabclose")
		end
		return
	end

	local win = neogit_win()
	local cwd = win and vim.fn.getcwd(win) or vim.fn.getcwd()
	local origin = vim.api.nvim_get_current_tabpage()

	-- Leaving the tab, Neogit opens files in the current window of this one:
	-- make it an editor window, not the explorer.
	local editor = editor_win()
	if editor then
		vim.api.nvim_set_current_win(editor)
	end

	if win then
		close_neogit(win)
	end

	-- close_neogit() closes the window on the next tick: open after that.
	vim.schedule(function()
		require("neogit").open({ kind = "tab", cwd = cwd })
		local tab = vim.api.nvim_get_current_tabpage()
		if tab ~= origin then
			zoom = { tab = tab, origin = origin, cwd = cwd }
		end
	end)
end

-- The fullscreen tab was closed: back to its origin tab, with Neogit below
-- the explorer again. The focus stays where it was, so a file opened from
-- Neogit lands in the editor, unless the toggle closed it: then Neogit.
local function unzoom()
	if not zoom or vim.api.nvim_tabpage_is_valid(zoom.tab) then
		return
	end
	local z = zoom
	zoom = nil

	if vim.api.nvim_tabpage_is_valid(z.origin) then
		vim.api.nvim_set_current_tabpage(z.origin)
	end

	local _, root = explorer()
	if not root or vim.api.nvim_win_get_tabpage(root) ~= vim.api.nvim_get_current_tabpage() or neogit_win() then
		return
	end

	local cur = vim.api.nvim_get_current_win()
	M.open({ cwd = z.cwd })
	if not z.focus and vim.api.nvim_win_is_valid(cur) then
		vim.api.nvim_set_current_win(cur)
	end
end

--- <C-w>h/j/k/l that treats the explorer as a window. Its split is not
--- focusable and its list is a float, so plain wincmd skips it.
---@param dir "h"|"j"|"k"|"l"
function M.navigate(dir)
	local picker, root = explorer()
	local cur = vim.api.nvim_get_current_win()

	-- From the explorer's floats, move as if from its split.
	local from = cur
	if picker then
		for _, w in pairs(picker.layout.wins) do
			if w.win == cur then
				from = root
			end
		end
	end

	local target = vim.api.nvim_win_call(from, function()
		return vim.fn.win_getid(vim.fn.winnr(dir))
	end)

	if target == from then
		return
	elseif target == root then
		picker:focus("list")
	else
		vim.api.nvim_set_current_win(target)
	end
end

function M.setup()
	for _, dir in ipairs({ "h", "j", "k", "l" }) do
		local nav = function()
			M.navigate(dir)
		end
		vim.keymap.set("n", "<C-w>" .. dir, nav, { desc = "Go to window " .. dir })
		vim.keymap.set("n", "<C-w><C-" .. dir .. ">", nav, { desc = "Go to window " .. dir })
	end

	local group = vim.api.nvim_create_augroup("GitSidebar", { clear = true })
	vim.api.nvim_create_autocmd("StdinReadPre", {
		group = group,
		callback = function()
			vim.g.git_sidebar_stdin = true
		end,
	})
	vim.api.nvim_create_autocmd("TabClosed", {
		group = group,
		callback = function()
			-- Before Neogit's own scheduled file open, which then lands in the
			-- window unzoom() leaves focused.
			vim.schedule(unzoom)
		end,
	})
	vim.api.nvim_create_autocmd("VimEnter", {
		group = group,
		nested = true,
		callback = function()
			-- Let the other VimEnter handlers (lazy, Snacks) finish first.
			vim.schedule(M.startup)
		end,
	})
end

return M
