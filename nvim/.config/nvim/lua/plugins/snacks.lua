return {
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,

		opts = {
			-- File tree in a left column; `nvim <dir>` opens it too.
			explorer = {
				enabled = true,
				replace_netrw = true,
			},

			picker = {
				enabled = true,
				sources = {
					explorer = {
						-- Left column: 20% of the editor width.
						layout = { layout = { width = 0.2, min_width = 30 } },
					},
				},
			},

			notifier = {
				enabled = true,
			},
			-- Huge files (generated code, amalgamations): turn off
			-- Tree-sitter, LSP and other heavy features so editing stays fast.
			bigfile = {
				enabled = true,
			},
		},

		keys = {
			-- Pressed again, it closes the explorer: Snacks closes an open
			-- picker of the same source rather than opening a second one.
			{
				"<leader>e",
				function()
					Snacks.explorer()
				end,
				desc = "File explorer",
			},
			-- A shell in a bottom split, to run git (or anything) without
			-- leaving nvim. The same key hides it again, keeping the shell
			-- and its history. <C-_> is what most terminals send for <C-/>.
			{
				"<C-/>",
				function()
					Snacks.terminal()
				end,
				mode = { "n", "t" },
				desc = "Toggle terminal",
			},
			{
				"<C-_>",
				function()
					Snacks.terminal()
				end,
				mode = { "n", "t" },
				desc = "which_key_ignore",
			},
		},
	},
}
