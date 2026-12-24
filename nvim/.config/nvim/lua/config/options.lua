local opt = vim.opt

opt.number = true

opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smartindent = true

opt.mouse = "a"

opt.clipboard = "unnamedplus"

-- Search ignores case, unless the pattern has an uppercase letter
-- (smartcase only works together with ignorecase).
opt.ignorecase = true
opt.smartcase = true

opt.splitbelow = true
opt.splitright = true

opt.signcolumn = "yes"

opt.cursorline = true

opt.termguicolors = true

-- Leaders here, the first file init.lua loads: a <leader> mapping takes the
-- leader set when it is created, so it must be set before any mapping.
vim.g.mapleader = ","
vim.g.maplocalleader = "\\"

vim.diagnostic.config({
    virtual_text = false,
    underline = true,
    severity_sort = true,
    float = {
        border = "rounded",
        source = true,
        wrap = true,
    },
})

-- Wait 500ms before triggering CursorHold
opt.updatetime = 500

-- Automatically show diagnostics under the cursor
vim.api.nvim_create_autocmd("CursorHold", {
    group = vim.api.nvim_create_augroup("DiagnosticFloat", { clear = true }),
    callback = function()
        -- Don't replace an open K popup (config/peek.lua, focus_id "peek").
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if vim.w[win].peek then
                return
            end
        end

        vim.diagnostic.open_float(nil, {
            focus = false,
            scope = "line",
        })
    end,
})
