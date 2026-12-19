return {
    {
        -- The main branch: setup() only takes install_dir. Parsers are
        -- installed with install(), and highlighting is started by Neovim
        -- itself (vim.treesitter.start) for each buffer.
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        -- The main branch does not support lazy-loading.
        lazy = false,
        build = ":TSUpdate",

        config = function()
            -- Installs only the parsers that are missing.
            require("nvim-treesitter").install({
                "c",
                "cpp",
                "cmake",
                "doxygen",
                "lua",
                "python",
                "markdown",
                "markdown_inline",
                "vim",
                "vimdoc",
            })

            -- Indentation stays with Vim's cindent: Tree-sitter indent is
            -- still experimental, and clang-format fixes it on save anyway.
            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("TreesitterStart", { clear = true }),
                pattern = { "c", "cpp", "cmake", "lua", "python", "markdown" },
                callback = function(args)
                    -- pcall: no error while a parser is still being installed.
                    pcall(vim.treesitter.start, args.buf)
                end,
            })
        end,
    },

    {
        -- Keeps the enclosing namespace, class and function visible at the
        -- top of the window when deep inside long code.
        "nvim-treesitter/nvim-treesitter-context",
        event = { "BufReadPost", "BufNewFile" },
        opts = {
            max_lines = 3,
        },
    },
}
