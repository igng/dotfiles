-- Group names come from the cheat sheet (<leader>?), so both list the same.
local spec = {}
for _, group in ipairs(require("config.cheatsheet").groups) do
    table.insert(spec, { "<leader>" .. group[1], group = group[2]:lower() })
end

return {
    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {
            spec = spec,
        },
    },
}
