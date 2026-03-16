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

--- Walk up from cwd to (but not including) home, looking for .vscode/settings.json.
--- @return string|nil
function M.find_vscode_settings()
  local home = vim.fn.expand("~")
  local dir  = vim.fn.getcwd()
  while dir ~= home and dir ~= "/" do
    local p = dir .. "/.vscode/settings.json"
    if vim.fn.filereadable(p) == 1 then
      return p
    end
    dir = vim.fn.fnamemodify(dir, ":h")
  end
end

--- Find the global cspell dictionary file.
--- Priority:
---   1. cfg.global_config (user-specified, default ~/.config/cspell/cspell.json)
---   2. ~/.cspell.json               — cspell's standard auto-loaded user config
---   3. ~/.config/nvim/cspell.json   — nvim-specific fallback
---   Fallback (none readable): cfg.global_config expanded (created on write)
--- @param exclude string|nil  skip this path (avoids returning the project path)
--- @return string
function M.find_global_path(exclude)
  local home = vim.fn.expand("~")
  local cfg_ok, cfg = pcall(require, "reparo.config")
  local primary = home .. "/.config/cspell/cspell.json"
  if cfg_ok then
    primary = vim.fn.expand(cfg.get().global_config)
  end
  local candidates = {
    primary,
    home .. "/.cspell.json",
    home .. "/.config/nvim/cspell.json",
  }
  for _, p in ipairs(candidates) do
    if vim.fn.filereadable(p) == 1 and p ~= exclude then
      return p
    end
  end
  return primary
end

--- Ensure that project_path imports global_path.
--- Writes an absolute path into the `import` array of the project config.
--- No-op when project_path is nil or equals global_path.
--- @param project_path string|nil
--- @param global_path  string
function M.ensure_imported(project_path, global_path)
  if not project_path or project_path == global_path then
    return
  end
  local abs_global = vim.fn.expand(global_path)
  local obj = M.read_json(project_path) or {}
  if type(obj.import) ~= "table" then
    obj.import = {}
  end
  for _, entry in ipairs(obj.import) do
    if vim.fn.expand(entry) == abs_global then
      return
    end
  end
  table.insert(obj.import, abs_global)
  M.write_json(project_path, obj)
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
--- Dynamically builds scope choices from what exists in the project:
---   VS Code (.vscode/settings.json), Project (cspell.json), Global (always).
--- Prompts the user only when more than one destination is available.
--- @param word string
function M.add_word(word)
  local vscode  = M.find_vscode_settings()
  -- find_project_path() may return settings.json as a fallback when no cspell.json
  -- exists; we want Project to mean a real cspell config, not the vscode file.
  local raw_project = M.find_project_path()
  local project = raw_project and not raw_project:match("settings%.json$") and raw_project or nil
  local global  = M.find_global_path(raw_project)

  local function write_and_recheck(path)
    M._add_word_to_file(path, word)
    vim.notify(('reparo: added "%s" to %s'):format(word, path), vim.log.levels.INFO)
    -- When writing to global, ensure project (cspell.json) imports it
    if path == global and project then
      M.ensure_imported(project, global)
    end
    local ok, engine = pcall(require, "reparo.engine")
    if ok then
      engine.run(vim.api.nvim_get_current_buf())
    end
  end

  -- Build the list of available scopes
  local choices = {}
  if vscode then
    choices[#choices + 1] = { label = "VS Code ", path = vscode  }
  end
  if project then
    choices[#choices + 1] = { label = "Project ", path = project }
  end
  choices[#choices + 1] = { label = "Global  ", path = global }

  -- Only one destination — no need to ask
  if #choices == 1 then
    write_and_recheck(global)
    return
  end

  local items = {}
  for _, c in ipairs(choices) do
    items[#items + 1] = ("%s%s"):format(c.label, c.path)
  end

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
