# reparo.nvim

A Neovim spell checker + corrector backed by the [cspell](https://cspell.org) CLI.
Mirrors the VS Code *Code Spell Checker* extension with multi-language support (English + Spanish)
and a smart suggestion picker — no LSP delegation required.

## Features

- **Code-aware** — understands camelCase, snake_case, URLs, and programmer jargon
- **Multi-language** — `en`, `en,es`, `en-GB`, and any locale cspell supports
- **Suggestion picker** — `vim.ui.select` with inline replacement
- **Dictionary management** — add words to project or global `cspell.json`
- **Inline ignore** — append `-- cspell:ignore <word>` to the current line
- **Async + debounced** — 300 ms idle, invisible in practice
- **Zero Lua dependencies** — only built-in Neovim APIs (≥ 0.9)

## Requirements

- Neovim ≥ 0.9
- `cspell` CLI: `npm install -g cspell`
- Spanish dictionary (optional): `npm install -g @cspell/dict-es-es`

## Installation

### lazy.nvim

```lua
{
  "maureyesdev/reparo.nvim",
  event = { "BufReadPost", "BufNewFile" },
  config = function()
    require("reparo").setup()
  end,
}
```

## Configuration

```lua
require("reparo").setup({
  cspell_path      = "cspell",          -- binary name or full path
  debounce_ms      = 300,
  severity         = vim.diagnostic.severity.WARN,
  filetypes        = {},                -- empty = all filetypes
  filetypes_ignore = {                  -- always skipped
    "TelescopePrompt", "neo-tree", "NvimTree", "toggleterm",
    "help", "lazy", "mason", "noice", "notify", "checkhealth", "qf", "",
  },
  locale           = "en",             -- "en" | "en,es" | "en-GB"
  config_path      = nil,              -- nil = cspell auto-detects
  num_suggestions  = 8,
  enabled          = true,
  default_keymaps  = true,
  keymaps = {
    suggest  = "<leader>ss",
    add_word = "<leader>sa",
    toggle   = "<leader>st",
  },
})
```

## Commands

| Command | Description |
|---|---|
| `:ReparoEnable` | Enable; immediate check of current buffer |
| `:ReparoDisable` | Disable; clear all diagnostics |
| `:ReparoToggle` | Toggle |
| `:ReparoCheck` | Force immediate check (no debounce) |
| `:ReparoSuggest` | Suggestion picker at cursor |
| `:ReparoAddWord [word]` | Add word (or `<cword>`) to nearest `cspell.json` |
| `:ReparoIgnore` | Append `-- cspell:ignore <word>` to current line |
| `:ReparoInfo` | Print current config |

## Keymaps (defaults)

| Key | Action |
|---|---|
| `<leader>ss` | Suggest correction at cursor |
| `<leader>sa` | Add `<cword>` to dictionary |
| `<leader>st` | Toggle spell checker |

## Health check

```
:checkhealth reparo
```

Verifies Neovim version, cspell binary, config file, and locale.

## Development

```bash
make test-setup   # install plenary.nvim to /tmp
make test         # run all unit tests
make lint         # check formatting with stylua
```
