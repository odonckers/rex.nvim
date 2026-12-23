local core = require("rex.core")
local theme = require("rex.theme")
local M = { load = theme.load, action = core.action, notify = core.notify, send = core.send }
local modules =
  { "pickers", "titles", "activity", "tasks", "repl", "agent", "editor", "workspace", "palette" }

function M.is_available()
  return vim.fn.executable("rex") == 1 and (pcall(core.block))
end

function M.setup(opts)
  opts = opts or {}
  theme.setup(opts)
  core.block_id = opts.block or core.block_id
  core.client_id = opts.client or core.client_id
  if not M.is_available() then
    return
  end
  for _, name in ipairs(modules) do
    local config = opts[name]
    if config == nil then
      config = opts.integrations
    end
    if config then
      require("rex." .. name).setup(config == true and {} or config)
    end
  end
end

function M.pick(name)
  return require("rex.palette").pick(name)
end

M.pane = {}
function M.pane.focus(id)
  return core.call({ "focus", "-s", core.block(), id })
end

function M.pane.close(id)
  return core.call({ "block", "close", "-s", core.block(), id })
end

function M.pane.split(opts)
  opts = opts or {}
  local anchor = core.block()
  local result = core.json({
    "split",
    "-s",
    anchor,
    "-b",
    anchor,
    "--json",
    "--split",
    opts.direction or "right",
    "--ratio",
    tostring(math.floor(100 * (opts.size or 0.5))),
    "--cwd",
    opts.cwd or vim.fn.getcwd(),
    "--focus=" .. tostring(opts.focus ~= false),
  })
  return result.block_ids[1]
end

M.pane.send = core.send
M.window = {}
function M.window.new(opts)
  opts = opts or {}
  local args = { "window", "new", "-s", core.block(), "--json", "--cwd", opts.cwd or vim.fn.getcwd() }
  if opts.name then
    assert(not opts.name:match("^-"), "Window name cannot start with a dash")
    table.insert(args, opts.name)
  end
  return core.json(args).window_id
end

M.session = {}
function M.session.switch(id)
  return core.action("session.select", { session_id = id })
end

M.theme = { current = theme.current }

function M.run(command, opts)
  return require("rex.tasks").run(command, opts)
end

function M.on(event, callback)
  if event == "theme_changed" then
    local id = vim.api.nvim_create_autocmd("ColorScheme", {
      pattern = "rex-*",
      callback = function()
        callback(theme.current())
      end,
    })
    return function()
      vim.api.nvim_del_autocmd(id)
    end
  end
  local pending = ""
  local stream = vim.system({ "rex", "events", "-s", core.block(), "--json" }, {
    text = true,
    stdout = function(_, data)
      if not data then
        return
      end
      local lines = vim.split(pending .. data, "\n", { plain = true })
      pending = table.remove(lines)
      for _, line in ipairs(lines) do
        local item = vim.json.decode(line)
        if item.type == "session_event" then
          item = item.payload.event
        end
        if item.type == event then
          vim.schedule(function()
            callback(item.payload)
          end)
        end
      end
    end,
  })
  local function stop()
    if not stream:is_closing() then
      stream:kill(15)
    end
  end
  local exit = vim.api.nvim_create_autocmd("VimLeavePre", { callback = stop })
  return function()
    vim.api.nvim_del_autocmd(exit)
    stop()
  end
end

return M
