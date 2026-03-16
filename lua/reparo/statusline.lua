-- Statusline component: "reparo [locale] [N errors]"
-- Usage: require("reparo.statusline").get()
local M = {}

local ICON_OK  = ""   -- nerd font checkmark
local ICON_ERR = ""   -- nerd font warning
local ICON_OFF = ""   -- nerd font pause

--- Return a statusline string for the current buffer.
--- Format when enabled + no errors:  " reparo en"
--- Format when enabled + errors:     " reparo en  3"
--- Format when disabled:             " reparo"
--- Falls back gracefully when reparo is not set up.
--- @param bufnr integer|nil  defaults to current buffer
--- @return string
function M.get(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()

  local ok, reparo = pcall(require, "reparo")
  if not ok then
    return ICON_OFF .. " reparo"
  end

  if not reparo.is_enabled() then
    return ICON_OFF .. " reparo"
  end

  local cfg = require("reparo.config").get()
  local lang = cfg.language or "en"

  local ns = require("reparo.diagnostics").ns
  local diags = vim.diagnostic.get(bufnr, { namespace = ns })
  local count = #diags

  if count == 0 then
    return ICON_OK .. " reparo " .. lang
  else
    return ICON_ERR .. " reparo " .. lang .. "  " .. count
  end
end

return M
