local parser = require("reparo.parser")

describe("reparo.parser", function()
  describe("parse()", function()
    it("returns empty table for empty input", function()
      assert.are.same({}, parser.parse(""))
    end)

    it("returns empty table for nil input", function()
      assert.are.same({}, parser.parse(nil))
    end)

    it("returns empty table for input with no Unknown word lines", function()
      local raw = "Loaded configuration from cspell.json\nChecking 1 file\n"
      assert.are.same({}, parser.parse(raw))
    end)

    it("parses basic stdin:// prefixed output without fix", function()
      local raw = "stdin://file.lua:2:6 - Unknown word (wrold)\n"
      local diags = parser.parse(raw)
      assert.equals(1, #diags)
      local d = diags[1]
      assert.equals(1, d.lnum)       -- 0-indexed: line 2 → 1
      assert.equals(5, d.col)        -- 0-indexed: col 6 → 5
      assert.equals("wrold", d.word)
      assert.is_nil(d.fix)
    end)

    it("parses output with fix suggestion", function()
      local raw = "stdin://file.lua:1:14 - Unknown word (helo) - Suggestions: [hello, help, held]\n"
      local diags = parser.parse(raw)
      assert.equals(1, #diags)
      assert.equals("helo", diags[1].word)
    end)

    it("parses plain filename prefixed output", function()
      local raw = "file.lua:3:10 - Unknown word (teh)\n"
      local diags = parser.parse(raw)
      assert.equals(1, #diags)
      assert.equals(2, diags[1].lnum)   -- line 3 → 0-indexed 2
      assert.equals(9, diags[1].col)    -- col 10 → 0-indexed 9
      assert.equals("teh", diags[1].word)
    end)

    it("computes end_col as col + word length", function()
      local raw = "stdin://f.lua:1:5 - Unknown word (hello)\n"
      local d = parser.parse(raw)[1]
      assert.equals(4, d.col)           -- col 5 → 0-indexed 4
      assert.equals(9, d.end_col)       -- 4 + len("hello") = 9
    end)

    it("sets message to 'Unknown word (word)'", function()
      local raw = "stdin://f.lua:1:1 - Unknown word (xyz)\n"
      local d = parser.parse(raw)[1]
      assert.equals("Unknown word (xyz)", d.message)
    end)

    it("sets source to 'cspell'", function()
      local raw = "stdin://f.lua:1:1 - Unknown word (xyz)\n"
      local d = parser.parse(raw)[1]
      assert.equals("cspell", d.source)
    end)

    it("parses multiple lines producing multiple diagnostics", function()
      local raw = table.concat({
        "stdin://buf.lua:1:5 - Unknown word (wrold)",
        "stdin://buf.lua:4:12 - Unknown word (speling)",
        "stdin://buf.lua:10:3 - Unknown word (teh)",
      }, "\n") .. "\n"
      local diags = parser.parse(raw)
      assert.equals(3, #diags)
      assert.equals("wrold", diags[1].word)
      assert.equals("speling", diags[2].word)
      assert.equals("teh", diags[3].word)
    end)

    it("ignores non-diagnostic lines mixed in output", function()
      local raw = table.concat({
        "CSpell: Loaded configuration from cspell.json",
        "stdin://buf.lua:2:7 - Unknown word (errror)",
        "CSpell: 1 file checked. 1 error(s) found.",
      }, "\n") .. "\n"
      local diags = parser.parse(raw)
      assert.equals(1, #diags)
      assert.equals("errror", diags[1].word)
    end)

    it("handles Windows-style CRLF line endings", function()
      local raw = "stdin://f.lua:1:1 - Unknown word (crfl)\r\n"
      local diags = parser.parse(raw)
      assert.equals(1, #diags)
      assert.equals("crfl", diags[1].word)
    end)

    it("handles word with hyphen", function()
      local raw = "stdin://f.lua:1:1 - Unknown word (mis-speled)\n"
      local diags = parser.parse(raw)
      assert.equals(1, #diags)
      assert.equals("mis-speled", diags[1].word)
    end)
  end)
end)
