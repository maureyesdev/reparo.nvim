local M = {}

---@class reparo.Keymaps
---@field fix string Keymap for the fix/suggestion picker (default: "<leader>ss")
---@field add_word string Keymap for adding <cword> to dictionary (default: "<leader>sa")
---@field toggle string Keymap for toggling spell checking on/off (default: "<leader>st")

---@class reparo.Config
---@field cspell_path string Path or name of the cspell binary (default: "cspell")
---@field debounce_ms integer Milliseconds to wait after the last keystroke before running cspell (default: 300)
---@field severity integer vim.diagnostic.severity level used for spell diagnostics (default: WARN)
---@field filetypes string[] Allowlist of filetypes to check; empty table means all filetypes (default: {})
---@field filetypes_ignore string[] Filetypes that are never spell-checked, e.g. UI buffers (default: common UI ft list)
---@field language string cspell locale passed as --locale; supports comma-separated values e.g. "en,es" (default: "en")
---@field global_config string Path to the user's global cspell dictionary JSON file (default: "~/.config/cspell/cspell.json")
---@field min_word_length integer Words shorter than this are not flagged; written to cspell.json as minWordLength (default: 4)
---@field ignore_regexp string[] Lua patterns masked with spaces before text is sent to cspell (default: {})
---@field num_suggestions integer Maximum number of suggestions returned by `cspell suggest` (default: 8)
---@field enabled boolean Whether to start spell checking automatically on setup() (default: true)
---@field default_keymaps boolean Whether to register the built-in keymaps on setup() (default: true)
---@field keymaps reparo.Keymaps Keymap strings for the three built-in bindings

---@type reparo.Config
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

---@type reparo.Config
local _cfg = vim.deepcopy(DEFAULTS)

---Merge user options over the defaults and store the result.
---@param opts reparo.Config|nil
function M.setup(opts)
  opts = opts or {}
  _cfg = vim.tbl_deep_extend("force", vim.deepcopy(DEFAULTS), opts)
end

---Return the active configuration.
---@return reparo.Config
function M.get()
  return _cfg
end

return M
