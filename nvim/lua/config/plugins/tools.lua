require("tmux").setup()

-- Yazi replaces netrw for opening directories
vim.g.loaded_netrwPlugin = 1
require("yazi").setup({
  open_for_directories = true,
})
