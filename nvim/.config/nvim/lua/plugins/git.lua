-- The fugitive status window, if one is open in this tab.
local function fugitive_win()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "fugitive" then
			return win
		end
	end
end

return {
	{
		"tpope/vim-fugitive",
		-- Eager: it detects the repo of each buffer as it is read.
		lazy = false,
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
