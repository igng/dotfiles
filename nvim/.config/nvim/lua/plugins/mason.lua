return {
    {
        "mason-org/mason.nvim",
        opts = {
            -- Mason's bin directory goes at the end of nvim's PATH: a tool
            -- installed on the system (e.g. clangd from the distro's LLVM,
            -- matching its clang-format and clang-tidy) wins, and Mason's
            -- copy is the fallback where the system has none (devcontainer).
            PATH = "append",
        },
    },

    {
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        dependencies = {
            "mason-org/mason.nvim",
        },

        opts = {
            ensure_installed = {
                "clangd",
                "lua-language-server",
            },
        },
    },
}
