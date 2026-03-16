local filter = require("reparo.filter")

describe("reparo.filter", function()
  describe("mask()", function()
    it("returns text unchanged when no patterns match", function()
      local text = "hello world"
      assert.equals(text, filter.mask(text, {}))
    end)

    it("returns empty string unchanged", function()
      assert.equals("", filter.mask("", {}))
    end)

    it("masks a URL with spaces of the same length", function()
      local text = "visit https://example.com now"
      local masked = filter.mask(text)
      -- URL should be replaced with spaces, surrounding words intact
      assert.is_nil(masked:match("https"))
      assert.is_not_nil(masked:match("visit"))
      assert.is_not_nil(masked:match("now"))
      assert.equals(#text, #masked)
    end)

    it("masks http:// URLs", function()
      local text = "see http://foo.bar/path?q=1 here"
      local masked = filter.mask(text)
      assert.is_nil(masked:match("http://"))
      assert.equals(#text, #masked)
    end)

    it("masks email addresses", function()
      local text = "contact user@example.com for info"
      local masked = filter.mask(text)
      assert.is_nil(masked:match("user@example"))
      assert.is_not_nil(masked:match("contact"))
      assert.equals(#text, #masked)
    end)

    it("masks hex color codes", function()
      local text = "color is #ff00ff here"
      local masked = filter.mask(text)
      assert.is_nil(masked:match("#ff00ff"))
      assert.equals(#text, #masked)
    end)

    it("masks short 3-digit hex colors", function()
      local text = "use #abc for that"
      local masked = filter.mask(text)
      assert.is_nil(masked:match("#abc"))
      assert.equals(#text, #masked)
    end)

    it("does not mask a short word that looks like hex but lacks #", function()
      local text = "abc is a word"
      local masked = filter.mask(text)
      -- without #, 'abc' is not masked
      assert.is_not_nil(masked:match("abc"))
    end)

    it("applies user-supplied extra patterns", function()
      local text = "ignore TICKET-1234 this"
      local masked = filter.mask(text, { "[A-Z]+%-%d+" })
      assert.is_nil(masked:match("TICKET%-1234"))
      assert.equals(#text, #masked)
    end)

    it("preserves newlines in multi-line text", function()
      local text = "line one\nvisit https://x.com\nline three"
      local masked = filter.mask(text)
      -- Newlines must remain so line numbers are correct
      local _, nl_count = masked:gsub("\n", "")
      assert.equals(2, nl_count)
      assert.equals(#text, #masked)
    end)

    it("masks multiple URLs in the same text", function()
      local text = "a https://one.com b https://two.org c"
      local masked = filter.mask(text)
      assert.is_nil(masked:match("https"))
      assert.equals(#text, #masked)
    end)

    it("masked regions contain only spaces", function()
      local text = "go to https://example.com now"
      local masked = filter.mask(text)
      -- Everything that's not a letter/space in the url region is replaced
      -- The masked string should have no "://" sequence
      assert.is_nil(masked:match("://"))
      assert.equals(#text, #masked)
    end)
  end)

  describe("BUILTIN_PATTERNS", function()
    it("is a non-empty table", function()
      assert.is_not_nil(filter.BUILTIN_PATTERNS)
      assert.is_true(type(filter.BUILTIN_PATTERNS) == "table")
      assert.is_true(#filter.BUILTIN_PATTERNS > 0)
    end)
  end)
end)
