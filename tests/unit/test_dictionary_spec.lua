local dictionary = require("reparo.dictionary")

describe("reparo.dictionary", function()
  local tmp_dir
  local tmp_file

  before_each(function()
    tmp_dir = vim.fn.tempname()
    vim.fn.mkdir(tmp_dir, "p")
    tmp_file = tmp_dir .. "/cspell.json"
  end)

  after_each(function()
    vim.fn.delete(tmp_dir, "rf")
  end)

  describe("read_json()", function()
    it("returns nil for non-existent file", function()
      assert.is_nil(dictionary.read_json(tmp_dir .. "/missing.json"))
    end)

    it("parses a valid JSON file", function()
      local path = tmp_file
      vim.fn.writefile({ '{"words":["foo","bar"]}' }, path)
      local obj = dictionary.read_json(path)
      assert.is_not_nil(obj)
      assert.are.same({ "foo", "bar" }, obj.words)
    end)

    it("returns nil for malformed JSON", function()
      vim.fn.writefile({ "not json {{" }, tmp_file)
      assert.is_nil(dictionary.read_json(tmp_file))
    end)
  end)

  describe("write_json()", function()
    it("writes a table as JSON to file", function()
      dictionary.write_json(tmp_file, { words = { "hello", "world" } })
      local lines = vim.fn.readfile(tmp_file)
      local content = table.concat(lines, "\n")
      local obj = vim.json.decode(content)
      assert.are.same({ "hello", "world" }, obj.words)
    end)

    it("creates parent directories if needed", function()
      local nested = tmp_dir .. "/nested/dir/cspell.json"
      dictionary.write_json(nested, { words = {} })
      assert.equals(1, vim.fn.filereadable(nested))
    end)
  end)

  describe("find_project_path()", function()
    local orig_cwd

    before_each(function()
      orig_cwd = vim.fn.getcwd()
    end)

    after_each(function()
      vim.fn.chdir(orig_cwd)
    end)

    it("finds cspell.json in cwd", function()
      vim.fn.writefile({ "{}" }, tmp_dir .. "/cspell.json")
      vim.fn.chdir(tmp_dir)
      local path = dictionary.find_project_path()
      assert.equals(vim.fn.resolve(tmp_dir .. "/cspell.json"), vim.fn.resolve(path))
    end)

    it("finds .cspell.json in cwd", function()
      vim.fn.writefile({ "{}" }, tmp_dir .. "/.cspell.json")
      vim.fn.chdir(tmp_dir)
      local path = dictionary.find_project_path()
      assert.equals(vim.fn.resolve(tmp_dir .. "/.cspell.json"), vim.fn.resolve(path))
    end)

    it("walks up to parent directory to find config", function()
      vim.fn.writefile({ "{}" }, tmp_dir .. "/cspell.json")
      local child = tmp_dir .. "/subdir"
      vim.fn.mkdir(child, "p")
      vim.fn.chdir(child)
      local path = dictionary.find_project_path()
      assert.equals(vim.fn.resolve(tmp_dir .. "/cspell.json"), vim.fn.resolve(path))
    end)

    it("returns nil when no project config found", function()
      vim.fn.chdir("/tmp")
      local path = dictionary.find_project_path()
      assert.is_nil(path)
    end)

    it("finds .vscode/settings.json in cwd", function()
      vim.fn.mkdir(tmp_dir .. "/.vscode", "p")
      vim.fn.writefile({ '{"cSpell.words":[]}' }, tmp_dir .. "/.vscode/settings.json")
      vim.fn.chdir(tmp_dir)
      local path = dictionary.find_project_path()
      assert.equals(
        vim.fn.resolve(tmp_dir .. "/.vscode/settings.json"),
        vim.fn.resolve(path)
      )
    end)

    it("prefers cspell.json over .vscode/settings.json when both exist", function()
      vim.fn.mkdir(tmp_dir .. "/.vscode", "p")
      vim.fn.writefile({ '{"cSpell.words":[]}' }, tmp_dir .. "/.vscode/settings.json")
      vim.fn.writefile({ "{}" }, tmp_dir .. "/cspell.json")
      vim.fn.chdir(tmp_dir)
      local path = dictionary.find_project_path()
      assert.equals(
        vim.fn.resolve(tmp_dir .. "/cspell.json"),
        vim.fn.resolve(path)
      )
    end)
  end)

  describe("find_global_path()", function()
    it("returns a non-nil string", function()
      local path = dictionary.find_global_path()
      assert.is_not_nil(path)
      assert.is_true(type(path) == "string" and #path > 0)
    end)

    it("falls back to ~/.config/cspell/cspell.json when nothing else exists", function()
      local path = dictionary.find_global_path("/nonexistent/exclude.json")
      -- fallback is always ~/.config/cspell/cspell.json
      assert.equals(vim.fn.expand("~/.config/cspell/cspell.json"), path)
    end)

    it("never returns the excluded path", function()
      local exclude = vim.fn.expand("~") .. "/.config/nvim/cspell.json"
      local path = dictionary.find_global_path(exclude)
      assert.are_not.equal(exclude, path)
    end)
  end)

  describe("add_word() logic", function()
    it("adds a word to an existing words list", function()
      vim.fn.writefile({ '{"words":["existing"]}' }, tmp_file)
      dictionary._add_word_to_file(tmp_file, "newword")
      local obj = dictionary.read_json(tmp_file)
      assert.is_true(vim.tbl_contains(obj.words, "newword"))
      assert.is_true(vim.tbl_contains(obj.words, "existing"))
    end)

    it("creates words key if not present", function()
      vim.fn.writefile({ '{"version":"0.2"}' }, tmp_file)
      dictionary._add_word_to_file(tmp_file, "first")
      local obj = dictionary.read_json(tmp_file)
      assert.is_true(vim.tbl_contains(obj.words, "first"))
    end)

    it("creates file if it does not exist", function()
      local new_file = tmp_dir .. "/new_cspell.json"
      dictionary._add_word_to_file(new_file, "brand")
      local obj = dictionary.read_json(new_file)
      assert.is_true(vim.tbl_contains(obj.words, "brand"))
    end)

    it("uses cSpell.words key for .vscode/settings.json", function()
      local vscode_dir = tmp_dir .. "/.vscode"
      vim.fn.mkdir(vscode_dir, "p")
      local settings = vscode_dir .. "/settings.json"
      vim.fn.writefile({ '{"cSpell.words":["existing"]}' }, settings)
      dictionary._add_word_to_file(settings, "newword")
      local obj = dictionary.read_json(settings)
      assert.is_true(vim.tbl_contains(obj["cSpell.words"], "newword"))
      assert.is_true(vim.tbl_contains(obj["cSpell.words"], "existing"))
      -- should NOT have created a "words" key
      assert.is_nil(obj.words)
    end)

    it("creates cSpell.words key in settings.json if absent", function()
      local vscode_dir = tmp_dir .. "/.vscode"
      vim.fn.mkdir(vscode_dir, "p")
      local settings = vscode_dir .. "/settings.json"
      vim.fn.writefile({ '{"editor.fontSize":14}' }, settings)
      dictionary._add_word_to_file(settings, "hello")
      local obj = dictionary.read_json(settings)
      assert.is_true(vim.tbl_contains(obj["cSpell.words"], "hello"))
      -- other settings keys preserved
      assert.equals(14, obj["editor.fontSize"])
    end)

    it("stores words in case-insensitive alphabetical order", function()
      vim.fn.writefile({ '{"words":["zebra","Apple","mango"]}' }, tmp_file)
      dictionary._add_word_to_file(tmp_file, "banana")
      local obj = dictionary.read_json(tmp_file)
      assert.are.same({ "Apple", "banana", "mango", "zebra" }, obj.words)
    end)

    it("sorts mixed-case words correctly (Neogit alongside n-words)", function()
      vim.fn.writefile({ '{"words":["Startuptime","Neogit","apple"]}' }, tmp_file)
      dictionary._add_word_to_file(tmp_file, "ninja")
      local obj = dictionary.read_json(tmp_file)
      assert.are.same({ "apple", "Neogit", "ninja", "Startuptime" }, obj.words)
    end)

    it("does not duplicate an existing word", function()
      vim.fn.writefile({ '{"words":["dup"]}' }, tmp_file)
      dictionary._add_word_to_file(tmp_file, "dup")
      local obj = dictionary.read_json(tmp_file)
      local count = 0
      for _, w in ipairs(obj.words) do
        if w == "dup" then count = count + 1 end
      end
      assert.equals(1, count)
    end)
  end)

  describe("find_vscode_settings()", function()
    local orig_cwd

    before_each(function()
      orig_cwd = vim.fn.getcwd()
    end)

    after_each(function()
      vim.fn.chdir(orig_cwd)
    end)

    it("returns nil when no .vscode/settings.json exists", function()
      vim.fn.chdir("/tmp")
      local path = dictionary.find_vscode_settings()
      assert.is_nil(path)
    end)

    it("finds .vscode/settings.json in cwd", function()
      vim.fn.mkdir(tmp_dir .. "/.vscode", "p")
      vim.fn.writefile({ '{"cSpell.words":[]}' }, tmp_dir .. "/.vscode/settings.json")
      vim.fn.chdir(tmp_dir)
      local path = dictionary.find_vscode_settings()
      assert.equals(
        vim.fn.resolve(tmp_dir .. "/.vscode/settings.json"),
        vim.fn.resolve(path)
      )
    end)

    it("walks up to parent directory to find .vscode/settings.json", function()
      vim.fn.mkdir(tmp_dir .. "/.vscode", "p")
      vim.fn.writefile({ '{"cSpell.words":[]}' }, tmp_dir .. "/.vscode/settings.json")
      local child = tmp_dir .. "/subdir"
      vim.fn.mkdir(child, "p")
      vim.fn.chdir(child)
      local path = dictionary.find_vscode_settings()
      assert.equals(
        vim.fn.resolve(tmp_dir .. "/.vscode/settings.json"),
        vim.fn.resolve(path)
      )
    end)

    it("returns nil when cwd is home (stops before home boundary)", function()
      -- The walk-up loop stops before checking home itself.
      -- chdir to a fresh tmp_dir with NO .vscode/settings.json → should be nil.
      vim.fn.chdir(tmp_dir)
      local path = dictionary.find_vscode_settings()
      assert.is_nil(path)
    end)
  end)

  describe("ensure_imported()", function()
    local project_file
    local global_file

    before_each(function()
      project_file = tmp_dir .. "/project_cspell.json"
      global_file  = vim.fn.expand(tmp_dir .. "/global_cspell.json")
    end)

    it("is a no-op when project_path is nil", function()
      -- should not error
      dictionary.ensure_imported(nil, global_file)
    end)

    it("is a no-op when project_path equals global_path", function()
      vim.fn.writefile({ '{"words":[]}' }, project_file)
      dictionary.ensure_imported(project_file, project_file)
      local obj = dictionary.read_json(project_file)
      assert.is_nil(obj.import)
    end)

    it("adds import key when project config has none", function()
      vim.fn.writefile({ '{"words":[]}' }, project_file)
      dictionary.ensure_imported(project_file, global_file)
      local obj = dictionary.read_json(project_file)
      assert.is_not_nil(obj.import)
      assert.equals(1, #obj.import)
      assert.equals(global_file, obj.import[1])
    end)

    it("appends to existing import array without duplicating", function()
      local other = tmp_dir .. "/other.json"
      vim.fn.writefile(
        { ('{"import":["%s"]}'):format(other) },
        project_file
      )
      dictionary.ensure_imported(project_file, global_file)
      local obj = dictionary.read_json(project_file)
      assert.equals(2, #obj.import)
      assert.equals(other, obj.import[1])
      assert.equals(global_file, obj.import[2])
    end)

    it("is a no-op when global is already imported", function()
      vim.fn.writefile(
        { ('{"import":["%s"]}'):format(global_file) },
        project_file
      )
      dictionary.ensure_imported(project_file, global_file)
      local obj = dictionary.read_json(project_file)
      -- still only one entry
      assert.equals(1, #obj.import)
    end)

    it("uses absolute path (not tilde) in import", function()
      local tilde_global = "~/.config/cspell/cspell.json"
      local abs_global   = vim.fn.expand(tilde_global)
      vim.fn.writefile({ '{"words":[]}' }, project_file)
      dictionary.ensure_imported(project_file, tilde_global)
      local obj = dictionary.read_json(project_file)
      assert.is_not_nil(obj.import)
      assert.equals(abs_global, obj.import[1])
      -- must NOT contain tilde
      assert.is_nil(obj.import[1]:match("^~"))
    end)
  end)
end)
