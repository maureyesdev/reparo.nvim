-- Async cspell runner + pure output parser.
-- engine.parse(stdout) is a pure function, fully testable without job infrastructure.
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

-- Track in-flight job IDs per bufnr
local _jobs = {}

--- Abort any in-flight cspell job for bufnr.
--- @param bufnr integer
function M.abort(bufnr)
  local job_id = _jobs[bufnr]
  if job_id then
    pcall(vim.fn.jobstop, job_id)
    _jobs[bufnr] = nil
  end
end

--- Run cspell on the given buffer asynchronously.
--- Applies filter masking before sending to cspell.
--- @param bufnr integer
function M.run(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local cfg = require("reparo.config").get()

  -- Skip ignored filetypes
  local ft = vim.bo[bufnr].filetype
  if vim.tbl_contains(cfg.filetypes_ignore, ft) then
    return
  end
  -- If filetypes allowlist is set, only run on those
  if #cfg.filetypes > 0 and not vim.tbl_contains(cfg.filetypes, ft) then
    return
  end

  M.abort(bufnr)

  -- Get buffer content and apply filter masking
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local text = table.concat(lines, "\n")
  local filter = require("reparo.filter")
  text = filter.mask(text, cfg.ignore_regexp)

  -- Build filename hint for cspell (improves filetype/language detection)
  local filename = vim.api.nvim_buf_get_name(bufnr)
  if filename == "" then
    filename = "buffer.txt"
  end
  local stdin_path = "stdin://" .. filename

  local cmd = {
    cfg.cspell_path,
    "lint",
    "--no-progress",
    "--no-summary",
    "--locale", cfg.language,
    "--min-word-length", tostring(cfg.min_word_length),
    stdin_path,
  }

  local stdout_chunks = {}

  local job_id = vim.fn.jobstart(cmd, {
    stdin = "pipe",
    stdout_buffered = false,
    on_stdout = function(_, data, _)
      for _, chunk in ipairs(data) do
        if chunk ~= "" then
          stdout_chunks[#stdout_chunks + 1] = chunk
        end
      end
    end,
    on_exit = function(jid, _, _)
      if _jobs[bufnr] ~= jid then
        return  -- superseded by a newer job
      end
      _jobs[bufnr] = nil
      local raw = table.concat(stdout_chunks, "\n")
      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(bufnr) then
          return
        end
        local diags = M.parse(raw)
        require("reparo.diagnostics").set(bufnr, diags)
      end)
    end,
  })

  if job_id <= 0 then
    return  -- cspell not found or failed to start
  end

  _jobs[bufnr] = job_id
  vim.fn.chansend(job_id, text)
  vim.fn.chanclose(job_id, "stdin")
end

return M
