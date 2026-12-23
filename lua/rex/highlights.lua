local function blend(bg, fg, weight)
  local function channel(i)
    local a = tonumber(bg:sub(i, i + 1), 16)
    local b = tonumber(fg:sub(i, i + 1), 16)
    return math.floor(a + (b - a) * weight + 0.5)
  end
  return string.format("#%02x%02x%02x", channel(2), channel(4), channel(6))
end

return function(source)
  local fg, bg = source.foreground, source.background
  local _, red, green, yellow, blue, purple, cyan = unpack(source.ansi)
  local subtle = blend(bg, fg, 0.07)
  local raised = blend(bg, fg, 0.14)
  local border = blend(bg, fg, 0.32)
  local muted = blend(bg, fg, 0.65)
  local groups = {
    Normal = { fg = fg, bg = bg },
    NormalNC = { link = "Normal" },
    Cursor = { fg = source.cursorText, bg = source.cursor },
    Visual = { fg = source.selectionForeground, bg = source.selectionBackground },
    CursorLine = { bg = subtle },
    CursorColumn = { link = "CursorLine" },
    ColorColumn = { bg = raised },
    LineNr = { fg = muted },
    CursorLineNr = { fg = yellow, bold = true },
    SignColumn = { fg = muted, bg = bg },
    FoldColumn = { link = "SignColumn" },
    Folded = { fg = muted, bg = subtle },
    NonText = { fg = border },
    Whitespace = { link = "NonText" },
    SpecialKey = { link = "NonText" },
    WinSeparator = { fg = border },
    NormalFloat = { fg = fg, bg = subtle },
    FloatBorder = { fg = muted, bg = subtle },
    FloatTitle = { fg = blue, bg = subtle, bold = true },
    Pmenu = { link = "NormalFloat" },
    PmenuSel = { link = "Visual" },
    PmenuSbar = { bg = raised },
    PmenuThumb = { bg = border },
    StatusLine = { fg = fg, bg = raised },
    StatusLineNC = { fg = muted, bg = subtle },
    TabLine = { link = "StatusLineNC" },
    TabLineFill = { link = "StatusLineNC" },
    TabLineSel = { fg = fg, bg = bg, bold = true },
    Search = { fg = bg, bg = yellow },
    IncSearch = { fg = bg, bg = cyan },
    CurSearch = { link = "IncSearch" },
    MatchParen = { fg = cyan, bg = raised, bold = true },
    Title = { fg = blue, bold = true },
    Directory = { fg = blue },
    ModeMsg = { fg = green, bold = true },
    MoreMsg = { fg = green },
    Question = { fg = cyan },
    ErrorMsg = { fg = red, bold = true },
    WarningMsg = { fg = yellow },
    Comment = { fg = muted, italic = true },
    Constant = { fg = yellow },
    String = { fg = green },
    Identifier = { fg = fg },
    Function = { fg = blue },
    Statement = { fg = purple },
    Operator = { fg = cyan },
    PreProc = { fg = yellow },
    Type = { fg = cyan },
    Special = { fg = red },
    Delimiter = { fg = fg },
    Underlined = { fg = blue, underline = true },
    Ignore = { fg = muted },
    Error = { fg = red },
    Todo = { fg = bg, bg = yellow, bold = true },
    ["@variable"] = { fg = fg },
    ["@variable.builtin"] = { fg = red },
    ["@property"] = { fg = cyan },
    Added = { fg = green },
    Changed = { fg = blue },
    Removed = { fg = red },
    DiffAdd = { bg = blend(bg, green, 0.2) },
    DiffDelete = { bg = blend(bg, red, 0.2) },
    DiffChange = { bg = blend(bg, blue, 0.2) },
    DiffText = { bg = blend(bg, blue, 0.4) },
  }
  for kind, color in pairs({ Error = red, Warn = yellow, Info = blue, Hint = cyan, Ok = green }) do
    groups["Diagnostic" .. kind] = { fg = color }
    groups["DiagnosticUnderline" .. kind] = { sp = color, undercurl = true }
  end
  for name, attrs in pairs(groups) do
    vim.api.nvim_set_hl(0, name, attrs)
  end
  for i, color in ipairs(source.ansi) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end
end
