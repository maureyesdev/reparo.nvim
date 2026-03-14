-- Read/write cspell.json, add_word(), ignore_word_inline()
local M = {}

--- Read and decode a JSON file. Returns nil on any error.
--- @param path string
--- @return table|nil
function M.read_json(path)
  if vim.fn.filereadable(path) == 0 then
    return nil
  end
  local lines = vim.fn.readfile(path)
  if not lines or #lines == 0 then
    return nil
  end
  local content = table.concat(lines, "\n")
  local ok, obj = pcall(vim.json.decode, content)
  if not ok or type(obj) ~= "table" then
    return nil
  end
  return obj
end

--- Encode and write a table as JSON. Creates parent directories as needed.
--- @param path string
--- @param obj table
function M.write_json(path, obj)
  local dir = vim.fn.fnamemodify(path, ":h")
  if vim.fn.isdirectory(dir) == 0 then
    vim.fn.mkdir(dir, "p")
  end
  local encoded = vim.json.encode(obj)
  -- Pretty-print if jq is available
  if vim.fn.executable("jq") == 1 then
    local handle = io.popen("echo " .. vim.fn.shellescape(encoded) .. " | jq .", "r")
    if handle then
      local pretty = handle:read("*a")
      handle:close()
      if pretty and pretty ~= "" then
        encoded = pretty
      end
    end
  end
  vim.fn.writefile(vim.split(encoded, "\n"), path)
end

local CONFIG_NAMES = {
  "cspell.json",
  ".cspell.json",
  "cspell.config.json",
  "cspell.config.yaml",
  "cspell.config.yml",
}

--- Return the JSON key that holds the words list for a given config file.
--- @param path string
--- @return string
local function get_words_key(path)
  if path:match("settings%.json$") then
    return "cSpell.words"
  end
  return "words"
end

--- Find a project-level cspell config by walking up from cwd to home.
--- Returns nil if none found.
--- @return string|nil
function M.find_project_path()
  -- Explicit config_path from reparo setup always wins
  local cfg_ok, cfg = pcall(require, "reparo.config")
  if cfg_ok and cfg.get().config_path then
    return cfg.get().config_path
  end

  local home = vim.fn.expand("~")
  local dir = vim.fn.getcwd()
  while true do
    -- Standard cspell config names take priority
    for _, name in ipairs(CONFIG_NAMES) do
      local p = dir .. "/" .. name
      if vim.fn.filereadable(p) == 1 then
        if dir == home then return nil end
        return p
      end
    end
    -- .vscode/settings.json as fallback (VS Code project config)
    local vscode = dir .. "/.vscode/settings.json"
    if vim.fn.filereadable(vscode) == 1 then
      if dir ~= home then return vscode end
    end
    if dir == home or dir == "/" then break end
    dir = vim.fn.fnamemodify(dir, ":h")
  end
  return nil
end

--- Find the global cspell config (well-known locations, or fallback path).
--- @param exclude string|nil  skip this path (avoids returning the same file as project)
--- @return string
function M.find_global_path(exclude)
  local home = vim.fn.expand("~")
  local candidates = {
    home .. "/.config/nvim/cspell.json",
    home .. "/.config/cspell/cspell.json",
    home .. "/.cspell.json",
  }
  for _, p in ipairs(candidates) do
    if vim.fn.filereadable(p) == 1 and p ~= exclude then
      return p
    end
  end
  return home .. "/.config/cspell/cspell.json"
end

--- Internal: add word to a specific JSON file (used for tests + add_word).
--- @param path string
--- @param word string
function M._add_word_to_file(path, word)
  local obj = M.read_json(path) or {}
  local key = get_words_key(path)
  if type(obj[key]) ~= "table" then
    obj[key] = {}
  end
  -- Dedup
  for _, w in ipairs(obj[key]) do
    if w == word then return end
  end
  table.insert(obj[key], word)
  table.sort(obj[key], function(a, b) return a:lower() < b:lower() end)
  M.write_json(path, obj)
end

--- Add a word to a cspell dictionary and trigger a re-check.
--- If a project config exists alongside a global one, prompt the user to pick.
--- @param word string
function M.add_word(word)
  local project = M.find_project_path()
  local global  = M.find_global_path(project)

  local function write_and_recheck(path)
    M._add_word_to_file(path, word)
    vim.notify(('reparo: added "%s" to %s'):format(word, path), vim.log.levels.INFO)
    local ok, checker = pcall(require, "reparo.checker")
    if ok then
      checker.run(vim.api.nvim_get_current_buf())
    end
  end

  if not project or project == global then
    -- Only one destination — no need to ask
    write_and_recheck(global)
    return
  end

  -- Both exist — let the user choose
  local choices = {
    { label = "Project", path = project },
    { label = "Global",  path = global  },
  }
  local items = {
    ("Project  %s"):format(project),
    ("Global   %s"):format(global),
  }
  vim.ui.select(items, {
    prompt = ('Add "%s" to:'):format(word),
  }, function(_, idx)
    if not idx then return end
    write_and_recheck(choices[idx].path)
  end)
end

--- Append `-- cspell:ignore <word>` to the current line.
--- @param bufnr integer
--- @param word string
function M.ignore_word_inline(bufnr, word)
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ""
  local new_line = line .. "  -- cspell:ignore " .. word
  vim.api.nvim_buf_set_lines(bufnr, row, row + 1, false, { new_line })
end

return M
