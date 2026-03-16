local M = {}

local DEFAULTS = {
  cspell_path = "cspell",
  debounce_ms = 300,
  severity = vim.diagnostic.severity.WARN,
  filetypes = {},
  filetypes_ignore = {
    "TelescopePrompt",
    "neo-tree",
    "NvimTree",
    "toggleterm",
    "help",
    "lazy",
    "mason",
    "noice",
    "notify",
    "checkhealth",
    "qf",
    "",
  },
  language = "en",
  global_config = "~/.config/cspell/cspell.json",
  min_word_length = 4,
  ignore_regexp = {},
  num_suggestions = 8,
  enabled = true,
  default_keymaps = true,
  keymaps = {
    fix = "<leader>ss",
    add_word = "<leader>sa",
    toggle = "<leader>st",
  },
}

local _cfg = vim.deepcopy(DEFAULTS)

function M.setup(opts)
  opts = opts or {}
  _cfg = vim.tbl_deep_extend("force", vim.deepcopy(DEFAULTS), opts)
end

function M.get()
  return _cfg
end

return M
