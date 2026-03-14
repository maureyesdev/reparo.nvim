-- Guard: only load once and only in Neovim ≥ 0.9
if vim.g.loaded_reparo then
  return
end
vim.g.loaded_reparo = true

-- Neovim version guard
if vim.fn.has("nvim-0.9") == 0 then
  vim.notify("reparo.nvim requires Neovim ≥ 0.9", vim.log.levels.ERROR)
  return
end

-- Lazy-require helper
local function reparo()
  return require("reparo")
end

vim.api.nvim_create_user_command("ReparoEnable", function()
  reparo().enable()
end, { desc = "Enable reparo spell checker" })

vim.api.nvim_create_user_command("ReparoDisable", function()
  reparo().disable()
end, { desc = "Disable reparo spell checker" })

vim.api.nvim_create_user_command("ReparoToggle", function()
  reparo().toggle()
end, { desc = "Toggle reparo spell checker" })

vim.api.nvim_create_user_command("ReparoCheck", function()
  reparo().check_buffer()
end, { desc = "Force immediate spell check on current buffer" })

vim.api.nvim_create_user_command("ReparoSuggest", function()
  reparo().suggest()
end, { desc = "Open suggestion picker at cursor" })

vim.api.nvim_create_user_command("ReparoAddWord", function(args)
  local word = args.args ~= "" and args.args or nil
  reparo().add_word(word)
end, {
  nargs = "?",
  desc  = "Add word (or <cword>) to nearest cspell.json",
})

vim.api.nvim_create_user_command("ReparoIgnore", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local word   = vim.fn.expand("<cword>")
  require("reparo.dictionary").ignore_word_inline(bufnr, word)
end, { desc = "Append cspell:ignore <cword> to current line" })

vim.api.nvim_create_user_command("ReparoInfo", function()
  local cfg = require("reparo.config").get()
  vim.notify(vim.inspect(cfg), vim.log.levels.INFO)
end, { desc = "Print current reparo config" })
