-- Code actions: fix (suggestion picker), add word, ignore inline, disable for file.
local M = {}

--- Parse `cspell suggest` output lines into a list of suggestion strings.
--- @param raw string
--- @return string[]
local function parse_suggestions(raw)
  local suggestions = {}
  for line in raw:gmatch("[^\n]+") do
    local word = line:match("^%s*%-%s+(.+)$") or line:match("^%s*(.-)%s*$")
    if word and word ~= "" then
      suggestions[#suggestions + 1] = word
    end
  end
  return suggestions
end

--- Replace the misspelled word at the given buffer position with a replacement.
--- @param bufnr integer
--- @param lnum integer   0-indexed line number
--- @param col integer    0-indexed column
--- @param word string    original misspelled word
--- @param replacement string
local function apply_replacement(bufnr, lnum, col, word, replacement)
  local line = vim.api.nvim_buf_get_lines(bufnr, lnum, lnum + 1, false)[1]
  if not line then return end
  if line:sub(col + 1, col + #word) ~= word then return end
  local new_line = line:sub(1, col) .. replacement .. line:sub(col + #word + 1)
  vim.api.nvim_buf_set_lines(bufnr, lnum, lnum + 1, false, { new_line })
end

--- Append `-- cspell:ignore <word>` to the current line.
--- @param bufnr integer
--- @param word string
function M.ignore_inline(bufnr, word)
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ""
  vim.api.nvim_buf_set_lines(bufnr, row, row + 1, false, {
    line .. "  -- cspell:ignore " .. word,
  })
end

--- Prepend `-- cspell:disable` as the first line of the buffer.
--- @param bufnr integer
function M.disable_for_file(bufnr)
  local first = vim.api.nvim_buf_get_lines(bufnr, 0, 1, false)[1] or ""
  if first:match("cspell:disable") then
    vim.notify("reparo: file already has cspell:disable", vim.log.levels.INFO)
    return
  end
  vim.api.nvim_buf_set_lines(bufnr, 0, 0, false, { "-- cspell:disable" })
  vim.notify("reparo: added cspell:disable to file", vim.log.levels.INFO)
end

--- Open the fix picker at the cursor position.
--- Shows spelling suggestions + dictionary/ignore actions.
--- @param bufnr integer|nil
function M.fix_at_cursor(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local cfg = require("reparo.config").get()

  -- Prefer diagnostic at cursor
  local at_cursor = require("reparo.diagnostics").get_at_cursor(bufnr)
  local word, lnum, col

  if #at_cursor > 0 then
    local d = at_cursor[1]
    word = (d.user_data and d.user_data.word) or d.message:match("%((.-)%)")
    lnum = d.lnum
    col = d.col
  else
    word = vim.fn.expand("<cword>")
    local cursor = vim.api.nvim_win_get_cursor(0)
    lnum = cursor[1] - 1
    col = cursor[2]
  end

  if not word or word == "" then
    vim.notify("reparo: no word at cursor", vim.log.levels.WARN)
    return
  end

  local cmd = {
    cfg.cspell_path,
    "suggest",
    word,
    "--num-suggestions", tostring(cfg.num_suggestions),
    "--no-color",
  }

  local chunks = {}
  vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    on_stdout = function(_, data, _)
      for _, chunk in ipairs(data) do
        if chunk ~= "" then chunks[#chunks + 1] = chunk end
      end
    end,
    on_exit = function()
      vim.schedule(function()
        local suggestions = parse_suggestions(table.concat(chunks, "\n"))
        local choices = {}
        for _, s in ipairs(suggestions) do
          choices[#choices + 1] = s
        end
        choices[#choices + 1] = "Add to workspace dictionary"
        choices[#choices + 1] = "Add to user dictionary"
        choices[#choices + 1] = "Ignore (inline)"
        choices[#choices + 1] = "Disable spell check for file"

        vim.ui.select(choices, {
          prompt = ('Suggestions for "%s":'):format(word),
        }, function(choice)
          if not choice then return end
          local dict = require("reparo.dictionary")
          if choice == "Add to workspace dictionary" then
            local project = dict.find_project_path()
            local global  = dict.find_global_path(project)
            dict._add_word_to_file(project or global, word)
            if project then dict.ensure_imported(project, global) end
            vim.notify(('reparo: added "%s" to workspace dictionary'):format(word))
            require("reparo.engine").run(bufnr)
          elseif choice == "Add to user dictionary" then
            local project = dict.find_project_path()
            local global  = dict.find_global_path(project)
            dict._add_word_to_file(global, word)
            dict.ensure_imported(project, global)
            vim.notify(('reparo: added "%s" to user dictionary'):format(word))
            require("reparo.engine").run(bufnr)
          elseif choice == "Ignore (inline)" then
            M.ignore_inline(bufnr, word)
          elseif choice == "Disable spell check for file" then
            M.disable_for_file(bufnr)
          else
            apply_replacement(bufnr, lnum, col, word, choice)
          end
        end)
      end)
    end,
  })
end

return M
