-- Async cspell job per buffer with stdin feeding and cancel management.
local config = require("reparo.config")
local parser = require("reparo.parser")
local diagnostics = require("reparo.diagnostics")

local M = {}

-- Track in-flight job IDs per bufnr
local _jobs = {}

--- Abort any in-flight cspell job for bufnr.
--- @param bufnr integer
local function abort(bufnr)
  local job_id = _jobs[bufnr]
  if job_id then
    pcall(vim.fn.jobstop, job_id)
    _jobs[bufnr] = nil
  end
end

--- Run cspell on the given buffer asynchronously.
--- @param bufnr integer
function M.run(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local cfg = config.get()

  -- Skip ignored filetypes
  local ft = vim.bo[bufnr].filetype
  if vim.tbl_contains(cfg.filetypes_ignore, ft) then
    return
  end
  -- If filetypes whitelist is set, only run on those
  if #cfg.filetypes > 0 and not vim.tbl_contains(cfg.filetypes, ft) then
    return
  end

  abort(bufnr)

  -- Get buffer content
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local text = table.concat(lines, "\n")

  -- Build filename hint for cspell (improves language detection)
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
    "--locale", cfg.locale,
    stdin_path,
  }
  if cfg.config_path then
    table.insert(cmd, "--config")
    table.insert(cmd, cfg.config_path)
  end

  local stdout_chunks = {}

  local job_id = vim.fn.jobstart(cmd, {
    stdin  = "pipe",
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
        return  -- superseded
      end
      _jobs[bufnr] = nil
      local raw = table.concat(stdout_chunks, "\n")
      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(bufnr) then
          return
        end
        local diags = parser.parse(raw)
        diagnostics.set(bufnr, diags)
      end)
    end,
  })

  if job_id <= 0 then
    -- cspell not found or failed to start
    return
  end

  _jobs[bufnr] = job_id

  -- Feed buffer content via stdin then close
  vim.fn.chansend(job_id, text)
  vim.fn.chanclose(job_id, "stdin")
end

--- Abort the job for a specific buffer (called on disable/buffer close).
--- @param bufnr integer
function M.abort(bufnr)
  abort(bufnr)
end

return M
