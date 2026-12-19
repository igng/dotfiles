return {
    { "lervag/vimtex" },
    {
        "lukas-reineke/indent-blankline.nvim",
        main = "ibl",
        opts = {},
    },
    {
        -- LSP progress in the corner: shows when clangd is still indexing,
        -- which is why go-to-definition can fail on a fresh large project.
        "j-hui/fidget.nvim",
        event = "LspAttach",
        opts = {},
    },
}
