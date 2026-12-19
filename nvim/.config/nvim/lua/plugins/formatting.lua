local ok, formatting = pcall(require, "local.formatting")
local excluded = ok and formatting.excluded or {}

return {
    {
        "stevearc/conform.nvim",

        event = { "BufWritePre" },

        opts = {
            formatters_by_ft = {
                c = { "clang_format" },
                cpp = { "clang_format" },
                python = { "ruff_format" },
                lua = { "stylua" },
                tex = { "latexindent" },
            },

            format_on_save = function(bufnr)
                local filename = vim.api.nvim_buf_get_name(bufnr)

                if vim.tbl_contains(excluded, filename) then
                    return nil
                end

                if vim.b[bufnr].disable_autoformat then
                    return nil
                end

                -- C/C++ without a .clang-format: the project has no declared
                -- style, and formatting would rewrite the whole file in LLVM
                -- style. Checked here, not as a clang_format condition, so the
                -- LSP fallback (clangd, also LLVM style) is skipped as well.
                local ft = vim.bo[bufnr].filetype

                if (ft == "c" or ft == "cpp")
                    and not vim.fs.root(bufnr, { ".clang-format", "_clang-format" })
                then
                    return nil
                end

                return {
                    -- Large files can take clang-format more than 500ms.
                    timeout_ms = 2000,
                    -- Format with the LSP when no formatter is set up.
                    lsp_format = "fallback",
                }
            end,
        },
        -- :FormatToggle lives in config/commands.lua: defined at startup,
        -- not only once conform loads on the first save.
    },
}
