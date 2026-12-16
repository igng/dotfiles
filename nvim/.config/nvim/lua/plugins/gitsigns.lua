return {
	{
		"lewis6991/gitsigns.nvim",
		-- Load at startup for the signs: `keys` alone would defer it.
		lazy = false,
		opts = {
			current_line_blame = false,
		},
		keys = {
			{
				"<leader>gd",
				function()
					-- Inline diff against the index: removed lines appear above
					-- the current ones. Calling it again closes it.
					require("gitsigns").diffthis(nil, { unified = true })
				end,
				desc = "Toggle inline git diff",
			},
		},
	},
}
