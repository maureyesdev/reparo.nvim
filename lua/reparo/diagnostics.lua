-- Namespace, set, clear, get_at_cursor
local config = require("reparo.config")
local M = {}

M.ns = vim.api.nvim_create_namespace("reparo")

--- Convert reparo diagnostic tables → vim.diagnostic entries and publish them.
--- @param bufnr integer
--- @param diags table[]  from parser.parse()
function M.set(bufnr, diags)
  local cfg = config.get()
  local vim_diags = {}
  for _, d in ipairs(diags) do
    vim_diags[#vim_diags + 1] = {
      lnum     = d.lnum,
      col      = d.col,
      end_lnum = d.lnum,
      end_col  = d.end_col,
      severity = cfg.severity,
      message  = d.message,
      source   = d.source,
      user_data = { word = d.word },
    }
  end
  vim.diagnostic.set(M.ns, bufnr, vim_diags)
end

--- Clear all reparo diagnostics for a buffer.
--- @param bufnr integer
function M.clear(bufnr)
  vim.diagnostic.reset(M.ns, bufnr)
end

--- Return reparo diagnostics that overlap the cursor position.
--- @param bufnr integer
--- @return table[]
function M.get_at_cursor(bufnr)
  local cursor = vim.api.nvim_win_get_cursor(0)
  local row = cursor[1] - 1  -- 0-indexed
  local col = cursor[2]

  local all = vim.diagnostic.get(bufnr, { namespace = M.ns })
  local result = {}
  for _, d in ipairs(all) do
    if d.lnum == row and d.col <= col and col < d.end_col then
      result[#result + 1] = d
    end
  end
  return result
end

return M
