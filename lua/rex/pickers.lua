local core = require("rex.core")
local M = {}

local select_default, input_default = vim.ui.select, vim.ui.input

local function prompt(spec, done, fallback)
  if spec.items and (#spec.items == 0 or #spec.items > 2000) then
    return fallback()
  end
  local id = core.block()
  local cmd =
    { "rex", "--timeout", "310s", "do", "-s", id, "-b", id, "rex_nvim_prompt", "--args", "-", "--json" }
  vim.system(
    cmd,
    { text = true, stdin = vim.json.encode(spec) },
    vim.schedule_wrap(core.safe(function(result)
      if result.code ~= 0 then
        return fallback()
      end
      local reply = vim.json.decode(result.stdout)
      if reply.reason == "cancelled" or reply.reason == "timeout" then
        return done(nil)
      end
      if reply.reason then
        return fallback()
      end
      done(reply.value)
    end))
  )
end

function M.select(items, opts, done)
  opts = opts or {}
  local rows = {}
  for i, item in ipairs(items) do
    rows[i] = { id = tostring(i), title = (opts.format_item or tostring)(item) }
  end
  prompt({ title = opts.prompt or "Select", items = rows }, function(value)
    local i = tonumber(value)
    done(items[i], i)
  end, function()
    select_default(items, opts, done)
  end)
end

function M.input(opts, done)
  opts = opts or {}
  if opts.completion or opts.highlight then
    return input_default(opts, done)
  end
  prompt({ title = opts.prompt or "Input", value = opts.default }, done, function()
    input_default(opts, done)
  end)
end

function M.pick(spec, callback)
  if #spec.items == 0 then
    return vim.notify("No available " .. spec.title)
  end
  local done = core.safe(function(value)
    if value then
      callback(value)
    end
  end)
  prompt(spec, done, function()
    select_default(spec.items, {
      prompt = spec.title,
      format_item = function(item)
        return item.title .. "  " .. (item.subtitle or "")
      end,
    }, function(item)
      if item then
        done(item.id)
      end
    end)
  end)
end

function M.panes(title, callback, terminals_only)
  local id = core.block()
  local script = assert(vim.api.nvim_get_runtime_file("rex/panes.lua", false)[1])
  local result = core.json({
    "do",
    "-s",
    id,
    "-b",
    id,
    script,
    "--json",
    "--args",
    vim.json.encode({ terminals = terminals_only == true }),
  })
  local pids = {}
  for _, item in ipairs(result.items) do
    pids[item.id], item.pid = item.pid, nil
  end
  M.pick({ title = title, items = result.items }, function(choice)
    callback(choice, pids[choice])
  end)
end

function M.setup(opts)
  if opts.select then
    vim.ui.select = M.select
  end
  if opts.input then
    vim.ui.input = M.input
  end
  for command, action in pairs({
    Rex = "client.palette.toggle",
    RexSessions = "session.switch",
    RexHosts = "client.host.switch",
    RexThemes = "client.theme.change",
    RexActivity = "pane.view_activity",
    RexFind = "client.find.open",
  }) do
    core.cmd(command, function()
      core.action(action)
    end)
  end
  core.cmd("RexPanes", function()
    M.panes("Rex panes", function(id)
      core.call({ "focus", "-s", core.block(), id })
    end)
  end)
  core.cmd("RexWindows", function()
    local items = {}
    for i, window in ipairs(core.json({ "window", "ls", "-s", core.block(), "--json" }).windows) do
      items[i] = { id = window.window_id, title = window.label, subtitle = "Tab " .. i }
    end
    M.pick({ title = "Rex windows", items = items }, function(id)
      core.call({ "focus", "-s", core.block(), id })
    end)
  end)
  core.cmd("RexColors", function()
    local items = {}
    for i, name in ipairs(vim.fn.getcompletion("rex-", "color")) do
      items[i] = { id = name, title = name }
    end
    M.pick({ title = "Neovim colors", items = items }, function(name)
      vim.cmd.colorscheme(name)
    end)
  end)
end

return M
