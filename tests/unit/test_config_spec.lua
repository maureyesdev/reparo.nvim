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

    it("has locale = 'en'", function()
      assert.equals("en", config.get().locale)
    end)

    it("has config_path = nil", function()
      assert.is_nil(config.get().config_path)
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

    it("has keymaps table with suggest/add_word/toggle", function()
      local km = config.get().keymaps
      assert.equals("<leader>ss", km.suggest)
      assert.equals("<leader>sa", km.add_word)
      assert.equals("<leader>st", km.toggle)
    end)
  end)

  describe("setup(opts)", function()
    it("merges user opts over defaults", function()
      config.setup({ debounce_ms = 500, locale = "en,es" })
      assert.equals(500, config.get().debounce_ms)
      assert.equals("en,es", config.get().locale)
    end)

    it("preserves defaults for unspecified fields", function()
      config.setup({ locale = "en-GB" })
      assert.equals("cspell", config.get().cspell_path)
      assert.equals(300, config.get().debounce_ms)
    end)

    it("merges nested keymaps table", function()
      config.setup({ keymaps = { suggest = "<leader>cs" } })
      assert.equals("<leader>cs", config.get().keymaps.suggest)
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
  end)
end)
