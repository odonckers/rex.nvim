vim.opt.runtimepath:prepend(vim.fn.getcwd())

local function rgb(hex)
  return tonumber(hex:sub(2), 16)
end

local function check(theme, name)
  assert(vim.g.colors_name == name, vim.inspect(vim.g.colors_name))
  assert(vim.o.background == theme.appearance)
  local source = theme.source
  for group, pair in pairs({
    Normal = { source.foreground, source.background },
    Visual = { source.selectionForeground, source.selectionBackground },
    Cursor = { source.cursorText, source.cursor },
  }) do
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    assert(hl.fg == rgb(pair[1]) and hl.bg == rgb(pair[2]), name .. " " .. group .. vim.inspect(hl))
  end
  for i, hex in ipairs(source.ansi) do
    assert(vim.g["terminal_color_" .. (i - 1)] == hex)
  end
end

local function scheme(t)
  return "rex-" .. t.appearance .. "-" .. t.id
end

if arg[1] == "live" then
  vim.cmd("runtime plugin/rex.lua")
  local file =
    "/Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/Contents/Resources/themes.json"
  local catalog = vim.json.decode(table.concat(vim.fn.readfile(file), "\n"))
  local choices = vim.fn.getcompletion("colorscheme rex-", "cmdline")
  assert(vim.tbl_contains(choices, "rex-system"))
  for _, theme in ipairs(catalog) do
    local name = scheme(theme)
    assert(vim.tbl_contains(choices, name), name)
    vim.cmd.colorscheme(name)
    check(theme, name)
  end
  vim.cmd.colorscheme("rex-system")
  print(
    #catalog,
    "installed themes passed. System Normal",
    vim.inspect(vim.api.nvim_get_hl(0, { name = "Normal" }))
  )
  return
end

local function fixture(id, appearance, bg, fg)
  return {
    appearance = appearance,
    id = id,
    source = {
      background = bg,
      foreground = fg,
      cursor = fg,
      cursorText = bg,
      selectionForeground = bg,
      selectionBackground = fg,
      ansi = vim.tbl_map(function(i)
        return string.format("#%06x", i * 712923)
      end, vim.fn.range(1, 16)),
    },
  }
end

local day = fixture("day", "light", "#fafafa", "#121212")
local night = fixture("night", "dark", "#121212", "#fafafa")
local dusk = fixture("dusk", "dark", "#111133", "#ffffff")
local bad = fixture("../escape", "light", "#eeeeee", "#222222")
local path = vim.fn.tempname()
vim.fn.writefile({ vim.json.encode({ day, night, dusk, bad, {} }) }, path)
local prefs = {
  ["Workspace.appearance"] = "system",
  ["Workspace.darkThemeID"] = "night",
  ["Workspace.lightThemeID"] = "day",
  AppleInterfaceStyle = "Dark",
}
local stamp = 1
local stat = vim.uv.fs_stat
vim.uv.fs_stat = function(file, ...)
  if file:match("/com%.superlogical%.rex%.plist$") then
    return { mtime = { sec = stamp, nsec = 0 } }
  end
  return stat(file, ...)
end
local custom = {}
local system = vim.system
local executable = vim.fn.executable
vim.fn.executable = function(cmd)
  if cmd == "defaults" or cmd == "/usr/libexec/PlistBuddy" then
    return 1
  end
  return executable(cmd)
end
vim.system = function(cmd, ...)
  if cmd[1] == "/usr/libexec/PlistBuddy" then
    return {
      wait = function()
        return { code = 0, stdout = vim.json.encode(custom) }
      end,
    }
  end
  if cmd[1] ~= "defaults" then
    return system(cmd, ...)
  end
  local value = prefs[cmd[4]]
  return {
    wait = function()
      return { code = value and 0 or 1, stdout = value }
    end,
  }
end
require("rex").setup({ themes_path = path })
vim.cmd("runtime plugin/rex.lua")
assert(vim.deep_equal(vim.fn.getcompletion("colorscheme rex-", "cmdline"), {
  "rex-dark-dusk",
  "rex-dark-night",
  "rex-light-day",
  "rex-system",
}))
local function focus()
  vim.api.nvim_exec_autocmds("FocusGained", {})
end

vim.cmd.colorscheme("rex-system")
check(night, "rex-system")
assert(not pcall(vim.cmd.colorscheme, "rex-does-not-exist"))
prefs["Workspace.darkThemeID"] = "dusk"
focus()
check(dusk, "rex-system")
prefs.AppleInterfaceStyle = nil
stamp = stamp + 1
assert(
  vim.wait(3500, function()
    return vim.o.background == "light"
  end),
  "timer did not follow appearance"
)
check(day, "rex-system")
prefs["Workspace.appearance"] = "dark"
focus()
check(dusk, "rex-system")
vim.cmd.colorscheme("rex-dark-night")
focus()
check(night, "rex-dark-night")
vim.cmd.colorscheme("rex-system")
check(dusk, "rex-system")
vim.cmd.colorscheme("rex-light-day")
custom = {
  { id = "uuid1", name = "Night!", appearance = "dark", palette = night.source },
  { id = "uuid2", name = "Ink & Moss", appearance = "dark", palette = dusk.source },
}
prefs["Workspace.darkThemeID"] = "uuid1"
vim.cmd.colorscheme("rex-system")
check(night, "rex-system")
assert(vim.tbl_contains(vim.fn.getcompletion("rex-", "color"), "rex-dark-night-2"))
custom[1].palette = dusk.source
focus()
check(dusk, "rex-system")
vim.cmd.colorscheme("rex-dark-ink-moss")
check(dusk, "rex-dark-ink-moss")
vim.cmd.colorscheme("rex-system")
vim.cmd.colorscheme("default")
focus()
assert(vim.g.colors_name == "default")
assert(#vim.api.nvim_get_autocmds({ group = "RexTheme" }) == 0)
print("Rex completion, appearance, preference changes and manual selection passed")
