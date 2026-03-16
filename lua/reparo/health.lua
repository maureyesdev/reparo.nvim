-- :checkhealth reparo
local M = {}

function M.check()
  local h = vim.health

  h.start("reparo.nvim")

  -- Neovim version (>= 0.10 required)
  local ver = vim.version()
  if ver.major > 0 or ver.minor >= 10 then
    h.ok(("Neovim %d.%d.%d (>= 0.10 required)"):format(ver.major, ver.minor, ver.patch))
  else
    h.error(("Neovim %d.%d.%d detected — reparo requires >= 0.10"):format(ver.major, ver.minor, ver.patch))
  end

  -- cspell binary
  local cfg = require("reparo.config").get()
  local cspell_path = cfg.cspell_path

  if vim.fn.executable(cspell_path) == 1 then
    local result = vim.fn.system({ cspell_path, "--version" })
    local version = result:match("([%d%.]+)")
    if version then
      h.ok(("cspell found: %s (version %s)"):format(cspell_path, version))
    else
      h.ok(("cspell found: %s"):format(cspell_path))
    end
  else
    h.error(
      ("cspell not found at %q"):format(cspell_path),
      "Install with: npm install -g cspell"
    )
  end

  -- Node.js (required to run cspell and install dict packages)
  if vim.fn.executable("node") == 1 then
    local node_ver = vim.fn.system({ "node", "--version" }):gsub("%s+$", "")
    h.ok(("node found: %s"):format(node_ver))
  else
    h.warn("node not found — required for cspell and dictionary package installation")
  end

  -- npm (required for :ReparoDictAdd)
  if vim.fn.executable("npm") == 1 then
    local npm_ver = vim.fn.system({ "npm", "--version" }):gsub("%s+$", "")
    h.ok(("npm found: %s (needed for :ReparoDictAdd)"):format(npm_ver))
  else
    h.warn("npm not found — :ReparoDictAdd will not work without npm")
  end

  -- Global config path
  local global_cfg = vim.fn.expand(cfg.global_config)
  if vim.fn.filereadable(global_cfg) == 1 then
    h.ok(("Global config: %s"):format(global_cfg))
  else
    h.info(("Global config not yet created: %s"):format(global_cfg))
  end

  -- Project-level config (auto-discovered)
  local auto_configs = { "cspell.json", ".cspell.json", "cspell.config.json" }
  local found_project = false
  for _, name in ipairs(auto_configs) do
    local p = vim.fn.getcwd() .. "/" .. name
    if vim.fn.filereadable(p) == 1 then
      h.ok(("Project config: %s"):format(p))
      found_project = true
      break
    end
  end
  if not found_project then
    h.info("No project cspell.json in cwd — cspell uses built-in dictionaries")
  end

  -- Language / locale
  h.info(("Language: %s"):format(cfg.language))

  -- jq (optional, for pretty-printing JSON)
  if vim.fn.executable("jq") == 1 then
    h.ok("jq found — dictionary JSON will be pretty-printed")
  else
    h.info("jq not found — dictionary JSON will be compact (install jq for pretty-printing)")
  end
end

return M
