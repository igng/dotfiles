return {
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,

		opts = {
			explorer = {
				enabled = true,
				replace_netrw = true,
			},

			picker = {
				enabled = true,
				sources = {
					explorer = {
						-- Left column: 30% of the editor width.
						layout = { layout = { width = 0.3, min_width = 30 } },
					},
				},
			},

			notifier = {
				enabled = true,
			},
		},

		keys = {
			{
				"<leader>e",
				function()
					require("config.git_sidebar").toggle_explorer()
				end,
				desc = "File Explorer",
			},
			{
				"<leader>E",
				function()
					require("config.git_sidebar").toggle_explorer({ cwd = vim.uv.cwd() })
				end,
				desc = "Project Explorer",
			},
		},
	},
}
