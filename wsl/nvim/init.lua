-- Load the shared config with WSL-specific Python provider settings.
local source = debug.getinfo(1, "S").source:sub(2)
local shared = vim.fn.fnamemodify(vim.fn.resolve(source), ":h:h:h") .. "/nvim"

vim.g.python3_host_prog = vim.fn.expand("~/.venvs/nvim/bin/python")
vim.opt.runtimepath:prepend(shared)
dofile(shared .. "/init.lua")
