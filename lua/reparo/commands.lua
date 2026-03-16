-- All :Reparo* user commands.
-- Called once from plugin/reparo.lua after the version guard.
local M = {}

local function reparo()
  return require("reparo")
end

function M.setup()
  -- Core enable/disable/toggle
  vim.api.nvim_create_user_command("ReparoEnable", function()
    reparo().enable()
  end, { desc = "Enable reparo spell checker" })

  vim.api.nvim_create_user_command("ReparoDisable", function()
    reparo().disable()
  end, { desc = "Disable reparo spell checker" })

  vim.api.nvim_create_user_command("ReparoToggle", function()
    reparo().toggle()
  end, { desc = "Toggle reparo spell checker" })

  -- Buffer operations
  vim.api.nvim_create_user_command("ReparoCheck", function()
    reparo().check_buffer()
  end, { desc = "Force immediate spell check on current buffer" })

  vim.api.nvim_create_user_command("ReparoFix", function()
    reparo().fix()
  end, { desc = "Open fix/suggestion picker at cursor" })

  -- Dictionary word management
  vim.api.nvim_create_user_command("ReparoAddWord", function(args)
    local word = args.args ~= "" and args.args or nil
    reparo().add_word(word)
  end, {
    nargs = "?",
    desc  = "Add word (or <cword>) to nearest cspell dictionary",
  })

  vim.api.nvim_create_user_command("ReparoIgnore", function()
    local bufnr = vim.api.nvim_get_current_buf()
    local word   = vim.fn.expand("<cword>")
    require("reparo.actions").ignore_inline(bufnr, word)
  end, { desc = "Append cspell:ignore <cword> to current line" })

  vim.api.nvim_create_user_command("ReparoDisableFile", function()
    local bufnr = vim.api.nvim_get_current_buf()
    require("reparo.actions").disable_for_file(bufnr)
  end, { desc = "Add cspell:disable directive at top of file" })

  -- Info
  vim.api.nvim_create_user_command("ReparoInfo", function()
    local cfg = require("reparo.config").get()
    vim.notify(vim.inspect(cfg), vim.log.levels.INFO)
  end, { desc = "Print current reparo config" })

  -- Dictionary package management (wraps `cspell link`)
  vim.api.nvim_create_user_command("ReparoDictAdd", function(args)
    local pkg = args.args
    if pkg == "" then
      vim.notify("reparo: usage :ReparoDictAdd <@cspell/dict-pkg>", vim.log.levels.WARN)
      return
    end
    vim.notify(("reparo: installing %s…"):format(pkg), vim.log.levels.INFO)
    local cfg = require("reparo.config").get()
    vim.fn.jobstart({ cfg.cspell_path, "link", "add", pkg }, {
      on_exit = function(_, code)
        vim.schedule(function()
          if code == 0 then
            vim.notify(("reparo: %s linked — re-checking buffer"):format(pkg), vim.log.levels.INFO)
            require("reparo.engine").run(vim.api.nvim_get_current_buf())
          else
            vim.notify(("reparo: failed to link %s (exit %d)"):format(pkg, code), vim.log.levels.ERROR)
          end
        end)
      end,
    })
  end, {
    nargs = 1,
    desc  = "Install and link a cspell dictionary package (e.g. @cspell/dict-es-es)",
  })

  vim.api.nvim_create_user_command("ReparoDictRemove", function(args)
    local pkg = args.args
    if pkg == "" then
      vim.notify("reparo: usage :ReparoDictRemove <@cspell/dict-pkg>", vim.log.levels.WARN)
      return
    end
    local cfg = require("reparo.config").get()
    vim.fn.jobstart({ cfg.cspell_path, "link", "remove", pkg }, {
      on_exit = function(_, code)
        vim.schedule(function()
          if code == 0 then
            vim.notify(("reparo: %s removed"):format(pkg), vim.log.levels.INFO)
            require("reparo.engine").run(vim.api.nvim_get_current_buf())
          else
            vim.notify(("reparo: failed to remove %s (exit %d)"):format(pkg, code), vim.log.levels.ERROR)
          end
        end)
      end,
    })
  end, {
    nargs = 1,
    desc  = "Remove a linked cspell dictionary package",
  })

  vim.api.nvim_create_user_command("ReparoDictList", function()
    local cfg = require("reparo.config").get()
    local lines = {}
    vim.fn.jobstart({ cfg.cspell_path, "link", "list" }, {
      stdout_buffered = true,
      on_stdout = function(_, data)
        for _, l in ipairs(data) do
          if l ~= "" then lines[#lines + 1] = l end
        end
      end,
      on_exit = function()
        vim.schedule(function()
          if #lines == 0 then
            lines = { "(no linked dictionary packages)" }
          end
          -- Show in a scratch floating window
          local buf = vim.api.nvim_create_buf(false, true)
          vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
          vim.bo[buf].modifiable = false
          local width  = math.min(80, vim.o.columns - 4)
          local height = math.min(#lines + 2, 20)
          vim.api.nvim_open_win(buf, true, {
            relative = "editor",
            width    = width,
            height   = height,
            col      = math.floor((vim.o.columns - width) / 2),
            row      = math.floor((vim.o.lines - height) / 2),
            style    = "minimal",
            border   = "rounded",
            title    = " Linked cspell dictionaries ",
            title_pos = "center",
          })
          vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, nowait = true })
        end)
      end,
    })
  end, { desc = "List linked cspell dictionary packages" })
end

return M
