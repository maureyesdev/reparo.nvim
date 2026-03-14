-- :checkhealth reparo
local M = {}

function M.check()
  local h = vim.health

  h.start("reparo.nvim")

  -- Neovim version
  local ver = vim.version()
  if ver.major > 0 or ver.minor >= 9 then
    h.ok(("Neovim %d.%d.%d (≥ 0.9 required)"):format(ver.major, ver.minor, ver.patch))
  else
    h.error(("Neovim %d.%d.%d detected — reparo requires ≥ 0.9"):format(ver.major, ver.minor, ver.patch))
  end

  -- cspell binary
  local cfg = require("reparo.config").get()
  local cspell_path = cfg.cspell_path

  if vim.fn.executable(cspell_path) == 1 then
    -- Get version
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

  -- Config path
  if cfg.config_path then
    if vim.fn.filereadable(cfg.config_path) == 1 then
      h.ok(("Config: %s"):format(cfg.config_path))
    else
      h.warn(("Config path set but not readable: %s"):format(cfg.config_path))
    end
  else
    -- Check for auto-detected config
    local auto_configs = {
      "cspell.json", ".cspell.json", "cspell.config.json", ".cspell.config.json"
    }
    local found = false
    for _, name in ipairs(auto_configs) do
      local p = vim.fn.getcwd() .. "/" .. name
      if vim.fn.filereadable(p) == 1 then
        h.ok(("Auto-detected config: %s"):format(p))
        found = true
        break
      end
    end
    if not found then
      h.info("No cspell.json found in cwd — cspell will use built-in dictionaries")
    end
  end

  -- Locale
  h.info(("Locale: %s"):format(cfg.locale))

  -- jq (optional, for pretty JSON)
  if vim.fn.executable("jq") == 1 then
    h.ok("jq found — dictionary JSON will be pretty-printed")
  else
    h.info("jq not found — dictionary JSON will be compact (install jq for pretty-printing)")
  end
end

return M
