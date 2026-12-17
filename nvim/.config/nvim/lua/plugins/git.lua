-- The fugitive status window, if one is open in this tab.
local function fugitive_win()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "fugitive" then
			return win
		end
	end
end

-- Cheat sheet listed below the git status: a heading, then its keys.
-- g? still opens fugitive's full list of keys.
local cheatsheet = {
	{
		"Stage",
		{ "s", "stage" },
		{ "u", "unstage" },
		{ "-", "stage or unstage" },
		{ "X", "discard changes" },
	},
	{
		"Review",
		{ "=", "inline diff" },
		{ "dv", "side-by-side diff" },
		{ "<CR>", "open file" },
	},
	{
		"Commit",
		{ "cc", "commit" },
		{ "ca", "amend last commit" },
		{ "cw", "reword last commit" },
		{ "czz", "stash changes" },
	},
	{
		"Move",
		{ ")", "next item" },
		{ "(", "previous item" },
		{ "gu", "go to unstaged" },
		{ "gs", "go to staged" },
	},
	{
		"Remote",
		{ ",gp", "push" },
		{ ",gP", "pull" },
	},
	{
		"Other",
		{ "g?", "all keys" },
		{ "gq", "close" },
	},
}

local hints_ns = vim.api.nvim_create_namespace("fugitive_cheatsheet")

-- Draw the cheat sheet as virtual lines after the last line: not text of the
-- buffer, so the status keys never act on it.
local function show_cheatsheet(buf)
	if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].filetype ~= "fugitive" then
		return
	end

	-- Align the descriptions: pad every key to the longest one.
	local key_width = 0
	for _, group in ipairs(cheatsheet) do
		for i = 2, #group do
			key_width = math.max(key_width, #group[i][1])
		end
	end

	local lines = {}
	for _, group in ipairs(cheatsheet) do
		table.insert(lines, { { "", "Normal" } })
		table.insert(lines, { { group[1], "Title" } })
		for i = 2, #group do
			local key, what = group[i][1], group[i][2]
			table.insert(lines, {
				{ "  " .. key .. string.rep(" ", key_width - #key + 2), "Special" },
				{ what, "Comment" },
			})
		end
	end

	vim.api.nvim_buf_clear_namespace(buf, hints_ns, 0, -1)
	vim.api.nvim_buf_set_extmark(buf, hints_ns, vim.api.nvim_buf_line_count(buf) - 1, 0, {
		virt_lines = lines,
	})
end

return {
	{
		"tpope/vim-fugitive",
		-- Eager: it detects the repo of each buffer as it is read.
		lazy = false,
		config = function()
			-- Fugitive redraws the status (on open, stage, commit...) and
			-- then fires FugitiveIndex: draw the cheat sheet again each time.
			vim.api.nvim_create_autocmd("User", {
				group = vim.api.nvim_create_augroup("FugitiveCheatsheet", { clear = true }),
				pattern = "FugitiveIndex",
				callback = function()
					local buf = vim.api.nvim_get_current_buf()
					vim.schedule(function()
						show_cheatsheet(buf)
					end)
				end,
			})
		end,
		keys = {
			{
				"<leader>gg",
				function()
					local win = fugitive_win()
					if win then
						vim.api.nvim_win_close(win, false)
						return
					end
					-- Status in a vertical split taking half of the screen.
					vim.cmd("vertical Git")
					vim.cmd("vertical resize " .. math.floor(vim.o.columns / 2))
				end,
				desc = "Toggle git status",
			},
			{ "<leader>ga", "<cmd>Git add %<CR>", desc = "Stage current file" },
			-- --verbose: the diff being committed shows below the message.
			{ "<leader>gc", "<cmd>Git commit --verbose<CR>", desc = "Commit" },
			{ "<leader>gC", "<cmd>Git commit --amend --verbose<CR>", desc = "Amend last commit" },
			{ "<leader>gp", "<cmd>Git push<CR>", desc = "Push" },
			{ "<leader>gP", "<cmd>Git pull<CR>", desc = "Pull" },
			{ "<leader>gl", "<cmd>Git log --oneline --graph --decorate -50<CR>", desc = "Log" },
		},
	},

	{
		"sindrets/diffview.nvim",
		cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
		keys = {
			{
				"<leader>gD",
				function()
					if require("diffview.lib").get_current_view() then
						vim.cmd("DiffviewClose")
					else
						vim.cmd("DiffviewOpen")
					end
				end,
				desc = "Review all changes (diffview)",
			},
			{ "<leader>gh", "<cmd>DiffviewFileHistory %<CR>", desc = "History of current file" },
		},
	},
}
