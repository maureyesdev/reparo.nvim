-- Public API: setup(), enable(), disable(), toggle(), suggest(), add_word(), check_buffer()
local M = {}

local _enabled = false
local _augroup = nil

--- Wire autocmds for spell checking.
local function create_autocmds()
  local debounce = require("reparo.debounce")
  local checker  = require("reparo.checker")
  local cfg      = require("reparo.config").get()

  _augroup = vim.api.nvim_create_augroup("reparo", { clear = true })

  vim.api.nvim_create_autocmd(
    { "TextChanged", "InsertLeave", "BufEnter", "BufWritePost" },
    {
      group    = _augroup,
      callback = function(args)
        local bufnr = args.buf
        debounce.debounce(
          "check_" .. bufnr,
          cfg.debounce_ms,
          function() checker.run(bufnr) end
        )
      end,
    }
  )

  -- Clear diagnostics when a buffer is deleted
  vim.api.nvim_create_autocmd("BufDelete", {
    group    = _augroup,
    callback = function(args)
      local bufnr = args.buf
      require("reparo.debounce").cancel("check_" .. bufnr)
      require("reparo.checker").abort(bufnr)
      require("reparo.diagnostics").clear(bufnr)
    end,
  })
end

--- Remove all reparo autocmds and clear diagnostics on all buffers.
local function destroy_autocmds()
  if _augroup then
    vim.api.nvim_del_augroup_by_id(_augroup)
    _augroup = nil
  end
  require("reparo.debounce").cancel_all()
  -- Clear diagnostics on all valid buffers
  local diags = require("reparo.diagnostics")
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(bufnr) then
      diags.clear(bufnr)
    end
  end
end

--- Set up keymaps if default_keymaps = true.
local function setup_keymaps()
  local cfg = require("reparo.config").get()
  if not cfg.default_keymaps then
    return
  end
  local km = cfg.keymaps
  local opts = { noremap = true, silent = true }

  vim.keymap.set("n", km.suggest, function()
    M.suggest()
  end, vim.tbl_extend("force", opts, { desc = "reparo: suggest correction" }))

  vim.keymap.set("n", km.add_word, function()
    local word = vim.fn.expand("<cword>")
    M.add_word(word)
  end, vim.tbl_extend("force", opts, { desc = "reparo: add word to dictionary" }))

  vim.keymap.set("n", km.toggle, function()
    M.toggle()
  end, vim.tbl_extend("force", opts, { desc = "reparo: toggle spell checker" }))
end

--- Configure reparo and optionally enable it.
--- @param opts table|nil
function M.setup(opts)
  require("reparo.config").setup(opts)
  local cfg = require("reparo.config").get()

  setup_keymaps()

  if cfg.enabled then
    M.enable()
  end
end

--- Enable spell checking.
function M.enable()
  if _enabled then return end
  _enabled = true
  create_autocmds()
  -- Run immediately on current buffer
  local bufnr = vim.api.nvim_get_current_buf()
  require("reparo.checker").run(bufnr)
end

--- Disable spell checking.
function M.disable()
  if not _enabled then return end
  _enabled = false
  destroy_autocmds()
end

--- Toggle spell checking.
function M.toggle()
  if _enabled then
    M.disable()
    vim.notify("reparo: disabled", vim.log.levels.INFO)
  else
    M.enable()
    vim.notify("reparo: enabled", vim.log.levels.INFO)
  end
end

--- Open suggestion picker at cursor.
function M.suggest()
  require("reparo.suggest").suggest_at_cursor(vim.api.nvim_get_current_buf())
end

--- Add a word to the nearest cspell dictionary.
--- @param word string|nil  defaults to <cword>
function M.add_word(word)
  word = word or vim.fn.expand("<cword>")
  if not word or word == "" then
    vim.notify("reparo: no word to add", vim.log.levels.WARN)
    return
  end
  require("reparo.dictionary").add_word(word)
end

--- Force immediate spell check on bufnr (no debounce).
--- @param bufnr integer|nil
function M.check_buffer(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  require("reparo.checker").run(bufnr)
end

--- Return whether reparo is currently enabled.
--- @return boolean
function M.is_enabled()
  return _enabled
end

return M
