local config = require("reparo.config")

describe("reparo.config", function()
  before_each(function()
    -- Reset to defaults before each test
    config.setup({})
  end)

  describe("defaults", function()
    it("has cspell_path = 'cspell'", function()
      assert.equals("cspell", config.get().cspell_path)
    end)

    it("has debounce_ms = 300", function()
      assert.equals(300, config.get().debounce_ms)
    end)

    it("has severity = vim.diagnostic.severity.WARN", function()
      assert.equals(vim.diagnostic.severity.WARN, config.get().severity)
    end)

    it("has empty filetypes (= all)", function()
      assert.are.same({}, config.get().filetypes)
    end)

    it("has filetypes_ignore with common UI buffers", function()
      local ignore = config.get().filetypes_ignore
      assert.is_true(vim.tbl_contains(ignore, "TelescopePrompt"))
      assert.is_true(vim.tbl_contains(ignore, "help"))
      assert.is_true(vim.tbl_contains(ignore, "lazy"))
    end)

    it("has language = 'en'", function()
      assert.equals("en", config.get().language)
    end)

    it("has global_config = '~/.config/cspell/cspell.json'", function()
      assert.equals("~/.config/cspell/cspell.json", config.get().global_config)
    end)

    it("has min_word_length = 4", function()
      assert.equals(4, config.get().min_word_length)
    end)

    it("has ignore_regexp as empty table", function()
      assert.are.same({}, config.get().ignore_regexp)
    end)

    it("has num_suggestions = 8", function()
      assert.equals(8, config.get().num_suggestions)
    end)

    it("has enabled = true", function()
      assert.is_true(config.get().enabled)
    end)

    it("has default_keymaps = true", function()
      assert.is_true(config.get().default_keymaps)
    end)

    it("has keymaps table with fix/add_word/toggle", function()
      local km = config.get().keymaps
      assert.equals("<leader>ss", km.fix)
      assert.equals("<leader>sa", km.add_word)
      assert.equals("<leader>st", km.toggle)
    end)
  end)

  describe("setup(opts)", function()
    it("merges user opts over defaults", function()
      config.setup({ debounce_ms = 500, language = "en,es" })
      assert.equals(500, config.get().debounce_ms)
      assert.equals("en,es", config.get().language)
    end)

    it("preserves defaults for unspecified fields", function()
      config.setup({ language = "en-GB" })
      assert.equals("cspell", config.get().cspell_path)
      assert.equals(300, config.get().debounce_ms)
    end)

    it("merges nested keymaps table", function()
      config.setup({ keymaps = { fix = "<leader>cs" } })
      assert.equals("<leader>cs", config.get().keymaps.fix)
      assert.equals("<leader>sa", config.get().keymaps.add_word)
    end)

    it("allows filetypes override", function()
      config.setup({ filetypes = { "lua", "markdown" } })
      assert.are.same({ "lua", "markdown" }, config.get().filetypes)
    end)

    it("allows enabled = false", function()
      config.setup({ enabled = false })
      assert.is_false(config.get().enabled)
    end)

    it("allows min_word_length override", function()
      config.setup({ min_word_length = 3 })
      assert.equals(3, config.get().min_word_length)
    end)

    it("allows ignore_regexp list", function()
      local patterns = { "https?://[^\\s]+" }
      config.setup({ ignore_regexp = patterns })
      assert.are.same(patterns, config.get().ignore_regexp)
    end)

    it("allows global_config override", function()
      config.setup({ global_config = "/custom/path/cspell.json" })
      assert.equals("/custom/path/cspell.json", config.get().global_config)
    end)
  end)
end)
