return {
    {
        "nvim-telescope/telescope.nvim",
        version = "*",

        dependencies = {
            "nvim-lua/plenary.nvim",
            {
                "nvim-telescope/telescope-fzf-native.nvim",
                build = "make",
            },
        },

        keys = {
            {
                "<leader>ff",
                "<cmd>Telescope find_files<CR>",
                desc = "Find files",
            },
            {
                "<leader>fg",
                "<cmd>Telescope live_grep<CR>",
                desc = "Live grep",
            },
            {
                "<leader>fb",
                "<cmd>Telescope buffers<CR>",
                desc = "Buffers",
            },
            {
                "<leader>fh",
                "<cmd>Telescope help_tags<CR>",
                desc = "Help tags",
            },
            {
                "<leader>fk",
                "<cmd>Telescope keymaps<CR>",
                desc = "Search keymaps",
            },
            {
                "<leader>fo",
                "<cmd>Telescope oldfiles<CR>",
                desc = "Recent files",
            },
            {
                "<leader>fw",
                "<cmd>Telescope grep_string<CR>",
                desc = "Grep word under cursor",
            },
            {
                "<leader>fr",
                "<cmd>Telescope resume<CR>",
                desc = "Resume last search",
            },
            {
                "<leader>/",
                "<cmd>Telescope current_buffer_fuzzy_find<CR>",
                desc = "Search in buffer",
            },
            {
                "<leader>gs",
                "<cmd>Telescope git_status<CR>",
                desc = "Changed files (git status)",
            },
        },

        opts = {
            defaults = {
                layout_strategy = "horizontal",
                sorting_strategy = "ascending",

                -- Show filename before directory path
                path_display = { "filename_first" },

                layout_config = {
                    prompt_position = "top",
                    horizontal = {
                        preview_width = 0.45,
                        width = 0.95,
                    },
                },

                mappings = {
                    i = {
                        -- Close straight from insert mode, skipping normal mode.
                        ["<Esc>"] = "close",
                    },
                },
            },
        },

        config = function(_, opts)
            local telescope = require("telescope")

            telescope.setup(opts)

            -- The compiled fzf sorter: much faster than the Lua one on large
            -- file lists. Building it is not enough, it must be loaded.
            telescope.load_extension("fzf")
        end,
    },
}
