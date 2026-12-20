local map = vim.keymap.set

-- Global
map("t", "<Esc>", [[<C-\><C-n>]])
map("n", "<Esc>", "<cmd>noh<CR><Esc>", { silent = true })

-- Every shortcut, grouped, in a float (lua/config/cheatsheet.lua).
map("n", "<leader>?", function()
    require("config.cheatsheet").open()
end, { desc = "Show all shortcuts" })
