-- Suggestion picker: cspell suggest → vim.ui.select → apply replacement
local config = require("reparo.config")
local diagnostics = require("reparo.diagnostics")
local dictionary = require("reparo.dictionary")

local M = {}

--- Parse `cspell suggest` output lines.
--- Output format:  "  - suggestion"  or  "word"
--- @param raw string
--- @return string[]
local function parse_suggestions(raw)
  local suggestions = {}
  for line in raw:gmatch("[^\n]+") do
    -- cspell suggest outputs lines like "  - word" or just "word"
    local word = line:match("^%s*%-%s+(.+)$") or line:match("^%s*(.-)%s*$")
    if word and word ~= "" then
      suggestions[#suggestions + 1] = word
    end
  end
  return suggestions
end

--- Replace the misspelled word at the given position with `replacement`.
--- @param bufnr integer
--- @param lnum integer 0-indexed
--- @param col integer 0-indexed
--- @param word string original word
--- @param replacement string
local function apply_replacement(bufnr, lnum, col, word, replacement)
  local line = vim.api.nvim_buf_get_lines(bufnr, lnum, lnum + 1, false)[1]
  if not line then return end
  -- Verify the word is still there at the expected position
  if line:sub(col + 1, col + #word) ~= word then
    return
  end
  local new_line = line:sub(1, col) .. replacement .. line:sub(col + #word + 1)
  vim.api.nvim_buf_set_lines(bufnr, lnum, lnum + 1, false, { new_line })
end

--- Run suggestion picker at cursor.
--- @param bufnr integer
function M.suggest_at_cursor(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local cfg = config.get()

  -- Get diagnostic at cursor (prefer reparo namespace)
  local at_cursor = diagnostics.get_at_cursor(bufnr)
  local word, lnum, col

  if #at_cursor > 0 then
    local d = at_cursor[1]
    word = (d.user_data and d.user_data.word) or d.message:match("%((.-)%)")
    lnum = d.lnum
    col  = d.col
  else
    -- Fallback to <cword>
    word = vim.fn.expand("<cword>")
    local cursor = vim.api.nvim_win_get_cursor(0)
    lnum = cursor[1] - 1
    col  = cursor[2]
  end

  if not word or word == "" then
    vim.notify("reparo: no word at cursor", vim.log.levels.WARN)
    return
  end

  -- Run cspell suggest asynchronously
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
        if chunk ~= "" then
          chunks[#chunks + 1] = chunk
        end
      end
    end,
    on_exit = function(_, _, _)
      vim.schedule(function()
        local raw = table.concat(chunks, "\n")
        local suggestions = parse_suggestions(raw)

        -- Build choices
        local choices = {}
        for _, s in ipairs(suggestions) do
          choices[#choices + 1] = s
        end
        choices[#choices + 1] = "Add to dictionary"
        choices[#choices + 1] = "Ignore (inline)"

        vim.ui.select(choices, {
          prompt = 'Suggestions for "' .. word .. '":',
        }, function(choice)
          if not choice then return end
          if choice == "Add to dictionary" then
            dictionary.add_word(word)
          elseif choice == "Ignore (inline)" then
            dictionary.ignore_word_inline(bufnr, word)
          else
            apply_replacement(bufnr, lnum, col, word, choice)
          end
        end)
      end)
    end,
  })
end

return M
