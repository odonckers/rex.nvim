local M = {}
local bundled =
  "/Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/Contents/Resources/themes.json"
local themes, runtime, path
local timer, current
local custom_ids, custom_data = {}, nil

local function color(value)
  return type(value) == "string" and value:match("^#%x%x%x%x%x%x$")
end

local function valid(theme)
  if type(theme) ~= "table" or type(theme.id) ~= "string" or not theme.id:match("^[%w_-]+$") then
    return false
  end
  if theme.appearance ~= "dark" and theme.appearance ~= "light" then
    return false
  end
  local source = theme.source
  if type(source) ~= "table" or type(source.ansi) ~= "table" or #source.ansi ~= 16 then
    return false
  end
  for _, key in ipairs({
    "background",
    "foreground",
    "cursor",
    "cursorText",
    "selectionBackground",
    "selectionForeground",
  }) do
    if not color(source[key]) then
      return false
    end
  end
  for i = 1, 16 do
    if not color(source.ansi[i]) then
      return false
    end
  end
  return true
end

local function register(name, theme)
  themes[name] = theme
  local wrapper = string.format('require("rex").load(%q)', name)
  vim.fn.writefile({ wrapper }, runtime .. "/colors/" .. name .. ".lua")
end

local function refresh_custom()
  local reader = "/usr/libexec/PlistBuddy"
  if vim.fn.executable(reader) == 0 then
    return
  end
  local file = vim.fn.expand("~/Library/Preferences/com.superlogical.rex.plist")
  local result = vim.system({ reader, "-c", "Print :Workspace.customThemes", file }, { text = true }):wait()
  local data = result.code == 0 and result.stdout or ""
  if data == custom_data then
    return
  end
  local ok, entries = pcall(vim.json.decode, data == "" and "[]" or data)
  if not ok or type(entries) ~= "table" then
    return
  end

  for _, name in pairs(custom_ids) do
    vim.fn.delete(runtime .. "/colors/" .. name .. ".lua")
    themes[name] = nil
  end
  custom_ids, custom_data = {}, data
  for _, entry in ipairs(entries) do
    if type(entry) == "table" and type(entry.id) == "string" and type(entry.name) == "string" then
      local slug = entry.name:lower():gsub("[^a-z0-9]+", "-"):gsub("^%-", ""):gsub("%-$", "")
      local theme =
        { id = slug ~= "" and slug or "custom", appearance = entry.appearance, source = entry.palette }
      if valid(theme) then
        local base = "rex-" .. theme.appearance .. "-" .. theme.id
        local name, index = base, 1
        while themes[name] do
          index = index + 1
          name = base .. "-" .. index
        end
        register(name, theme)
        custom_ids[entry.id] = name
      end
    end
  end
end

function M.setup(opts)
  local file = opts and opts.themes_path or path or bundled
  if file == path or vim.fn.filereadable(file) == 0 then
    return
  end
  local ok, catalog = pcall(vim.json.decode, table.concat(vim.fn.readfile(file), "\n"))
  if not ok or type(catalog) ~= "table" then
    return
  end

  if runtime then
    vim.opt.runtimepath:remove(runtime)
  end
  themes, runtime, path = {}, vim.fn.tempname(), file
  custom_ids, custom_data = {}, nil
  vim.fn.mkdir(runtime .. "/colors", "p", 448)
  for _, theme in ipairs(catalog) do
    if valid(theme) then
      register("rex-" .. theme.appearance .. "-" .. theme.id, theme)
    end
  end
  refresh_custom()
  vim.opt.runtimepath:append(runtime)
end

local function preference(domain, key)
  if vim.fn.executable("defaults") == 0 then
    return
  end
  local result = vim.system({ "defaults", "read", domain, key }, { text = true }):wait()
  if result.code == 0 then
    return vim.trim(result.stdout)
  end
end

local function system_theme()
  local appearance = preference("com.superlogical.rex", "Workspace.appearance")
  if appearance ~= "dark" and appearance ~= "light" then
    appearance = preference("-g", "AppleInterfaceStyle") == "Dark" and "dark" or "light"
  end
  local id = preference("com.superlogical.rex", "Workspace." .. appearance .. "ThemeID")
  return custom_ids[id] or "rex-" .. appearance .. "-" .. (id or "silver-point-" .. appearance)
end

local function stop()
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

local function modified(domain)
  local stat = vim.uv.fs_stat(vim.fn.expand("~/Library/Preferences/" .. domain .. ".plist"))
  return stat and stat.mtime
end

local function watch()
  local group = vim.api.nvim_create_augroup("RexTheme", { clear = true })
  local last = { modified("com.superlogical.rex"), modified(".GlobalPreferences") }
  local function check(event)
    if vim.g.colors_name ~= "rex-system" then
      return
    end
    local stamps = { modified("com.superlogical.rex"), modified(".GlobalPreferences") }
    if event or not vim.deep_equal(last, stamps) then
      last = stamps
      refresh_custom()
      local name = system_theme()
      if themes[name] and current ~= themes[name] then
        vim.cmd.colorscheme("rex-system")
      end
    end
  end
  vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = check })
  vim.api.nvim_create_autocmd({ "ColorScheme", "VimLeavePre" }, {
    group = group,
    callback = function(event)
      if event.event == "ColorScheme" and vim.g.colors_name == "rex-system" then
        return
      end
      stop()
      vim.api.nvim_clear_autocmds({ group = group })
    end,
  })
  timer = vim.uv.new_timer()
  timer:start(2000, 2000, vim.schedule_wrap(check))
end

function M.load(name)
  if not themes then
    M.setup()
  elseif name == "rex-system" and not timer then
    refresh_custom()
  end
  assert(themes, "rex.nvim: cannot read Rex theme catalog at " .. (path or bundled))
  local selected = name == "rex-system" and system_theme() or name
  local theme = assert(themes[selected], "rex.nvim: missing theme " .. selected)
  stop()
  vim.g.colors_name = nil
  vim.o.termguicolors = true
  vim.o.background = theme.appearance
  vim.cmd("highlight clear")
  require("rex.highlights")(theme.source)
  vim.g.colors_name = name
  current = theme
  if name == "rex-system" then
    watch()
  end
end

function M.current()
  if vim.g.colors_name and vim.g.colors_name:match("^rex%-") then
    return current
  end
end

return M
