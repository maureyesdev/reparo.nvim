-- Guard: load once and only in Neovim >= 0.10
if vim.g.loaded_reparo then
  return
end
vim.g.loaded_reparo = true

if vim.fn.has("nvim-0.10") == 0 then
  vim.notify("reparo.nvim requires Neovim >= 0.10", vim.log.levels.ERROR)
  return
end

-- Register all :Reparo* user commands
require("reparo.commands").setup()
