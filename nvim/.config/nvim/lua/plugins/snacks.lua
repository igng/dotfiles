return {
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,

		opts = {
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
