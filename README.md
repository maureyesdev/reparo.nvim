# reparo.nvim

A Neovim spell checker backed by the [cspell](https://cspell.org) CLI.
Inspired by the VS Code *Code Spell Checker* extension — same engine, native Neovim UX.

## Features

- **Code-aware** — understands camelCase, snake_case, and programmer jargon
- **Pattern filtering** — URLs, emails, and hex colors are masked before checking
- **Multi-language** — `en`, `en,es`, `en-GB`, and any locale cspell supports
- **Fix picker** — `vim.ui.select` with inline replacement, scope-aware "Add to dictionary"
- **Three-scope dictionaries** — global, project (`cspell.json`), and `.vscode/settings.json`
- **Dictionary packages** — install `@cspell/dict-*` packages via `:ReparoDictAdd`
- **Async + debounced** — non-blocking, 300 ms idle by default
- **Zero Lua dependencies** — only built-in Neovim APIs (≥ 0.10)

## Requirements

- Neovim ≥ 0.10
- `cspell` CLI — `npm install -g cspell`
- Node.js + npm (for dictionary package commands)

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

All options are optional — `setup({})` or `setup()` uses the defaults shown below.

```lua
require("reparo").setup({
  -- Path or name of the cspell binary
  cspell_path     = "cspell",

  -- Milliseconds to wait after last keystroke before running cspell
  debounce_ms     = 300,

  -- Diagnostic severity level for misspelled words
  severity        = vim.diagnostic.severity.WARN,

  -- Allowlist of filetypes to check; empty = all filetypes
  filetypes       = {},

  -- Filetypes that are never spell-checked
  filetypes_ignore = {
    "TelescopePrompt", "neo-tree", "NvimTree", "toggleterm",
    "help", "lazy", "mason", "noice", "notify", "checkhealth", "qf",
  },

  -- cspell locale; supports comma-separated values
  language        = "en",       -- e.g. "en" | "en,es" | "en-GB"

  -- Path to the user's global cspell dictionary JSON (created on first word add)
  global_config   = "~/.config/cspell/cspell.json",

  -- Words shorter than this are not flagged (set as minWordLength in cspell.json)
  min_word_length = 4,

  -- Lua patterns to mask before text is sent to cspell (same-length space replacement)
  ignore_regexp   = {},         -- e.g. { "JIRA%-%d+" }

  -- Maximum suggestions returned by `cspell suggest`
  num_suggestions = 8,

  -- Start spell checking automatically when setup() is called
  enabled         = true,

  -- Register the built-in keymaps below
  default_keymaps = true,

  keymaps = {
    fix      = "<leader>ss",   -- open fix/suggestion picker at cursor
    add_word = "<leader>sa",   -- add <cword> to dictionary
    toggle   = "<leader>st",   -- toggle spell checker on/off
  },
})
```

## Dictionary scopes

reparo resolves words across three layers, from narrowest to broadest:

| Scope | File | Who manages it |
|---|---|---|
| Project | `cspell.json` / `.cspell.json` in project root | reparo / you |
| VS Code | `.vscode/settings.json` → `cSpell.words` | VS Code / you |
| Global | `~/.config/cspell/cspell.json` (default) | reparo / you |

**Important:** the cspell CLI does not natively read `.vscode/settings.json`. reparo
bridges this automatically — it reads `cSpell.words` and `cSpell.ignoreWords` from that
file and injects them into a temporary config that is passed to cspell at runtime. The
temp file is deleted as soon as the check completes.

The behaviour per scenario:

| What exists in your project | What reparo does |
|---|---|
| Only `cspell.json` | cspell auto-discovers it — no extra work |
| Only `.vscode/settings.json` | reparo bridges words via temp config |
| Both files | reparo bridges vscode words **and** imports `cspell.json` so nothing is lost |
| Neither | cspell uses built-in dictionaries + your global config |

## Commands

### Core

| Command | Description |
|---|---|
| `:ReparoEnable` | Enable; run immediate check on current buffer |
| `:ReparoDisable` | Disable; clear all diagnostics |
| `:ReparoToggle` | Toggle spell checker |
| `:ReparoCheck` | Force immediate check (no debounce) |
| `:ReparoFix` | Open fix/suggestion picker at cursor |
| `:ReparoAddWord [word]` | Add word (or `<cword>`) to nearest `cspell.json` |
| `:ReparoIgnore` | Append `-- cspell:ignore <cword>` to current line |
| `:ReparoDisableFile` | Prepend `-- cspell:disable` to the current file |
| `:ReparoInfo` | Print current config |

### Dictionary packages

| Command | Description |
|---|---|
| `:ReparoDictAdd <pkg>` | Link a `@cspell/dict-*` package (e.g. `@cspell/dict-es-es`) |
| `:ReparoDictRemove <pkg>` | Unlink a dictionary package |
| `:ReparoDictList` | List all linked dictionary packages |

**Example — add Spanish dictionary:**
```
:ReparoDictAdd @cspell/dict-es-es
```
Then set `language = "en,es"` in your `setup()` call.

## Keymaps (defaults)

| Key | Action |
|---|---|
| `<leader>ss` | Fix/suggestion picker at cursor |
| `<leader>sa` | Add `<cword>` to dictionary |
| `<leader>st` | Toggle spell checker |

## Statusline

```lua
-- Returns a string like " reparo en" or " reparo en  3"
require("reparo").statusline()
```

Compatible with lualine, heirline, or any statusline that accepts a Lua function.

## Health check

```
:checkhealth reparo
```

Verifies Neovim version (≥ 0.10), cspell binary, Node.js, npm, global config path, and language.

## Development

```bash
make test-setup   # install plenary.nvim to /tmp
make test         # run all unit tests
make lint         # check formatting with stylua
```
