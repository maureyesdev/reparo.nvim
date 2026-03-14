-- Pure function: cspell stdout → []reparo.Diagnostic
-- No Neovim job infra; fully testable in isolation.
local M = {}

-- cspell line format:
--   [stdin://][filename:]<line>:<col> - Unknown word (<word>)[rest]
local PATTERN = "(%d+):(%d+) %- Unknown word %(([^%)]+)%)"

--- Parse raw cspell stdout into a list of diagnostic tables.
--- @param stdout string|nil
--- @return table[]
function M.parse(stdout)
  if not stdout or stdout == "" then
    return {}
  end

  local diags = {}
  for line in stdout:gmatch("[^\n]+") do
    -- Strip CRLF
    line = line:gsub("\r$", "")

    local lnum_s, col_s, word = line:match(PATTERN)
    if lnum_s then
      local lnum = tonumber(lnum_s) - 1  -- convert to 0-indexed
      local col = tonumber(col_s) - 1    -- convert to 0-indexed
      local end_col = col + #word

      diags[#diags + 1] = {
        lnum    = lnum,
        col     = col,
        end_col = end_col,
        word    = word,
        message = "Unknown word (" .. word .. ")",
        source  = "cspell",
      }
    end
  end
  return diags
end

return M
