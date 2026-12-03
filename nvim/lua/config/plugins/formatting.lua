require("conform").setup({
  log_level = vim.log.levels.DEBUG,

  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "prettier" },
    javascriptreact = { "prettier" },
    typescript = { "prettier" },
    typescriptreact = { "prettier" },
    html = { "prettier" },
    json = { "prettier" },
    scss = { "prettier" },
    css = { "prettier" },
    yaml = { "prettier" },
    python = { "isort", "ruff_format" },
    bicep = { "bicep" },
  },

  formatters = {
    -- Black is fixed at 4 spaces, ruff format lets us use 2.
    ruff_format = {
      prepend_args = { "--config", "indent-width=2" },
    },
  },
})
