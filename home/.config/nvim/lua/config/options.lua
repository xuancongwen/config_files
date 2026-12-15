-- Options are automatically loaded before lazy.nvim startup.
require("config.remote_clipboard").setup()

-- Personal: keep LazyVim's relative line numbers and format-on-save
-- (Omarchy's stock config turns both off).
vim.opt.relativenumber = true
vim.g.autoformat = true
