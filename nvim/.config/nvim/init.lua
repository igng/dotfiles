-- First, before any mapping of ours: lets the cheat sheet (<leader>?) tell
-- Neovim's default mappings from ours.
require("config.cheatsheet").snapshot_defaults()

require("config.options")
require("config.keymaps")
require("config.lazy")
require("config.autocmds")
require("config.lsp")
require("config.commands")
require("config.git_blame_prefix")
