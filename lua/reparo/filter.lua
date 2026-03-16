-- Pure text masking: replaces matched regions with spaces to suppress cspell false positives.
-- Positions are preserved (replacements are same-length) so cspell col numbers stay valid.
local M = {}

-- Built-in Lua patterns to mask before spell-checking.
-- Each match is replaced with spaces of the same byte-length.
M.BUILTIN_PATTERNS = {
  -- URLs: http:// or https:// followed by non-whitespace
  "https?://[^%s]+",
  -- Email addresses
  "[%w%.%+%-]+@[%w%.%-]+%.[%a][%a]+",
  -- Hex color codes (#rgb, #rrggbb, #rrggbbaa)
  "#[%x][%x][%x]+",
}

--- Replace all occurrences of pattern in text with spaces of the same length.
--- @param text string
--- @param pattern string  Lua pattern
--- @return string
local function mask_pattern(text, pattern)
  return (text:gsub(pattern, function(m)
    return string.rep(" ", #m)
  end))
end

--- Mask built-in patterns plus any user-supplied extra patterns.
--- @param text string
--- @param extra_patterns string[]|nil  additional Lua patterns to mask
--- @return string
function M.mask(text, extra_patterns)
  if not text or text == "" then
    return text or ""
  end
  local result = text
  for _, p in ipairs(M.BUILTIN_PATTERNS) do
    result = mask_pattern(result, p)
  end
  if extra_patterns then
    for _, p in ipairs(extra_patterns) do
      result = mask_pattern(result, p)
    end
  end
  return result
end

return M
