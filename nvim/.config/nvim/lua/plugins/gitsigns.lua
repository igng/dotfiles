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
			{
				"]h",
				function()
					require("gitsigns").nav_hunk("next")
				end,
				desc = "Next hunk",
			},
			{
				"[h",
				function()
					require("gitsigns").nav_hunk("prev")
				end,
				desc = "Previous hunk",
			},
			{
				-- On a staged hunk, this unstages it. In visual mode, only
				-- the selected lines.
				"<leader>hs",
				function()
					if vim.fn.mode():match("[vV]") then
						require("gitsigns").stage_hunk({ vim.fn.line("v"), vim.fn.line(".") })
					else
						require("gitsigns").stage_hunk()
					end
				end,
				mode = { "n", "x" },
				desc = "Stage/unstage hunk",
			},
			{
				"<leader>hr",
				function()
					if vim.fn.mode():match("[vV]") then
						require("gitsigns").reset_hunk({ vim.fn.line("v"), vim.fn.line(".") })
					else
						require("gitsigns").reset_hunk()
					end
				end,
				mode = { "n", "x" },
				desc = "Discard hunk changes",
			},
			{
				"<leader>hp",
				function()
					require("gitsigns").preview_hunk_inline()
				end,
				desc = "Preview hunk",
			},
		},
	},
}
