return {
	{
		-- mason.nvim itself is set up in plugins/mason.lua.
		"neovim/nvim-lspconfig",

		dependencies = {
			"mason-org/mason.nvim",
			"saghen/blink.cmp",
		},

		config = function()
			local capabilities = require("blink.cmp").get_lsp_capabilities()

			vim.lsp.config("clangd", {
				capabilities = capabilities,

				cmd = {
					"clangd",
					"--background-index",
					"--clang-tidy",
					"--completion-style=detailed",
					-- Large codebases have their own include conventions:
					-- don't let completion insert #includes on its own.
					"--header-insertion=never",
					-- Accepting a function inserts just "name()": the parameters are
					-- shown in blink's signature popup instead of as placeholders.
					"--function-arg-placeholders=0",
					-- Keep preambles in RAM: faster reparsing, more memory.
					"--pch-storage=memory",
					-- For cross or custom compilers (e.g. in the devcontainer),
					-- let clangd ask them for their system include paths:
					-- "--query-driver=/usr/bin/g++,/opt/toolchains/**/bin/*",
				},
			})

			vim.lsp.config("pyright", {
				capabilities = capabilities,
			})

			vim.lsp.config("lua_ls", {
				capabilities = capabilities,
			})

			vim.lsp.enable({
				"clangd",
				"pyright",
				"lua_ls",
			})
		end,
	},
}
