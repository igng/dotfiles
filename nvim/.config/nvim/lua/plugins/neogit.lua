return {
	{
		"NeogitOrg/neogit",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"sindrets/diffview.nvim",
			"folke/snacks.nvim",
		},
		cmd = "Neogit",
		keys = {
			{
				"<leader>gg",
				function()
					require("config.git_sidebar").open()
				end,
				desc = "Git status (below explorer)",
			},
			{
				"<leader>gz",
				function()
					require("config.git_sidebar").toggle_zoom()
				end,
				desc = "Toggle Neogit fullscreen",
			},
		},
		init = function()
			-- Open vertical splits on the left.
			vim.o.splitright = false
		end,
		opts = {
			kind = "vsplit",

			integrations = {
				diffview = true,
				telescope = false,
				snacks = true,
			},

			sections = {
				untracked = {
					folded = false,
				},
				unstaged = {
					folded = false,
				},
				staged = {
					folded = false,
				},
			},
		},
		config = function(_, opts)
			require("neogit").setup(opts)

			-- Neogit's own refresh-on-save autocmd fires only once: its callback
			-- returns an async task, and a truthy return deletes the autocmd.
			-- After the first save, later ones (like reverting a change) left
			-- the status stale. This one returns nothing, so it stays.
			vim.api.nvim_create_autocmd({ "BufWritePost", "ShellCmdPost", "VimResume" }, {
				group = vim.api.nvim_create_augroup("NeogitRefreshOnSave", { clear = true }),
				callback = function(ev)
					local status = require("neogit.buffers.status")
					if status.is_open() and not vim.bo[ev.buf].filetype:match("^Neogit") then
						status.instance():dispatch_refresh(nil, ev.event .. ":" .. ev.file)
					end
				end,
			})
		end,
	},
}
