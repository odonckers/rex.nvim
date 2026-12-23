-- Load in Rex's init.lua. Only server-side actions can open Rex's custom UI.
rex.action({
  name = "rex_nvim_prompt",
  title = "Neovim Prompt",
  args = { title = "string", items = "array?", value = "string?" },
  run = function(_, args)
    local ask = args.items and rex.ui.pick or rex.ui.input
    local value, reason = ask(args)
    return { value = value, reason = reason }
  end,
})

-- Rex launched from Finder may not inherit the shell's Homebrew PATH.
local path = (os.getenv("PATH") or "/usr/bin:/bin") .. ":/opt/homebrew/bin:/usr/local/bin"

local function dispatch(ctx, name)
  local id = ctx.block_id and ctx.block_id:match("^block:([%x%-]+)$")
  assert(id, "Focus a Neovim pane first")
  local process = rex.block(ctx.block_id):process()
  assert(process and process.foreground and process.foreground.name == "nvim", "Focus a Neovim pane first")
  local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
  local socket = state .. "/nvim/rex/" .. id .. "-" .. process.foreground.pid .. ".sock"
  local expr = ("v:lua.require'rex.palette'.dispatch('%s')"):format(name)
  local result, err = rex.exec(
    { "nvim", "--server", socket, "--remote-expr", expr },
    { timeout = 3, env = { PATH = path } }
  )
  assert(result and result.ok, err or "Enable rex.nvim palette integration in this pane")
end

local function register(name, title)
  assert(name:match("^[a-z_]+$"), "Invalid Neovim action")
  rex.action({
    name = "rex_nvim_" .. name,
    title = "Neovim: " .. title,
    category = "Neovim",
    run = function(ctx)
      dispatch(ctx, name)
    end,
  })
end

for name, title in pairs({
  files = "Open File…",
  grep = "Search Project…",
  buffers = "Switch Buffer…",
  oldfiles = "Recent Files…",
  marks = "Jump to Mark…",
  resume = "Resume Last Picker",
  diagnostics = "Diagnostics…",
  references = "Find References…",
  symbols = "Document Symbols…",
  workspace_symbols = "Workspace Symbols…",
  definition = "Go to Definition",
  code_action = "Code Actions…",
  format = "Format Document",
  run = "Run Task…",
  terminal = "Open Terminal Below",
  workspace_save = "Save Workspace",
  workspace_restore = "Restore Workspace",
}) do
  register(name, title)
end

for name, title in pairs((...) or {}) do
  register(name, title)
end
