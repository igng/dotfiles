-- A Telescope picker, loaded only when the key is pressed.
local function picker(name)
    return function()
        require("telescope.builtin")[name]()
    end
end

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(event)
        local function map(lhs, rhs, desc, extra)
            local opts = vim.tbl_extend("force", { buffer = event.buf, desc = desc }, extra or {})
            vim.keymap.set("n", lhs, rhs, opts)
        end

        map("gd", vim.lsp.buf.definition, "Go to definition")
        map("gD", vim.lsp.buf.declaration, "Go to declaration")
        map("gi", vim.lsp.buf.implementation, "Go to implementation")
        map("K", require("config.peek").open, "Hover, definition, last assignment")

        -- nowait: Neovim's own grr, grn, gra... start with gr, so without it
        -- gr waits 'timeoutlen' for a longer mapping before running.
        map("gr", picker("lsp_references"), "References", { nowait = true })

        map("<leader>rn", vim.lsp.buf.rename, "Rename")
        map("<leader>ca", vim.lsp.buf.code_action, "Code action")

        -- Navigating a large codebase.
        map("<leader>fs", picker("lsp_document_symbols"), "Symbols in file")
        map("<leader>fS", picker("lsp_dynamic_workspace_symbols"), "Symbols in project")
        map("<leader>ci", vim.lsp.buf.incoming_calls, "Who calls this")
        map("<leader>ct", function()
            vim.lsp.buf.typehierarchy("subtypes")
        end, "Derived classes")

        -- Inline parameter names and deduced types (auto, templates...).
        map("<leader>cI", function()
            local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf })
            vim.lsp.inlay_hint.enable(not enabled, { bufnr = event.buf })
        end, "Toggle inlay hints")

        local client = vim.lsp.get_client_by_id(event.data.client_id)

        if client and client.name == "clangd" then
            -- Command defined by nvim-lspconfig's clangd config.
            map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<CR>", "Switch header/source")
        end
    end,
})
